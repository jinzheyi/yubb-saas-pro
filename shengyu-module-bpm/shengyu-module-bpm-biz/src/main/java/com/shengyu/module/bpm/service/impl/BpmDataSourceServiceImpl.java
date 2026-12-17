package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.http.HttpRequest;
import cn.hutool.http.HttpResponse;
import cn.hutool.http.Method;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.bpm.dal.dataobject.BpmDataSourceDO;
import com.shengyu.module.bpm.dal.mysql.BpmDataSourceMapper;
import com.shengyu.module.bpm.service.BpmDataSourceService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.ApplicationContext;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.util.ReflectionUtils;

import javax.annotation.Resource;
import java.util.*;
import java.util.regex.Pattern;

@Slf4j
@Service
public class BpmDataSourceServiceImpl implements BpmDataSourceService {

    private static final int HTTP_TIMEOUT_MS = 5000;
    private static final Pattern UNSAFE_SQL_PATTERN = Pattern.compile(
            "(?i)\\b(insert|update|delete|drop|alter|truncate|create|replace|merge|grant|revoke|exec|call)\\b|;");

    @Resource
    private BpmDataSourceMapper bpmDataSourceMapper;

    @Resource
    private ApplicationContext applicationContext;

    @Autowired(required = false)
    private NamedParameterJdbcTemplate namedParameterJdbcTemplate;

    @Override
    public Page<BpmDataSourceDO> getPage(Integer page, Integer pageSize, String keyword, String dsType) {
        Page<BpmDataSourceDO> pageParam = new Page<>(page == null ? 1 : page, pageSize == null ? 20 : pageSize);
        LambdaQueryWrapper<BpmDataSourceDO> wrapper = new LambdaQueryWrapper<BpmDataSourceDO>()
                .eq(CharSequenceUtil.isNotBlank(dsType), BpmDataSourceDO::getDsType, dsType)
                .and(CharSequenceUtil.isNotBlank(keyword), w -> w
                        .like(BpmDataSourceDO::getDsCode, keyword)
                        .or()
                        .like(BpmDataSourceDO::getDsName, keyword))
                .orderByDesc(BpmDataSourceDO::getCreateTime);
        return bpmDataSourceMapper.selectPage(pageParam, wrapper);
    }

    @Override
    public List<BpmDataSourceDO> getSimpleList() {
        return bpmDataSourceMapper.selectList(new LambdaQueryWrapper<BpmDataSourceDO>()
                .eq(BpmDataSourceDO::getStatus, 0)
                .orderByDesc(BpmDataSourceDO::getCreateTime));
    }

    @Override
    public Long create(BpmDataSourceDO dataSource) {
        validateUniqueCode(dataSource.getDsCode(), null);
        if (dataSource.getStatus() == null) {
            dataSource.setStatus(0);
        }
        bpmDataSourceMapper.insert(dataSource);
        return dataSource.getId();
    }

    @Override
    public void update(BpmDataSourceDO dataSource) {
        if (dataSource.getId() == null) {
            throw new ServiceException(400, "数据源ID不能为空");
        }
        validateUniqueCode(dataSource.getDsCode(), dataSource.getId());
        bpmDataSourceMapper.updateById(dataSource);
    }

    @Override
    public void delete(Long id) {
        bpmDataSourceMapper.deleteById(id);
    }

    @Override
    public Object execute(String dsCode, Map<String, Object> params) {
        BpmDataSourceDO ds = bpmDataSourceMapper.selectOne(new LambdaQueryWrapper<BpmDataSourceDO>()
                .eq(BpmDataSourceDO::getDsCode, dsCode)
                .eq(BpmDataSourceDO::getStatus, 0)
                .last("LIMIT 1"));
        if (ds == null) {
            throw new ServiceException(404, "未找到已启用的数据源: " + dsCode);
        }
        return testExecute(ds.getDsType(), ds.getConfigJson(), params);
    }

    @Override
    public Object testExecute(String dsType, String configJson, Map<String, Object> params) {
        Map<String, Object> config = parseJsonMap(configJson);
        Map<String, Object> ctxParams = enrichContextParams(params);
        if (CharSequenceUtil.isBlank(dsType)) {
            throw new ServiceException(400, "数据源类型不能为空");
        }
        switch (dsType.toUpperCase(Locale.ROOT)) {
            case "DICT":
                return execDict(config);
            case "SQL_QUERY":
                return execSql(config, ctxParams);
            case "HTTP_API":
                return execHttp(config, ctxParams);
            case "SPRING_BEAN":
                return execSpringBean(config, ctxParams);
            default:
                throw new ServiceException(400, "不支持的数据源类型: " + dsType);
        }
    }

    private void validateUniqueCode(String dsCode, Long excludeId) {
        if (CharSequenceUtil.isBlank(dsCode)) {
            throw new ServiceException(400, "数据源编码不能为空");
        }
        LambdaQueryWrapper<BpmDataSourceDO> wrapper = new LambdaQueryWrapper<BpmDataSourceDO>()
                .eq(BpmDataSourceDO::getDsCode, dsCode);
        if (excludeId != null) {
            wrapper.ne(BpmDataSourceDO::getId, excludeId);
        }
        if (bpmDataSourceMapper.selectCount(wrapper) > 0) {
            throw new ServiceException(400, "数据源编码已存在: " + dsCode);
        }
    }

    private Object execDict(Map<String, Object> config) {
        String dictType = String.valueOf(config.getOrDefault("dictType", "")).trim();
        if (CharSequenceUtil.isBlank(dictType)) {
            throw new ServiceException(400, "字典数据源未配置 dictType");
        }
        if (namedParameterJdbcTemplate == null) {
            return Collections.emptyList();
        }
        String sql = "SELECT label, value, color_type AS colorType FROM platform_dict_data " +
                "WHERE dict_type = :dictType AND status = 0 AND deleted = 0 ORDER BY sort ASC";
        Map<String, Object> p = Collections.singletonMap("dictType", dictType);
        return namedParameterJdbcTemplate.queryForList(sql, p);
    }

    private Object execSql(Map<String, Object> config, Map<String, Object> params) {
        String sql = String.valueOf(config.getOrDefault("sql", "")).trim();
        if (CharSequenceUtil.isBlank(sql)) {
            throw new ServiceException(400, "SQL 数据源未配置查询语句");
        }
        if (!sql.toUpperCase(Locale.ROOT).startsWith("SELECT") || UNSAFE_SQL_PATTERN.matcher(sql).find()) {
            throw new ServiceException(400, "SQL 数据源仅允许单条只读 SELECT 查询");
        }
        if (namedParameterJdbcTemplate == null) {
            return Collections.emptyList();
        }
        List<Map<String, Object>> rows = namedParameterJdbcTemplate.queryForList(sql, params);
        boolean singleRow = Boolean.TRUE.equals(config.get("singleRow"));
        if (singleRow) {
            return rows.isEmpty() ? Collections.emptyMap() : rows.get(0);
        }
        return rows;
    }

    private Object execHttp(Map<String, Object> config, Map<String, Object> params) {
        String url = resolvePlaceholders(String.valueOf(config.getOrDefault("url", "")), params);
        if (CharSequenceUtil.isBlank(url)) {
            throw new ServiceException(400, "HTTP 数据源未配置 url");
        }
        String methodStr = String.valueOf(config.getOrDefault("method", "GET")).toUpperCase(Locale.ROOT);
        Method method = "POST".equals(methodStr) ? Method.POST : Method.GET;
        HttpRequest req = HttpRequest.of(url).method(method).timeout(HTTP_TIMEOUT_MS);
        Object headersObj = config.get("headers");
        if (headersObj instanceof Map) {
            ((Map<?, ?>) headersObj).forEach((k, v) -> {
                if (k != null && v != null) {
                    req.header(String.valueOf(k), resolvePlaceholders(String.valueOf(v), params));
                }
            });
        }
        if (method == Method.GET) {
            req.form(params);
        } else {
            req.body(JsonUtils.toJsonString(params));
        }
        try (HttpResponse resp = req.execute()) {
            String body = resp.body();
            if (!resp.isOk()) {
                throw new ServiceException(500, "HTTP 数据源返回异常状态: " + resp.getStatus());
            }
            if (CharSequenceUtil.isBlank(body)) {
                return Collections.emptyMap();
            }
            if (body.trim().startsWith("[")) {
                return JsonUtils.parseArray(body, Map.class);
            }
            if (body.trim().startsWith("{")) {
                return JsonUtils.parseObject(body, Map.class);
            }
            return body;
        }
    }

    private Object execSpringBean(Map<String, Object> config, Map<String, Object> params) {
        String beanName = String.valueOf(config.getOrDefault("beanName", "")).trim();
        String methodName = String.valueOf(config.getOrDefault("methodName", "")).trim();
        if (CharSequenceUtil.isBlank(beanName) || CharSequenceUtil.isBlank(methodName)) {
            throw new ServiceException(400, "Spring Bean 数据源需配置 beanName 与 methodName");
        }
        Object bean = applicationContext.getBean(beanName);
        java.lang.reflect.Method target = ReflectionUtils.findMethod(bean.getClass(), methodName, Map.class);
        if (target != null) {
            return ReflectionUtils.invokeMethod(target, bean, params);
        }
        java.lang.reflect.Method noArg = ReflectionUtils.findMethod(bean.getClass(), methodName);
        if (noArg != null) {
            return ReflectionUtils.invokeMethod(noArg, bean);
        }
        throw new ServiceException(400, "未找到匹配方法: " + beanName + "#" + methodName);
    }

    private Map<String, Object> enrichContextParams(Map<String, Object> params) {
        Map<String, Object> merged = new HashMap<>();
        if (params != null) {
            merged.putAll(params);
        }
        Long tenantId = TenantContextHolder.getTenantId();
        LoginUser user = SecurityFrameworkUtils.getLoginUser();
        merged.putIfAbsent("tenantId", tenantId);
        if (user != null) {
            merged.putIfAbsent("userId", user.getId());
        }
        return merged;
    }

    private String resolvePlaceholders(String text, Map<String, Object> params) {
        if (CharSequenceUtil.isBlank(text) || params == null) {
            return text;
        }
        String res = text;
        for (Map.Entry<String, Object> entry : params.entrySet()) {
            if (entry.getValue() != null) {
                res = res.replace("${" + entry.getKey() + "}", String.valueOf(entry.getValue()));
            }
        }
        return res;
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> parseJsonMap(String json) {
        if (CharSequenceUtil.isBlank(json)) {
            return Collections.emptyMap();
        }
        try {
            Map<String, Object> map = JsonUtils.parseObject(json, Map.class);
            return map != null ? map : Collections.emptyMap();
        } catch (Exception e) {
            throw new ServiceException(400, "configJson 格式非法，必须为 JSON 对象");
        }
    }
}
