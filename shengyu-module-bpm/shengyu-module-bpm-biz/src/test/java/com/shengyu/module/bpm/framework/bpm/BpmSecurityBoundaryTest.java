package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.bpm.core.datasource.BpmActionSecurity;
import com.shengyu.framework.bpm.core.datasource.BpmDataSourceExecutor;
import com.shengyu.framework.bpm.core.datasource.BpmDataSourceSecurityParam;
import com.shengyu.framework.bpm.core.datasource.BpmHttpSecurityGuard;
import com.shengyu.framework.bpm.core.hook.BpmAction;
import com.shengyu.module.bpm.framework.bpm.trigger.SpringBeanTriggerAction;
import com.shengyu.module.bpm.service.impl.BpmDataSourceServiceImpl;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.context.ApplicationContext;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.test.util.ReflectionTestUtils;

import java.lang.reflect.Method;
import java.util.Collections;
import java.util.HashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

/**
 * W4 安全边界回归单测：
 * 1）HTTP 外呼 SSRF 防护（回环/内网/元数据/协议/白名单）；
 * 2）Spring Bean 反射仅允许 @BpmAction / BpmAction#execute / 白名单；
 * 3）数据源 SQL 表白名单/黑名单 + 强制 LIMIT；
 * 4）数据源 HTTP/Bean 类型接入同一安全边界。
 */
class BpmSecurityBoundaryTest {

    private static Execution newExecution() {
        return new Execution(BpmCreator.of("1", "1", "tester"), new HashMap<>());
    }

    // ---------- 1. HTTP SSRF 防护 ----------

    @Test
    void httpGuardShouldBlockLoopbackAndMetadataByDefault() {
        assertThrows(ServiceException.class, () -> BpmHttpSecurityGuard.checkUrl("http://127.0.0.1:8080/hook", ""));
        assertThrows(ServiceException.class, () -> BpmHttpSecurityGuard.checkUrl("http://localhost:8080/hook", ""));
        assertThrows(ServiceException.class, () -> BpmHttpSecurityGuard.checkUrl("http://169.254.169.254/latest/meta-data", ""));
        assertThrows(ServiceException.class, () -> BpmHttpSecurityGuard.checkUrl("http://10.0.0.8/internal", ""));
        assertThrows(ServiceException.class, () -> BpmHttpSecurityGuard.checkUrl("http://192.168.1.10/internal", ""));
        assertThrows(ServiceException.class, () -> BpmHttpSecurityGuard.checkUrl("http://[::1]/hook", ""));
        assertThrows(ServiceException.class, () -> BpmHttpSecurityGuard.checkUrl("file:///etc/passwd", ""));
        assertThrows(ServiceException.class, () -> BpmHttpSecurityGuard.checkUrl("ftp://example.com/a", ""));
    }

    @Test
    void httpGuardShouldHonorDomainWhitelist() {
        String whitelist = "example.com, *.trusted.cn";
        // 白名单命中放行
        assertDoesNotThrow(() -> BpmHttpSecurityGuard.checkUrl("https://example.com/hook", whitelist));
        assertDoesNotThrow(() -> BpmHttpSecurityGuard.checkUrl("https://api.trusted.cn/hook", whitelist));
        // 白名单外拒绝
        ServiceException ex = assertThrows(ServiceException.class,
                () -> BpmHttpSecurityGuard.checkUrl("https://evil.com/hook", whitelist));
        assertTrue(ex.getMessage().contains("白名单"));
        // 白名单存在时，内网地址也必须命中白名单，不能被默认放行
        assertThrows(ServiceException.class, () -> BpmHttpSecurityGuard.checkUrl("http://127.0.0.1/hook", whitelist));
    }

    // ---------- 2. Spring Bean 动作白名单 ----------

    public static class DemoBean {
        @BpmAction(code = "demo_action", name = "示例动作")
        public String doAction(Map<String, Object> params) {
            return "ok";
        }

        public String dangerous(Map<String, Object> params) {
            return "danger";
        }
    }

    @Test
    void beanActionSecurityShouldOnlyAllowAnnotatedOrWhitelisted() throws Exception {
        DemoBean bean = new DemoBean();
        Method annotated = DemoBean.class.getMethod("doAction", Map.class);
        Method dangerous = DemoBean.class.getMethod("dangerous", Map.class);
        assertTrue(BpmActionSecurity.isAllowed("demoBean", bean, annotated, ""));
        assertFalse(BpmActionSecurity.isAllowed("demoBean", bean, dangerous, ""));
        assertTrue(BpmActionSecurity.isAllowed("demoBean", bean, dangerous, "demoBean,other"));
        assertTrue(BpmActionSecurity.isAllowed("demoBean", bean, dangerous, "*"));
        assertFalse(BpmActionSecurity.isAllowed("demoBean", bean, dangerous, "other"));
    }

    @Test
    void springBeanTriggerActionShouldDenyUnannotatedMethod() {
        DemoBean bean = new DemoBean();
        ApplicationContext applicationContext = mock(ApplicationContext.class);
        when(applicationContext.getBean("demoBean")).thenReturn(bean);
        SpringBeanTriggerAction action = new SpringBeanTriggerAction();
        ReflectionTestUtils.setField(action, "applicationContext", applicationContext);

        Map<String, Object> config = new HashMap<>();
        config.put("beanName", "demoBean");
        config.put("methodName", "dangerous");
        ServiceException ex = assertThrows(ServiceException.class,
                () -> action.executeWithAudit(new NodeModel(), newExecution(), config, new HashMap<>()));
        assertTrue(ex.getMessage().contains("未被授权"));
        assertEquals(403, ex.getCode());

        // @BpmAction 标注的方法可执行
        config.put("methodName", "doAction");
        Map<String, String> audit = action.executeWithAudit(new NodeModel(), newExecution(), config, new HashMap<>());
        assertEquals("OK", audit.get("status"));
    }

    // ---------- 3. 数据源 SQL 安全边界 ----------

    private BpmDataSourceServiceImpl newDataSourceService(NamedParameterJdbcTemplate jdbc) {
        BpmDataSourceServiceImpl service = new BpmDataSourceServiceImpl();
        BpmDataSourceSecurityParam sec = new BpmDataSourceSecurityParam();
        sec.setSqlAllowedTables("biz_order,biz_item");
        sec.setSqlBlockedTables("system_users,infra_config");
        sec.setSqlMaxRows(500);
        sec.setHttpAllowedDomains("");
        sec.setBeanWhitelist("");
        // 执行引擎已下沉 core，通过构造测试专用执行器注入
        BpmDataSourceExecutor executor = new BpmDataSourceExecutor(mock(ApplicationContext.class), jdbc, null, sec);
        ReflectionTestUtils.setField(service, "bpmDataSourceExecutor", executor);
        executorRef.set(executor);
        return service;
    }

    private final ThreadLocal<BpmDataSourceExecutor> executorRef = new ThreadLocal<>();

    @Test
    void sqlDataSourceShouldRejectBlockedAndNonWhitelistedTables() {
        BpmDataSourceServiceImpl service = newDataSourceService(null);
        BpmDataSourceExecutor executor = executorRef.get();

        Map<String, Object> config = new HashMap<>();
        config.put("sql", "SELECT id FROM system_users");
        ServiceException blocked = assertThrows(ServiceException.class,
                () -> executor.execute("SQL_QUERY", toJson(config), new HashMap<>()));
        assertTrue(blocked.getMessage().contains("禁止访问系统敏感表"));

        config.put("sql", "SELECT * FROM unknown_table WHERE id = 1");
        ServiceException notAllowed = assertThrows(ServiceException.class,
                () -> executor.execute("SQL_QUERY", toJson(config), new HashMap<>()));
        assertTrue(notAllowed.getMessage().contains("未授权表"));

        config.put("sql", "SELECT * FROM biz_order; DROP TABLE biz_order");
        assertThrows(ServiceException.class,
                () -> executor.execute("SQL_QUERY", toJson(config), new HashMap<>()));
    }

    private static String toJson(Map<String, Object> config) {
        return com.shengyu.framework.common.util.json.JsonUtils.toJsonString(config);
    }

    @Test
    @SuppressWarnings("unchecked")
    void sqlDataSourceShouldForceLimit() {
        NamedParameterJdbcTemplate jdbc = mock(NamedParameterJdbcTemplate.class);
        when(jdbc.queryForList(anyString(), anyMap())).thenReturn(Collections.emptyList());
        BpmDataSourceServiceImpl service = newDataSourceService(jdbc);
        BpmDataSourceExecutor executor = executorRef.get();
        Map<String, Object> config = new HashMap<>();
        config.put("sql", "SELECT id, name FROM biz_order WHERE status = :status");

        executor.execute("SQL_QUERY", toJson(config), Collections.singletonMap("status", 1));
        ArgumentCaptor<String> captor = ArgumentCaptor.forClass(String.class);
        verify(jdbc, times(1)).queryForList(captor.capture(), anyMap());
        assertTrue(captor.getValue().trim().endsWith("LIMIT 500"), captor.getValue());

        // 已有 LIMIT 的 SQL 会被外层再限制一次，避免超大 LIMIT 全表扫描
        reset(jdbc);
        when(jdbc.queryForList(anyString(), anyMap())).thenReturn(Collections.emptyList());
        config.put("sql", "SELECT id FROM biz_order LIMIT 99999");
        executor.execute("SQL_QUERY", toJson(config), Collections.emptyMap());
        ArgumentCaptor<String> wrapped = ArgumentCaptor.forClass(String.class);
        verify(jdbc, times(1)).queryForList(wrapped.capture(), anyMap());
        assertTrue(wrapped.getValue().contains("bpm_ds_limited LIMIT 500"), wrapped.getValue());
    }

    @Test
    void httpAndBeanDataSourceShouldUseSameSecurityBoundary() {
        BpmDataSourceServiceImpl service = newDataSourceService(null);
        Map<String, Object> httpConfig = new HashMap<>();
        httpConfig.put("url", "http://169.254.169.254/latest/meta-data");
        ServiceException httpEx = assertThrows(ServiceException.class,
                () -> executorRef.get().execute("HTTP_API", toJson(httpConfig), new HashMap<>()));
        assertTrue(httpEx.getMessage().contains("禁止访问"));

        DemoBean bean = new DemoBean();
        ApplicationContext applicationContext = mock(ApplicationContext.class);
        when(applicationContext.getBean("demoBean")).thenReturn(bean);
        // 重建携带白名单 Bean 的执行器
        BpmDataSourceSecurityParam sec = new BpmDataSourceSecurityParam();
        BpmDataSourceExecutor executor = new BpmDataSourceExecutor(applicationContext, null, null, sec);
        Map<String, Object> beanConfig = new HashMap<>();
        beanConfig.put("beanName", "demoBean");
        beanConfig.put("methodName", "dangerous");
        ServiceException beanEx = assertThrows(ServiceException.class,
                () -> executor.execute("SPRING_BEAN", toJson(beanConfig), new HashMap<>()));
        assertEquals(403, beanEx.getCode());
    }
}
