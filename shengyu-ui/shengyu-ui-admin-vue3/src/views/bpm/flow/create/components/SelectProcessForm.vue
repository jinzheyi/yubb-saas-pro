<template>
  <div class="select-process-form">
    <div class="select-process-form__trigger">
      <el-button type="primary" :icon="Plus" plain @click="selectProcessForm">
        {{ modelValue?.formId ? $t('bpm.k0811') : $t('bpm.k1393') }}
      </el-button>
      <div v-if="modelValue?.formId" class="selected-form-chip">
        <el-icon class="chip-icon"><Document /></el-icon>
        <span class="chip-name">{{ selected_label || modelValue?.formName || '-' }}</span>
        <el-tag v-if="selected?.type !== undefined" size="small" effect="light" round>
          {{ typeOptions_config[selected.type] || '-' }}
        </el-tag>
        <button type="button" class="chip-close" :title="$t('bpm.k1023')" @click="delProcessForm">
          <el-icon><Close /></el-icon>
        </button>
      </div>
    </div>

    <el-dialog
      v-model="visible"
      class="le-dialog local-select-process-form-dialog"
      :title="$t('bpm.k1393')"
      width="640px"
      append-to-body
      destroy-on-close
    >
      <div class="form-picker">
        <div class="form-picker__toolbar">
          <el-input
            v-model="searchKeyword"
            :placeholder="$t('bpm.k0716')"
            clearable
            :prefix-icon="Search"
            class="form-picker__search"
          />
          <div class="form-picker__tabs">
            <button
              v-for="tab in typeFilterTabs"
              :key="tab.value"
              type="button"
              class="picker-tab"
              :class="{ 'is-active': filterFormType === tab.value }"
              @click="filterFormType = tab.value"
            >
              {{ tab.label }}
            </button>
          </div>
        </div>

        <div v-loading="optionsRef.loading" class="form-picker__list">
          <div
            v-for="item in formList"
            :key="item.id"
            class="form-option-card"
            :class="{ 'is-selected': localValue === item.id }"
            @click="chooseItem(item)"
            @dblclick="handleDoubleClick(item)"
          >
            <div class="form-option-card__radio">
              <span class="radio-dot"></span>
            </div>
            <div class="form-option-card__icon">
              <el-icon><Document /></el-icon>
            </div>
            <div class="form-option-card__body">
              <div class="form-option-card__title">{{ item.name }}</div>
              <div v-if="item.remark" class="form-option-card__desc">{{ item.remark }}</div>
            </div>
            <div class="form-option-card__meta">
              <el-tag
                :type="item.type === 0 || item.type === '0' ? 'primary' : 'success'"
                size="small"
                effect="light"
                round
              >
                {{ typeOptions_config[item.type] || $t('bpm.k1120') }}
              </el-tag>
            </div>
          </div>

          <el-empty
            v-if="!optionsRef.loading && formList.length === 0"
            :description="$t('bpm.k0784')"
            :image-size="72"
          />
        </div>

        <div v-if="total > PAGE_SIZE" class="form-picker__pager">
          <el-pagination
            v-model:current-page="pageNo"
            :page-size="PAGE_SIZE"
            :total="total"
            layout="total, prev, pager, next"
            small
            background
            @current-change="handlePageChange"
          />
        </div>
      </div>

      <template #footer>
        <div class="dialog-footer">
          <span class="dialog-footer__hint">
            <template v-if="pendingSelected">
              {{ $t('bpm.k0532') }}<strong>{{ pendingSelected.name }}</strong>
            </template>
            <template v-else>{{ $t('bpm.k1251') }}</template>
          </span>
          <div class="dialog-footer__btns">
            <el-button @click="closeDialog">{{ $t('bpm.k0290') }}</el-button>
            <el-button type="primary" :disabled="!localValue" @click="submit">{{ $t('bpm.k0997') }}</el-button>
          </div>
        </div>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
  import { computed, nextTick, onMounted, type PropType, ref, watch } from 'vue';
  import { Close, Document, Plus, Search } from '@element-plus/icons-vue';
  import { debounce } from 'lodash-es';
  import formtemplate from '@/api/bpm/formtemplate.ts';
  import { typeOptions_config } from '@/views/bpm/flow/form/data';
import { bt } from '@/utils/bpmI18n'

  const props = defineProps({
    modelValue: {
      required: true,
      type: Object as PropType<{ formId: string; formName?: string }>,
      default: () => ({ formId: undefined, formName: undefined }),
    },
  });
  const emits = defineEmits(['update:modelValue']);

  const PAGE_SIZE = 10;

  const localValue = ref<any>(undefined);
  const searchKeyword = ref('');
  const filterFormType = ref<string>('all');
  const pageNo = ref(1);
  const total = ref(0);
  const formList = ref<any[]>([]);
  const selectedItem = ref<any>(null);

  watch(
    () => props.modelValue,
    (val) => {
      localValue.value = val?.formId;
      if (val?.formId && val.formId === selectedItem.value?.id) return;
      selectedItem.value = val?.formId ? { id: val.formId, name: val.formName } : null;
    }
  );

  const optionsRef = ref<{ loading: boolean }>({ loading: false });

  const loadFormTemplates = async () => {
    optionsRef.value.loading = true;
    try {
      const data: Record<string, any> = {};
      const kw = searchKeyword.value.trim();
      if (kw) data.name = kw;
      if (filterFormType.value !== 'all') data.type = Number(filterFormType.value);
      const res: any = await formtemplate.formTemplatePageApi({
        page: pageNo.value,
        pageSize: PAGE_SIZE,
        data,
      });
      formList.value = res?.records || res?.list || [];
      total.value = Number(res?.total ?? formList.value.length);
    } catch {
      formList.value = [];
      total.value = 0;
    } finally {
      optionsRef.value.loading = false;
    }
  };

  const reloadFirstPage = () => {
    pageNo.value = 1;
    loadFormTemplates();
  };

  const debouncedReload = debounce(reloadFirstPage, 300);
  let suppressSearchWatch = false;

  watch(searchKeyword, () => {
    if (suppressSearchWatch) return;
    debouncedReload();
  });

  watch(filterFormType, () => {
    if (suppressSearchWatch) return;
    debouncedReload.cancel();
    reloadFirstPage();
  });

  onMounted(loadFormTemplates);

  const typeFilterTabs = computed(() => {
    const tabs = [{ label: bt('bpm.k0180'), value: 'all' }];
    Object.entries(typeOptions_config || {}).forEach(([key, label]) => {
      tabs.push({ label: String(label), value: String(key) });
    });
    return tabs;
  });

  const selected = computed(() => {
    const formId = props.modelValue?.formId;
    if (selectedItem.value?.id === formId) return selectedItem.value;
    return formList.value.find((v) => v.id === formId);
  });

  const selected_label = computed(() => selected.value?.name);

  const pendingSelected = computed(() => {
    if (selectedItem.value?.id === localValue.value) return selectedItem.value;
    return formList.value.find((v) => v.id === localValue.value);
  });

  const visible = ref(false);

  const selectProcessForm = () => {
    visible.value = true;
    localValue.value = props.modelValue?.formId;
    selectedItem.value = props.modelValue?.formId
      ? { id: props.modelValue.formId, name: props.modelValue.formName }
      : null;
    suppressSearchWatch = true;
    searchKeyword.value = '';
    filterFormType.value = 'all';
    pageNo.value = 1;
    debouncedReload.cancel();
    loadFormTemplates();
    nextTick(() => {
      suppressSearchWatch = false;
    });
  };

  const chooseItem = (item: any) => {
    localValue.value = item.id;
    selectedItem.value = item;
  };

  const handlePageChange = () => {
    loadFormTemplates();
  };

  const delProcessForm = () => {
    emits('update:modelValue', {});
  };

  const closeDialog = () => {
    visible.value = false;
  };

  const handleDoubleClick = (item: any) => {
    chooseItem(item);
    submit();
  };

  const submit = () => {
    const chosen = pendingSelected.value;
    emits('update:modelValue', { formId: localValue.value, formName: chosen?.name });
    closeDialog();
  };
</script>

<style scoped lang="scss">
  .select-process-form__trigger {
    display: flex;
    align-items: center;
    flex-wrap: wrap;
    gap: 10px;
  }

  .selected-form-chip {
    display: inline-flex;
    align-items: center;
    gap: 7px;
    padding: 4px 10px;
    border: 1px solid #c7d2fe;
    border-radius: 8px;
    background: #eef2ff;
    color: #3730a3;
    font-size: 13px;

    .chip-icon {
      font-size: 14px;
      color: #4f46e5;
    }

    .chip-name {
      font-weight: 500;
      max-width: 240px;
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
    }

    .chip-close {
      display: inline-flex;
      align-items: center;
      justify-content: center;
      width: 18px;
      height: 18px;
      padding: 0;
      border: none;
      border-radius: 50%;
      background: transparent;
      color: #6366f1;
      cursor: pointer;
      transition: background-color 150ms ease, color 150ms ease;

      &:hover {
        background: #c7d2fe;
        color: #312e81;
      }
    }
  }

  .form-picker {
    display: flex;
    flex-direction: column;
    gap: 14px;

    &__toolbar {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      flex-wrap: wrap;
    }

    &__search {
      flex: 1;
      min-width: 220px;
    }

    &__tabs {
      display: inline-flex;
      align-items: center;
      gap: 4px;
      padding: 3px;
      border-radius: 8px;
      background: #f1f5f9;
    }

    &__list {
      display: flex;
      flex-direction: column;
      gap: 8px;
      max-height: 360px;
      min-height: 220px;
      overflow-y: auto;
      padding-right: 4px;
    }

    &__pager {
      display: flex;
      justify-content: flex-end;
    }
  }

  .picker-tab {
    padding: 5px 12px;
    border: none;
    border-radius: 6px;
    background: transparent;
    color: #475569;
    font-size: 12.5px;
    font-weight: 500;
    cursor: pointer;
    transition: background-color 150ms ease, color 150ms ease, box-shadow 150ms ease;

    &.is-active {
      background: #fff;
      color: var(--el-color-primary);
      box-shadow: 0 1px 2px rgb(15 23 42 / 8%);
    }
  }

  .form-option-card {
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 12px 14px;
    border: 1px solid #e2e8f0;
    border-radius: 10px;
    background: #fff;
    cursor: pointer;
    transition: border-color 150ms ease, background-color 150ms ease, box-shadow 150ms ease;

    &:hover {
      border-color: #cbd5e1;
      background: #f8fafc;
    }

    &.is-selected {
      border-color: var(--el-color-primary);
      background: #f5f7ff;
      box-shadow: 0 0 0 2px rgb(79 70 229 / 10%);

      .form-option-card__radio {
        border-color: var(--el-color-primary);
        background: var(--el-color-primary);

        .radio-dot {
          transform: scale(1);
        }
      }

      .form-option-card__icon {
        background: #e0e7ff;
        color: #4338ca;
      }
    }

    &__radio {
      display: flex;
      align-items: center;
      justify-content: center;
      width: 16px;
      height: 16px;
      border: 1.5px solid #cbd5e1;
      border-radius: 50%;
      flex-shrink: 0;
      transition: border-color 150ms ease, background-color 150ms ease;

      .radio-dot {
        width: 6px;
        height: 6px;
        border-radius: 50%;
        background: #fff;
        transform: scale(0);
        transition: transform 150ms ease;
      }
    }

    &__icon {
      display: flex;
      align-items: center;
      justify-content: center;
      width: 34px;
      height: 34px;
      border-radius: 8px;
      background: #f1f5f9;
      color: #64748b;
      font-size: 16px;
      flex-shrink: 0;
    }

    &__body {
      flex: 1;
      min-width: 0;
    }

    &__title {
      font-size: 13.5px;
      font-weight: 600;
      color: #0f172a;
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
    }

    &__desc {
      margin-top: 2px;
      font-size: 12px;
      color: #64748b;
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
    }

    &__meta {
      flex-shrink: 0;
    }
  }

  .dialog-footer {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    width: 100%;

    &__hint {
      font-size: 12.5px;
      color: #64748b;

      strong {
        color: #0f172a;
      }
    }

    &__btns {
      display: flex;
      align-items: center;
      gap: 8px;
    }
  }
</style>
<style lang="scss">
  .local-select-process-form-dialog {
    .el-dialog__body {
      padding: 16px 20px;
    }
  }
</style>
