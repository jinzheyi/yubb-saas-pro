package com.shengyu.module.bpm.framework.bpm.trigger;

import java.lang.annotation.*;

/**
 * 标记 Spring Bean 方法为可被 BPM 触发器/前后置处理器/生命周期钩子调用的标准业务动作
 */
@Target(ElementType.METHOD)
@Retention(RetentionPolicy.RUNTIME)
@Documented
public @interface BpmAction {

    /**
     * 动作唯一编码（如 hr_leave_freeze）
     */
    String code();

    /**
     * 动作中文名称（如 冻结员工假期额度）
     */
    String name();

    /**
     * 动作描述
     */
    String description() default "";

    /**
     * 入参说明列表（格式：paramKey:中文说明:默认来源类型(formField/systemVar/fixed):默认来源值）
     */
    String[] inputParams() default {};

    /**
     * 出参说明列表（格式：outputKey:中文说明）
     */
    String[] outputParams() default {};
}
