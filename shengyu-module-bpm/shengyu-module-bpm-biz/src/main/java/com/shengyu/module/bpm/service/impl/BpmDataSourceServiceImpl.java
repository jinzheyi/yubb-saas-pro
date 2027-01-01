package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.text.CharSequenceUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.datasource.BpmDataSourceExecutor;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmInstance;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.module.bpm.dal.dataobject.BpmDataSourceDO;
import com.shengyu.module.bpm.dal.dataobject.BpmInstanceExtInfo;
import com.shengyu.module.bpm.dal.mysql.BpmDataSourceMapper;
import com.shengyu.module.bpm.dal.mysql.BpmInstanceExtInfoMapper;
import com.shengyu.module.bpm.service.BpmDataSourceService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import jakarta.annotation.Resource;
import java.util.*;
import java.util.regex.Pattern;

@Slf4j
@Service
public class BpmDataSourceServiceImpl implements BpmDataSourceService {

    /** 数据源编码格式：字母开头，字母/数字/下划线，2~50 位 */
    private static final Pattern CODE_PATTERN = Pattern.compile("^[A-Za-z][A-Za-z0-9_]{1,49}$");

    @Resource
    private BpmDataSourceMapper bpmDataSourceMapper;

    @Resource
    private BpmDataSourceExecutor bpmDataSourceExecutor;

    @Resource
    private BpmEngine bpmEngine;

    @Resource
    private BpmInstanceExtInfoMapper bpmInstanceExtInfoMapper;

    @Resource
    private com.shengyu.module.system.api.user.AdminUserApi adminUserApi;

    @Lazy
    @Autowired(required = false)
    private IBpmProcessTaskService bpmProcessTaskService;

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

    @org.springframework.beans.factory.annotation.Value("${shengyu.demo.protection-enabled:false}")
    private boolean demoProtectionEnabled;

    @Override
    public void update(BpmDataSourceDO dataSource) {
        if (dataSource.getId() == null) {
            throw new ServiceException(400, "数据源ID不能为空");
        }
        if (demoProtectionEnabled) {
            BpmDataSourceDO existing = bpmDataSourceMapper.selectById(dataSource.getId());
            if (existing != null && Boolean.TRUE.equals(existing.getIsPreset())) {
                throw new ServiceException(403, "演示基线数据受保护，请复制或新建自己的数据进行测试");
            }
        }
        validateUniqueCode(dataSource.getDsCode(), dataSource.getId());
        bpmDataSourceMapper.updateById(dataSource);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void delete(Long id) {
        BpmDataSourceDO ds = bpmDataSourceMapper.selectById(id);
        if (ds == null) {
            return;
        }
        if (demoProtectionEnabled && Boolean.TRUE.equals(ds.getIsPreset())) {
            throw new ServiceException(403, "演示基线数据受保护，请复制或新建自己的数据进行测试");
        }
        // 唯一键为 uk(tenant_id, ds_code, deleted)：逻辑删除会把 deleted 置 1，
        // 若同租户同编码「删了再建再删」，第二条 deleted=1 会与历史删除行冲突报错。
        // 因此逻辑删除前先给编码追加唯一后缀（保留原编码语义由 deleted 行的名称/说明追溯）。
        bpmDataSourceMapper.update(null, new com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper<BpmDataSourceDO>()
                .eq(BpmDataSourceDO::getId, id)
                .set(BpmDataSourceDO::getDsCode, ds.getDsCode() + "_del_" + id));
        bpmDataSourceMapper.deleteById(id);
    }

    @Override
    public Object execute(String dsCode, Map<String, Object> params) {
        return executeWithSystemContext(dsCode, params, buildStartFormSystemContext(null));
    }

    @Override
    public Object execute(String dsCode, Map<String, Object> params, Long processInstanceId) {
        return executeWithSystemContext(dsCode, params, buildSystemContext(processInstanceId));
    }

    @Override
    public Object executeWithSystemContext(String dsCode, Map<String, Object> params, Map<String, Object> sysContext) {
        BpmDataSourceDO ds = bpmDataSourceMapper.selectOne(new LambdaQueryWrapper<BpmDataSourceDO>()
                .eq(BpmDataSourceDO::getDsCode, dsCode)
                .eq(BpmDataSourceDO::getStatus, 0)
                .last("LIMIT 1"));
        if (ds == null) {
            throw new ServiceException(404, "未找到已启用的数据源: " + dsCode);
        }
        return bpmDataSourceExecutor.execute(ds.getDsType(), ds.getConfigJson(), params,
                sysContext != null ? sysContext : Collections.emptyMap());
    }

    @Override
    public Object testExecute(String dsType, String configJson, Map<String, Object> params) {
        // 四类数据源执行与安全边界统一收敛在 core 执行引擎；
        // 试跑无流程上下文，按「发起单」语义提供发起人=当前登录用户，保证 ${sys.startUserId} 类默认值在试跑时也能生效
        return bpmDataSourceExecutor.execute(dsType, configJson, params, buildStartFormSystemContext(null));
    }

    /**
     * 构建流程上下文系统变量：审批中实例取实例创建人（发起人），发起单场景发起人=当前登录用户。
     * 查询顺序：引擎运行态实例 → 引擎归档实例 → 业务侧实例扩展表（归档数据被引擎逻辑删除时兜底）。
     * 键名见 core 的 {@link com.shengyu.framework.bpm.core.datasource.BpmSystemVars}。
     */
    private Map<String, Object> buildSystemContext(Long processInstanceId) {
        Map<String, Object> sys = new HashMap<>();
        if (processInstanceId == null) {
            return buildStartFormSystemContext(sys);
        }
        if (SecurityFrameworkUtils.getLoginUser() != null && bpmProcessTaskService != null) {
            bpmProcessTaskService.assertInstanceReadable(processInstanceId);
        }
        sys.put("processInstanceId", String.valueOf(processInstanceId));
        String startUserId = null;
        String startUserNickname = null;
        if (bpmEngine != null) {
            BpmInstance instance = bpmEngine.queryService().getInstance(processInstanceId);
            if (instance != null) {
                startUserId = instance.getCreateId();
                startUserNickname = instance.getCreateBy();
            } else {
                // 兼容已归档实例
                BpmHisInstance his = bpmEngine.queryService().getHistInstance(processInstanceId);
                if (his != null) {
                    startUserId = his.getCreateId();
                    startUserNickname = his.getCreateBy();
                }
            }
        }
        if (startUserId == null && bpmInstanceExtInfoMapper != null) {
            // 引擎侧查不到（如归档数据被逻辑删除）时，用业务侧实例扩展表兜底（发起时落库，保留发起人）
            BpmInstanceExtInfo ext = bpmInstanceExtInfoMapper.selectOne(new LambdaQueryWrapper<BpmInstanceExtInfo>()
                    .eq(BpmInstanceExtInfo::getInstanceId, processInstanceId)
                    .last("LIMIT 1"));
            if (ext != null) {
                startUserId = ext.getCreateId();
                startUserNickname = ext.getCreateBy();
            }
        }
        if (startUserId == null) {
            throw new ServiceException(404, "流程实例不存在: " + processInstanceId);
        }
        sys.put("startUserId", String.valueOf(startUserId));
        if (startUserNickname == null || startUserNickname.isEmpty()) {
            // 仅拿到发起人ID时补查姓名
            try {
                com.shengyu.module.system.api.user.dto.AdminUserRespDTO adminUser = adminUserApi.getUser(Long.valueOf(startUserId));
                if (adminUser != null) {
                    startUserNickname = adminUser.getNickname();
                }
            } catch (Exception ignored) {
                // 查不到用户时姓名保持未解析（占位符原样），不阻断取数
            }
        }
        if (startUserNickname != null && !startUserNickname.isEmpty()) {
            sys.put("startUserNickname", startUserNickname);
            // 双命名兼容：${sys.startUserName} 为历史裸变量名的 sys 前缀形式，与 ${sys.startUserNickname} 等价
            sys.put("startUserName", startUserNickname);
        }
        return sys;
    }

    /** 发起单（实例尚未创建）语义：发起人=当前登录用户 */
    private Map<String, Object> buildStartFormSystemContext(Map<String, Object> sys) {
        Map<String, Object> context = sys != null ? sys : new HashMap<>();
        LoginUser user = SecurityFrameworkUtils.getLoginUser();
        if (user != null && user.getId() != null) {
            context.put("startUserId", String.valueOf(user.getId()));
            if (user.getNickname() != null) {
                context.put("startUserNickname", user.getNickname());
                // 双命名兼容：${sys.startUserName} 与 ${sys.startUserNickname} 等价
                context.put("startUserName", user.getNickname());
            }
        }
        return context;
    }

    private void validateUniqueCode(String dsCode, Long excludeId) {
        if (CharSequenceUtil.isBlank(dsCode)) {
            throw new ServiceException(400, "数据源编码不能为空");
        }
        if (!CODE_PATTERN.matcher(dsCode.trim()).matches()) {
            throw new ServiceException(400, "数据源编码需以字母开头，仅包含字母、数字、下划线，长度 2~50");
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

}