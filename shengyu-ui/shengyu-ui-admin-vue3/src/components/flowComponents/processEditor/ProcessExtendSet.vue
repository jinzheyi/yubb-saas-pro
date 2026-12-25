<template>
  <div class="other-settings-wrapper">
    <div class="other-settings-panel">
      <div class="other-settings-setting-item">
        <div class="setting-label">{{ $t('bpm.k0693') }}</div>
        <div class="setting-content">
          <div class="other-setting-checkbox-item">
            <el-checkbox v-model="processSetting.allowRevocation" :label="$t('bpm.k0162')" />
          </div>
        </div>
      </div>
      <div class="other-settings-setting-item">
        <div class="setting-label">{{ $t('bpm.k0453') }}</div>
        <div class="setting-content">
          <el-checkbox
            v-model="processSetting.allowRevocationNextNode"
            :label="$t('bpm.k0446')"
          />
        </div>
      </div>
      <div class="other-settings-setting-item">
        <div class="setting-label">{{ $t('bpm.k0265') }}</div>
        <div class="setting-content">
          <el-checkbox
            v-model="processSetting.allowCcAfterEnd"
            :label="$t('bpm.k0910')"
          />
        </div>
      </div>
      <div class="other-settings-setting-item">
        <div class="setting-label">{{ $t('bpm.k1364') }}</div>
        <div class="setting-content">
          <el-radio-group v-model="processSetting.repeatOperateSkip" class="other-settings-radio-group">
            <el-radio :value="3">{{ $t('bpm.k0067') }}</el-radio>
            <el-radio :value="1">{{ $t('bpm.k0100') }}</el-radio>
            <el-radio :value="2">{{ $t('bpm.k0104') }}</el-radio>
          </el-radio-group>
        </div>
      </div>

      <div v-if="showLifecycleHooks" class="other-settings-setting-item">
        <div class="setting-label">
          <div class="flex items-center gap-1.5">
            <span>{{ $t('bpm.k0178') }}</span>
            <el-tag v-if="totalLifecycleHookCount > 0" size="small" type="primary">{{ totalLifecycleHookCount }}</el-tag>
          </div>
          <div class="mt-1 text-[12px] font-normal text-slate-400 leading-4 whitespace-normal">{{ $t('bpm.k0969') }}</div>
        </div>
        <div class="setting-content space-y-3">
          <el-alert
            type="info"
            :closable="false"
            show-icon
            :title="$t('bpm.k0199')"
          />
          <el-collapse>
            <el-collapse-item name="beforeSubmit">
              <template #title>
                <div class="flex items-center gap-2">
                  <span>{{ $t('bpm.k0036') }}</span>
                  <el-tag v-if="safeLifecycleHooks.beforeSubmit?.length" size="small" type="primary">
                    {{ safeLifecycleHooks.beforeSubmit.length }} 条规则
                  </el-tag>
                </div>
              </template>
              <NodeHandlersPanel
                v-model="safeLifecycleHooks.beforeSubmit"
                :form-structure="formStructure"
                :description="$t('bpm.k0331')"
                :show-on-error="false"
              />
            </el-collapse-item>
            <el-collapse-item name="onStart">
              <template #title>
                <div class="flex items-center gap-2">
                  <span>{{ $t('bpm.k0038') }}</span>
                  <el-tag v-if="safeLifecycleHooks.onStart?.length" size="small" type="primary">
                    {{ safeLifecycleHooks.onStart.length }} 条规则
                  </el-tag>
                </div>
              </template>
              <NodeHandlersPanel
                v-model="safeLifecycleHooks.onStart"
                :form-structure="formStructure"
                :description="$t('bpm.k0891')"
                :show-sync-mode="true"
                :show-on-error="true"
              />
            </el-collapse-item>
            <el-collapse-item name="onApproveEnd">
              <template #title>
                <div class="flex items-center gap-2">
                  <span>{{ $t('bpm.k0041') }}</span>
                  <el-tag v-if="safeLifecycleHooks.onApproveEnd?.length" size="small" type="primary">
                    {{ safeLifecycleHooks.onApproveEnd.length }} 条规则
                  </el-tag>
                </div>
              </template>
              <NodeHandlersPanel
                v-model="safeLifecycleHooks.onApproveEnd"
                :form-structure="formStructure"
                :description="$t('bpm.k0903')"
                :show-sync-mode="true"
                :show-on-error="true"
              />
            </el-collapse-item>
            <el-collapse-item name="onTerminate">
              <template #title>
                <div class="flex items-center gap-2">
                  <span>{{ $t('bpm.k0043') }}</span>
                  <el-tag v-if="safeLifecycleHooks.onTerminate?.length" size="small" type="primary">
                    {{ safeLifecycleHooks.onTerminate.length }} 条规则
                  </el-tag>
                </div>
              </template>
              <NodeHandlersPanel
                v-model="safeLifecycleHooks.onTerminate"
                :form-structure="formStructure"
                :description="$t('bpm.k0918')"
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
