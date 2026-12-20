<template>
  <div class="other-settings-wrapper">
    <div class="other-settings-panel">
      <div class="other-settings-setting-item">
        <div class="setting-label">提交人权限</div>
        <div class="setting-content">
          <div class="other-setting-checkbox-item">
            <el-checkbox v-model="processSetting.allowRevocation" label="允许撤销审批中的申请" />
          </div>
        </div>
      </div>
      <div class="other-settings-setting-item">
        <div class="setting-label">审批人权限</div>
        <div class="setting-content">
          <el-checkbox
            v-model="processSetting.allowRevocationNextNode"
            label="审批之后在下一个节点未处理前是否允许撤销当前审批（配置前已发起的审批不生效）"
          />
        </div>
      </div>
      <div class="other-settings-setting-item">
        <div class="setting-label">参与者权限</div>
        <div class="setting-content">
          <el-checkbox
            v-model="processSetting.allowCcAfterEnd"
            label="流程结束后，是否允许流程参与者进行手动抄送（配置前已发起的审批不生效）"
          />
        </div>
      </div>
      <div class="other-settings-setting-item">
        <div class="setting-label">连续审批节点设置</div>
        <div class="setting-content">
          <el-radio-group v-model="processSetting.repeatOperateSkip" class="other-settings-radio-group">
            <el-radio :label="3">不自动同意，每个节点都需要审批</el-radio>
            <el-radio :label="1">仅审批一次，后续重复的审批节点均自动同意</el-radio>
            <el-radio :label="2">仅针对连续审批的节点自动同意</el-radio>
          </el-radio-group>
        </div>
      </div>

      <div v-if="showLifecycleHooks" class="other-settings-setting-item">
        <div class="setting-label">
          <div class="flex items-center gap-1.5">
            <span>全局业务联动</span>
            <el-tag v-if="totalLifecycleHookCount > 0" size="small" type="primary">{{ totalLifecycleHookCount }}</el-tag>
          </div>
          <div class="mt-1 text-[12px] font-normal text-slate-400 leading-4 whitespace-normal">用于请假扣减、预算冻结等多情况全流程闭环</div>
        </div>
        <div class="setting-content space-y-3">
          <el-alert
            type="info"
            :closable="false"
            show-icon
            title="典型用法：提交前校验余额 → 发起后冻结额度 → 审批通过正式扣减 → 拒绝/撤销自动退还。每条规则均可配置「触发条件」实现按请假类型/金额等多情况分流，所有执行均可追溯与重试。"
          />
          <el-collapse>
            <el-collapse-item name="beforeSubmit">
              <template #title>
                <div class="flex items-center gap-2">
                  <span>① 提交申请前校验（如：检查假期余额或预算是否充足，不通过直接阻止提交）</span>
                  <el-tag v-if="safeLifecycleHooks.beforeSubmit?.length" size="small" type="primary">
                    {{ safeLifecycleHooks.beforeSubmit.length }} 条规则
                  </el-tag>
                </div>
              </template>
              <NodeHandlersPanel
                v-model="safeLifecycleHooks.beforeSubmit"
                :form-structure="formStructure"
                description="同步校验：支持多情况条件分流与字段比对（如 请假天数 <= 剩余年假）；校验失败将阻止用户发起申请"
                :show-on-error="false"
              />
            </el-collapse-item>
            <el-collapse-item name="onStart">
              <template #title>
                <div class="flex items-center gap-2">
                  <span>② 发起申请后触发（如：预占/冻结假期天数或预算金额）</span>
                  <el-tag v-if="safeLifecycleHooks.onStart?.length" size="small" type="primary">
                    {{ safeLifecycleHooks.onStart.length }} 条规则
                  </el-tag>
                </div>
              </template>
              <NodeHandlersPanel
                v-model="safeLifecycleHooks.onStart"
                :form-structure="formStructure"
                description="流程实例创建成功后触发，支持按表单条件分流执行资源预占或字段赋值"
                :show-sync-mode="true"
                :show-on-error="true"
              />
            </el-collapse-item>
            <el-collapse-item name="onApproveEnd">
              <template #title>
                <div class="flex items-center gap-2">
                  <span>③ 审批全部通过后触发（如：正式扣减额度、写入业务台账）</span>
                  <el-tag v-if="safeLifecycleHooks.onApproveEnd?.length" size="small" type="primary">
                    {{ safeLifecycleHooks.onApproveEnd.length }} 条规则
                  </el-tag>
                </div>
              </template>
              <NodeHandlersPanel
                v-model="safeLifecycleHooks.onApproveEnd"
                :form-structure="formStructure"
                description="流程正常审批办结时触发，支持按多情况分流执行最终业务入账"
                :show-sync-mode="true"
                :show-on-error="true"
              />
            </el-collapse-item>
            <el-collapse-item name="onTerminate">
              <template #title>
                <div class="flex items-center gap-2">
                  <span>④ 拒绝 / 撤销 / 终止时触发（如：自动退还/解冻已预占额度）</span>
                  <el-tag v-if="safeLifecycleHooks.onTerminate?.length" size="small" type="primary">
                    {{ safeLifecycleHooks.onTerminate.length }} 条规则
                  </el-tag>
                </div>
              </template>
              <NodeHandlersPanel
                v-model="safeLifecycleHooks.onTerminate"
                :form-structure="formStructure"
                description="流程非正常结束时触发，支持按多情况执行逆向补偿释放资源"
                :show-sync-mode="true"
                :show-on-error="true"
              />
            </el-collapse-item>
          </el-collapse>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup name="ProcessExtendSet" lang="ts">
  import { computed, watchEffect } from 'vue';
  import NodeHandlersPanel from '@/components/flowComponents/scWorkflow/components/NodeHandlersPanel.vue';

  const props = defineProps({
    processSetting: {
      type: Object,
      required: true,
    },
    formStructure: {
      type: Object,
      default: () => ({}),
    },
    showLifecycleHooks: {
      type: Boolean,
      default: true,
    },
  });

  const LIFECYCLE_KEYS = ['beforeSubmit', 'onStart', 'onApproveEnd', 'onTerminate'];

  const ensureLifecycleHooks = () => {
    const ps: any = props.processSetting;
    if (!ps) return {};
    if (!ps.lifecycleHooks || typeof ps.lifecycleHooks !== 'object') {
      ps.lifecycleHooks = {};
    }
    LIFECYCLE_KEYS.forEach((key) => {
      if (!Array.isArray(ps.lifecycleHooks[key])) {
        ps.lifecycleHooks[key] = [];
      }
    });
    if (!ps.repeatOperateSkip) {
      ps.repeatOperateSkip = 3;
    }
    return ps.lifecycleHooks;
  };

  watchEffect(() => {
    ensureLifecycleHooks();
  });

  const safeLifecycleHooks = computed(() => {
    const hooks = (props.processSetting as any)?.lifecycleHooks;
    if (hooks && typeof hooks === 'object') {
      return hooks;
    }
    return {
      beforeSubmit: [],
      onStart: [],
      onApproveEnd: [],
      onTerminate: [],
    };
  });

  const totalLifecycleHookCount = computed(() => {
    const h = safeLifecycleHooks.value || {};
    return LIFECYCLE_KEYS.reduce((sum, key) => sum + (h[key]?.length || 0), 0);
  });
</script>

<style scoped lang="scss">
  .other-settings-wrapper {
    box-sizing: border-box;
    padding: 20px 24px;
    overflow-y: auto;
    height: 100%;
    background-color: var(--ai-canvas, var(--el-bg-color-page));
    display: flex;
    flex-direction: column;
  }

  .other-settings-panel {
    width: 100%;
    box-sizing: border-box;
    padding: 8px 32px;
    background-color: var(--ai-surface, var(--el-bg-color));
    border: 1px solid var(--ai-border, var(--el-border-color-lighter));
    border-radius: 14px;
    box-shadow: var(--ai-shadow-card);
    text-align: left;
    display: flex;
    flex-direction: column;
  }

  .other-settings-setting-item {
    display: flex;
    align-items: flex-start;
    gap: 24px;
    padding: 20px 0;
    border-bottom: 1px solid var(--ai-border, var(--el-border-color-lighter));

    &:last-child {
      border-bottom: none;
    }

    .setting-label {
      width: 140px;
      padding-top: 2px;
      color: var(--ai-text-strong, var(--el-text-color-primary));
      font-size: 14px;
      font-weight: 500;
      line-height: 22px;
      white-space: nowrap;
      flex-shrink: 0;
      flex-grow: 0;
    }

    .setting-content {
      flex: 1;
      min-width: 0;
    }

    :deep(.el-checkbox) {
      height: auto;
      align-items: flex-start;
      white-space: normal;

      .el-checkbox__input {
        margin-top: 3px;
      }

      .el-checkbox__label {
        line-height: 22px;
        white-space: normal;
        color: var(--ai-text, var(--el-text-color-regular));
      }
    }

    .other-settings-radio-group {
      display: flex;
      flex-wrap: wrap;
      gap: 10px 28px;

      :deep(.el-radio) {
        margin-right: 0;
        height: 26px;
      }
    }
  }

  :deep(.other-setting-checkbox-item) {
    .el-checkbox {
      height: var(--el-checkbox-height, 20px);
      &.is-checked {
        .el-checkbox__label {
          color: var(--el-color-info-light);
        }
      }
    }
  }
</style>
