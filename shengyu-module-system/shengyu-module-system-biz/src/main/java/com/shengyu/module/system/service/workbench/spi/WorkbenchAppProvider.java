package com.shengyu.module.system.service.workbench.spi;

import java.util.List;

/**
 * 工作台应用提供者 SPI（策略链模式）
 *
 * <p>首期实现：BuiltinWorkbenchAppProvider（内置真实套件）+ PluginWorkbenchAppProvider（插件市场零运维自动联动）。
 * 后期扩展租户自建 H5 或第三方微应用时，仅需新增 Provider Bean 即可自动聚合，无需修改主聚合服务。</p>
 *
 * @author 圣钰科技
 */
public interface WorkbenchAppProvider {

    /**
     * 提供者执行顺序（越小越靠前）
     */
    int getOrder();

    /**
     * 加载当前租户与用户可见的工作台应用列表
     */
    List<WorkbenchAppItem> loadVisibleApps(WorkbenchContext ctx);

}
