<script setup>
  // lang="ts"
  import { computed, watch, ref, nextTick, onUnmounted, provide } from 'vue';
  import printJS from 'print-js';
  // import VueQrcode from '@chenfengyuan/vue-qrcode';
  import { erFormPreview } from '@/components/flowComponents/packages/formEditor';
  import { useUserStore } from '@/store/modules/user';
  import dayjs from 'dayjs';
  import { listPrintTemplateByFormApi } from '@/api/bpm/printTemplate';
  import { escapeHtml, sanitizeHtml } from './config';
  const userStore = useUserStore();
  // import type { PropType } from 'vue'
  // 若有需要自行编辑 QR Code ...
  const props = defineProps({
    modelValue: {
      type: Boolean,
      default: false,
    },
    taskId: {
      type: String,
      default: undefined,
    },
    innerTable: {
      type: String,
      default: '',
    },
    opts: {
      type: Object, //  as PropType<{ formStructure: { fields: any[]; list: any[] }; formData: any }>,
      default: () => ({
        formStructure: {
          fields: [],
          list: [],
        },
        formData: {},
      }),
    },
    currentTaskRow: {
      type: Object,
      default: () => ({}),
    },
    steps: {
      type: Array,
      default: () => [],
    },
    formTemplateId: {
      type: [String, Number],
      default: undefined,
    },
  });

  const $myEmit = defineEmits(['update:modelValue']);
  provide('bpmApprovalRecords', computed(() => props.steps || []));

  // 套打模板（${fieldKey} 占位符 + 系统变量渲染后打印/另存 PDF）
  const printTemplates = ref([]);
  const selectedTemplateId = ref('');
  const renderedTemplateHtml = ref('');
  const loadPrintTemplates = async () => {
    try {
      const res = await listPrintTemplateByFormApi(props.formTemplateId || undefined);
      const list = Array.isArray(res) ? res : (res?.records || []);
      printTemplates.value = list.filter((t) => t.status === undefined || t.status === 0);
    } catch (e) {
      printTemplates.value = [];
    }
  };
  const renderTemplate = (content) => {
    const formData = props.opts?.formData || {};
    const sys = {
      processName: props.currentTaskRow?.processName || '',
      createBy: props.currentTaskRow?.createBy || '',
      createTime: formatPrintTime(props.currentTaskRow?.createTime),
      processNo: props.currentTaskRow?.instanceId != null ? String(props.currentTaskRow.instanceId) : '',
      instanceId: props.currentTaskRow?.instanceId != null ? String(props.currentTaskRow.instanceId) : '',
    };
    const sanitized = sanitizeHtml(String(content || ''));
    return sanitized.replace(/\$\{([^}]+)\}/g, (match, key) => {
      const k = String(key).trim();
      if (sys[k] !== undefined && sys[k] !== '') return escapeHtml(sys[k]);
      const v = formData[k];
      if (v === undefined || v === null) return '';
      return escapeHtml(typeof v === 'object' ? JSON.stringify(v) : String(v));
    });
  };
  watch(selectedTemplateId, (id) => {
    const tpl = printTemplates.value.find((t) => String(t.id) === String(id));
    renderedTemplateHtml.value = tpl ? renderTemplate(tpl.content) : '';
  });
  const submitTemplateForm = () => {
    if (!renderedTemplateHtml.value) return;
    printJS({
      printable: 'printJS-template-form',
      type: 'html',
      scanStyles: true,
      targetStyles: ['*'],
      style: `@page { size: A4; margin: 12mm; }`,
    });
  };

  const visibleDialog = computed({
    get() {
      return props.modelValue;
    },
    set(val) {
      $myEmit('update:modelValue', val);
    },
  });
  const PreviewRef = ref();
  let time = null;
  watch(
    () => props.modelValue,
    (bool) => {
      if (bool) {
        if (time) clearTimeout(time);
        loadPrintTemplates();
        nextTick(() => {
          const { formStructure = { fields: [], list: [] }, formData = {} } = props.opts || {};
          const _formStructure = { ...formStructure };
          _formStructure.fields = (formStructure.fields || []).map((item1) => {
            return {
              ...item1,
              options: {
                ...item1.options,
                disabled: true,
              },
            };
          });
          PreviewRef.value?.setData?.(_formStructure, formData);
          // console.error(PreviewRef, 'PreviewRef')
          time = setTimeout(() => {
            const textarea_s = [...document.querySelectorAll('.local_print-table .el-textarea__inner')];
            textarea_s.forEach((el) => {
              // console.error(el, 'v... el.scrollHeight', el.scrollHeight)
              el.style.height = el.scrollHeight + 'px'; // 188px !important
            });
          }, 300);
        });
      }
    },
    { immediate: true }
  );
  const formatPrintTime = (val) => {
    if (!val) return '-';
    const num = Number(val);
    const d = !Number.isNaN(num) && String(val).trim().length >= 10 ? dayjs(num) : dayjs(val);
    return d.isValid() ? d.format('YYYY-MM-DD HH:mm:ss') : String(val);
  };

  const verifyCode = computed(() => {
    const id = String(props.currentTaskRow?.instanceId || '0');
    let hash = 0;
    for (let i = 0; i < id.length; i++) {
      hash = (hash * 31 + id.charCodeAt(i)) >>> 0;
    }
    return `SY-${id.slice(-6)}-${hash.toString(16).toUpperCase().padStart(6, '0')}`;
  });

  const submitForm = () => {
    printJS({
      printable: 'printJS-form',
      type: 'html',
      scanStyles: false,
      targetStyles: [],
      style: `
        @page { size: A4 portrait; margin: 12mm; }
        * { box-sizing: border-box; }
        html, body {
          margin: 0;
          padding: 0;
          background: #ffffff !important;
          color: #111827 !important;
          font-family: -apple-system, BlinkMacSystemFont, "PingFang SC", "Microsoft YaHei", sans-serif;
          font-size: 13px;
          -webkit-print-color-adjust: exact;
          print-color-adjust: exact;
        }
        #printJS-form, .print-paper-sheet {
          width: 100% !important;
          background: #ffffff !important;
          color: #111827 !important;
          border: none !important;
          padding: 0 !important;
          margin: 0 !important;
        }
        .text-center { text-align: center; }
        .flex { display: flex; }
        .flex-wrap { flex-wrap: wrap; }
        .justify-between { justify-content: space-between; }
        .items-center { align-items: center; }
        .gap-2 { gap: 8px; }
        .mb-2 { margin-bottom: 8px; }
        .mt-4 { margin-top: 14px; }
        .mt-5 { margin-top: 18px; }
        .pb-3 { padding-bottom: 8px; }
        .pt-3 { padding-top: 8px; }
        .font-semibold, .font-medium { font-weight: 600; }
        .border-b { border-bottom: 1px solid #94a3b8; }
        .border-t { border-top: 1px solid #94a3b8; }
        table {
          width: 100% !important;
          border-collapse: collapse !important;
          table-layout: fixed !important;
          background: #ffffff !important;
        }
        th, td {
          border: 1px solid #334155 !important;
          padding: 6px 8px !important;
          color: #111827 !important;
          background: #ffffff !important;
          vertical-align: middle !important;
          word-break: break-word !important;
          font-size: 12px !important;
        }
        th, .print-audit-table thead th, .er-subform-grid thead th {
          background: #f1f5f9 !important;
          font-weight: 600 !important;
        }
        .print-audit-table {
          margin-top: 8px !important;
        }
        .er-paper-title {
          text-align: center;
          font-size: 18px;
          font-weight: 700;
          margin: 10px 0;
          color: #111827 !important;
        }
        .el-form-item {
          margin: 0 !important;
        }
        .el-input__wrapper,
        .el-select__wrapper,
        .el-textarea__inner {
          background: transparent !important;
          box-shadow: none !important;
          border: none !important;
          padding: 0 !important;
          color: #111827 !important;
          -webkit-text-fill-color: #111827 !important;
        }
        .el-input__inner,
        .el-select__selected-item,
        .el-textarea__inner {
          color: #111827 !important;
          -webkit-text-fill-color: #111827 !important;
          background: transparent !important;
          font-size: 12px !important;
        }
        textarea.el-textarea__inner {
          height: auto !important;
          min-height: 20px !important;
          resize: none !important;
          overflow: visible !important;
        }
        .el-upload,
        .el-button,
        .er-subform-toolbar,
        .er-subform-pagination,
        .el-pagination,
        .el-input__prefix,
        .el-input__suffix,
        .el-select__suffix,
        .el-checkbox__input,
        .el-upload-list__item-status-label {
          display: none !important;
        }
        .el-upload-list {
          list-style: none;
          margin: 4px 0 0;
          padding: 0;
        }
        .el-upload-list__item {
          font-size: 12px;
          color: #111827 !important;
        }
        .er-approval-opinion {
          color: #111827 !important;
          line-height: 1.5;
        }
        img {
          max-height: 44px;
          object-fit: contain;
          filter: none !important;
        }
        .page-break { page-break-before: always; }
      `,
    });
  };

  onUnmounted(() => {
    if (time) {
      clearTimeout(time);
      time = null;
    }
  });

  const userInfo = computed(() => {
    const _info = userStore.getUser || {};
    const nickname = _info.nickname || '';
    return { ..._info, nickname, userNameF: nickname.substring(0, 1) };
  });

  const closeDialog = () => {
    $myEmit('update:modelValue', false);
  };
  const qrUrl = computed(() => {
    // 详情统一收敛到流程中心抽屉，扫码后按 instanceId 直接打开详情
    const base = import.meta.env.VITE_BASE_PATH || '/';
    const normalizedBase = base.endsWith('/') ? base : `${base}/`;
    const instanceId = encodeURIComponent(String(props.currentTaskRow?.instanceId || ''));
    return `${location.origin}${normalizedBase}bpm/center?instanceId=${instanceId}`;
  });
</script>

<template>
  <el-dialog v-model="visibleDialog" class="le-dialog self-position" :title="$t('bpm.k0644')" width="min(980px, 92vw)" destroy-on-close :close-on-click-modal="false">
    <div class="mb-3 flex flex-wrap items-center gap-2 rounded-lg border border-[var(--el-border-color-lighter)] bg-[var(--el-fill-color-light)] px-3 py-2">
      <span class="text-[13px] text-[var(--el-text-color-regular)]">{{ $t('bpm.k0410') }}</span>
      <el-select v-model="selectedTemplateId" clearable :placeholder="$t('bpm.k0063')" style="width: 260px" size="small">
        <el-option v-for="t in printTemplates" :key="t.id" :value="t.id" :label="t.name" />
      </el-select>
      <el-button v-if="selectedTemplateId && renderedTemplateHtml" type="primary" size="small" @click="submitTemplateForm">
        {{ $t('bpm.k0407') }}
      </el-button>
      <span class="text-xs text-[var(--el-text-color-secondary)]">{{ $t('bpm.k0922') }}</span>
    </div>
    <div
      v-if="selectedTemplateId && renderedTemplateHtml"
      id="printJS-template-form"
      class="print-paper-sheet mb-4 rounded-lg p-4 text-[14px] leading-7"
      v-html="renderedTemplateHtml"
    ></div>
    <div id="printJS-form" class="print-paper-sheet w-full text-[15px]">
      <div class="mb-[20px] text-center text-[22px] font-semibold text-[var(--el-text-color-primary)]">{{ currentTaskRow?.processName || $t('bpm.k0081') }}</div>

      <div class="flex flex-wrap justify-between gap-2 border-b border-[var(--el-border-color-lighter)] pb-3 text-[13px] text-[var(--el-text-color-secondary)]">
        <div>{{ $t('bpm.k0477') }}<span class="font-medium text-[var(--el-text-color-primary)]">{{ currentTaskRow?.instanceId }}</span></div>
        <div>{{ $t('bpm.k0281') }}<span class="font-medium text-[var(--el-text-color-primary)]">{{ currentTaskRow?.createBy || '-' }}</span></div>
        <div>{{ $t('bpm.k0696') }}<span class="font-medium text-[var(--el-text-color-primary)]">{{ formatPrintTime(currentTaskRow?.createTime) }}</span></div>
      </div>

      <div class="local_print-table my-[14px]">
        <erFormPreview v-show="opts.formStructure?.fields?.length" ref="PreviewRef" :is-show-complete-button="false" />
      </div>

      <!-- 审批流转与签批记录 -->
      <div v-if="steps && steps.length" class="mt-4">
        <div class="mb-2 text-[14px] font-semibold text-[var(--el-text-color-primary)]">{{ $t('bpm.k0476') }}</div>
        <table class="print-audit-table w-full border-collapse text-[13px]">
          <thead>
            <tr class="bg-[var(--el-fill-color-light)]">
              <th class="border border-[var(--el-border-color)] px-2.5 py-1.5 text-left">{{ $t('bpm.k0478') }}</th>
              <th class="border border-[var(--el-border-color)] px-2.5 py-1.5 text-left">{{ $t('bpm.k0379') }}</th>
              <th class="border border-[var(--el-border-color)] px-2.5 py-1.5 text-left">{{ $t('bpm.k0463') }}</th>
              <th class="border border-[var(--el-border-color)] px-2.5 py-1.5 text-left">{{ $t('bpm.k0381') }}</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="(s, idx) in steps" :key="idx">
              <td class="border border-[var(--el-border-color)] px-2.5 py-1.5">{{ s.taskName || '-' }}</td>
              <td class="border border-[var(--el-border-color)] px-2.5 py-1.5">{{ s.createBy || '-' }}</td>
              <td class="border border-[var(--el-border-color)] px-2.5 py-1.5">{{ s.taskName === '发起人' ? $t('bpm.k0697') : (s.content?.opinion || '-') }}</td>
              <td class="border border-[var(--el-border-color)] px-2.5 py-1.5">{{ formatPrintTime(s.createTime) }}</td>
            </tr>
          </tbody>
        </table>
      </div>

      <div class="mt-5 flex flex-wrap items-center justify-between border-t border-[var(--el-border-color-lighter)] pt-3 text-[12px] text-[var(--el-text-color-secondary)]">
        <div>打印人：{{ userInfo.nickname || currentTaskRow?.createBy || '' }}</div>
        <div>打印时间：{{ dayjs().format('YYYY-MM-DD HH:mm:ss') }}</div>
        <div>{{ $t('bpm.k1443') }}<span class="font-mono font-semibold text-[var(--el-text-color-primary)]">{{ verifyCode }}</span></div>
      </div>
    </div>
    <template #footer>
      <span class="dialog-footer">
        <el-button class="dialog-btn" @click="closeDialog">{{ $t('bpm.k0290') }}</el-button>
        <el-button type="primary" class="dialog-btn" @click="submitForm">{{ $t('bpm.k0643') }}</el-button>
      </span>
    </template>
  </el-dialog>
</template>

<style scoped lang="scss">
  .print-paper-sheet {
    background: var(--el-bg-color);
    color: var(--el-text-color-primary);
    padding: 20px;
    border-radius: 8px;
    border: 1px solid var(--el-border-color-lighter);
  }
  @media print {
    .print-paper-sheet {
      background: #ffffff !important;
      color: #1e293b !important;
      border: none !important;
      color-scheme: light;
      --el-bg-color: #ffffff;
      --el-fill-color-blank: #ffffff;
      --el-fill-color-light: #f8fafc;
      --el-text-color-primary: #1e293b;
      --el-text-color-regular: #334155;
      --el-text-color-secondary: #64748b;
      --el-border-color: #cbd5e1;
      --el-border-color-light: #e2e8f0;
      --el-border-color-lighter: #e2e8f0;
      --el-disabled-bg-color: #ffffff;
      --el-disabled-text-color: #1e293b;
    }
  }
  .print-table {
    width: 100%;
    border-collapse: collapse;
    border-radius: 10px;
  }
  th,
  td {
    border: 1px solid var(--el-border-color);
    padding: 12px;
    text-align: left;
  }
  /*th {
	//background-color: #f2f2f2;
}
tr:nth-child(even) {
	background-color: #f9f9f9;
}*/
  .submitter {
    font-weight: bold;
  }
  /* 设置第一列的宽度为200px */
  th:first-child,
  td:first-child {
    width: 200px; /* 设置第一列的宽度 */
  }
  .local_print-table {
    // 屏幕预览态：完全跟随系统明暗主题变量，隐藏上传按钮与分页器，避免黑白穿插
    :deep(.er-paper-theme),
    :deep(.er-paper-sheet),
    :deep(.Everright-formEditor-TableLayout),
    :deep(.Everright-formEditor-TableLayout table),
    :deep(.Everright-formEditor-TableLayout td),
    :deep(.er-subform-grid),
    :deep(.er-subform-grid td) {
      background: var(--el-bg-color) !important;
      color: var(--el-text-color-primary) !important;
      border-color: var(--el-border-color) !important;
    }
    :deep(.er-paper-theme) {
      max-width: 100% !important;
      padding: 6px 4px 12px !important;
    }
    :deep(.er-paper-title) {
      color: var(--el-text-color-primary) !important;
    }
    :deep(.er-subform-scroll),
    :deep(.Everright-formEditor-SubformLayout) {
      overflow-x: auto;
    }
    :deep(.er-subform-grid) {
      width: 100% !important;
      table-layout: fixed !important;
    }
    :deep(.er-subform-grid th) {
      background: var(--el-fill-color-light) !important;
      color: var(--el-text-color-primary) !important;
      border-color: var(--el-border-color) !important;
      padding: 6px 4px !important;
      font-size: 12px !important;
      word-break: break-word;
    }
    :deep(.er-subform-grid td) {
      padding: 5px 4px !important;
      font-size: 12px !important;
      vertical-align: middle !important;
      word-break: break-word;
      overflow: hidden;
    }
    :deep(.el-input__wrapper),
    :deep(.el-select__wrapper),
    :deep(.el-textarea__inner) {
      background: transparent !important;
      box-shadow: none !important;
      padding: 0 2px !important;
      min-height: 22px !important;
    }
    :deep(.el-input__prefix),
    :deep(.el-input__suffix),
    :deep(.el-select__suffix) {
      display: none !important;
    }
    :deep(.el-input__inner),
    :deep(.el-textarea__inner),
    :deep(.el-select__selected-item) {
      color: var(--el-text-color-primary) !important;
      -webkit-text-fill-color: var(--el-text-color-primary) !important;
      font-size: 12px !important;
      line-height: 1.4 !important;
      padding: 0 !important;
    }
    :deep(.el-textarea__inner) {
      resize: none !important;
      overflow: hidden !important;
    }
    :deep(.el-input-number) {
      width: 100% !important;
    }
    :deep(.el-input-number__decrease),
    :deep(.el-input-number__increase) {
      display: none !important;
    }
    :deep(.el-date-editor.el-input),
    :deep(.el-select) {
      width: 100% !important;
      min-width: 0 !important;
    }
    :deep(.er-approval-opinion),
    :deep(.er-approval-opinion .opinion-entry),
    :deep(.er-approval-opinion span),
    :deep(.er-approval-opinion div) {
      color: var(--el-text-color-primary) !important;
    }
    :deep(.el-upload),
    :deep(.er-subform-toolbar),
    :deep(.er-subform-pagination) {
      display: none !important;
    }
    :deep(.Everright-formEditor-InlineLayout) {
      // 100% 展示用
      & > div {
        flex-direction: column;
      }
      .Everright-formEditor-selectElement {
        padding: 0;
        width: 100%;
        // 非100% 展示用
        /*& + .Everright-formEditor-selectElement {
				margin-left: -1px;
			}*/
      }
      .el-form-item {
        border: 1px solid var(--el-border-color);
        margin-bottom: 0;
        .el-form-item__label {
          padding: 0 6px;
        }
        .el-form-item__content {
          min-height: 32px;
          border-left: 1px solid var(--el-border-color);
          // 富文本
          .Everright-ckeditor-Main {
            .Everright-ckeditor-Main__toolbar {
              display: none;
            }
            .ck-content {
              border: 0 !important;
              height: max-content;
            }
          }
          // 签名
          .Everright-formEditor-FormTypesSignature_pc {
            border: 0;
            &__noData {
              display: none;
            }
          }
          // 角色
          .Everright-formEditor-FormTypesSelectRole_pc,
          .Everright-formEditor-FormTypesSelectUser_pc {
            .el-button {
              display: none;
            }
            .avatar {
              background: transparent;
              .icon {
                display: none;
              }
              .name {
                //width: fit-content;
                ////max-width: unset;
                //max-width: max-content;
                overflow: visible;
              }
            }
          }
          // iframe
          .Everright-formEditor-FormTypesIframe_pc {
            display: none;
          }
          // 部门（el-cascader）
          //.Everright-formEditor-FormTypesSelectDepart_pc {
          .el-cascader {
            .el-input__wrapper {
              background-color: transparent;
              box-shadow: unset;
            }
            .el-input__suffix {
              display: none;
            }
          }
          // 选择字典（.el-select）
          //.Everright-formEditor-FormTypesSelectDict_pc {
          .el-select {
            .el-input {
              &__wrapper {
                background-color: transparent;
                box-shadow: unset;
              }
              &__suffix {
                display: none;
              }
            }
          }
          // input
          .el-input {
            &__wrapper {
              background-color: transparent;
              box-shadow: unset;
            }
            &__inner {
              color: var(--el-text-color-regular);
              -webkit-text-fill-color: var(--el-text-color-regular);
              &::placeholder {
                -webkit-text-fill-color: transparent;
              }
            }
            &__prefix,
            &__suffix {
              display: none;
            }
          }
          // el-input-number
          .el-input-number {
            &__decrease,
            &__increase {
              display: none;
            }
            .el-input__wrapper {
              padding: 0 10px;
            }
          }
          // textarea
          .el-textarea {
            &__inner {
              background-color: transparent;
              color: var(--el-text-color-regular);
              height: max-content;
              min-height: max-content !important;
              overflow-y: hidden;
              resize: none;
              box-shadow: none;
              &::placeholder {
                -webkit-text-fill-color: transparent;
              }
            }
          }
          // el-switch
          .el-switch {
            padding-left: 10px;
            color: var(--el-text-color-regular);
            opacity: 1;
            &::before {
              //content: '否';
              content: '关';
            }
            &.is-checked {
              &::before {
                //content: '是';
                content: '开';
              }
            }
            &__core {
              display: none;
            }
          }
          // 文件上传(img)
          .el-upload-list {
            .el-upload {
              display: none !important;
            }
            &__item {
              border: 1px solid var(--el-text-color-regular);
              &-status-label {
                display: none;
              }
              &-actions {
                display: none;
              }
            }
          }
          // el-checkbox-group
          .el-checkbox-group {
            flex-direction: row;
            .el-checkbox {
              display: none;
              &.is-checked {
                display: inline-flex;
              }
              &__input {
                display: none;
              }
              &__label {
                color: var(--el-text-color-regular);
                margin-right: 10px;
              }
            }
          }
          // el-radio-group
          .el-radio-group {
            flex-direction: row;
            .el-radio {
              display: none;
              &.is-checked {
                display: inline-flex;
              }
              &__input {
                display: none;
              }
              &__label {
                color: var(--el-text-color-regular);
                margin-right: 10px;
              }
            }
          }
        }
      }
      & + .Everright-formEditor-InlineLayout {
        .el-form-item {
          //border-top: 0;
          //position: relative;
          //z-index: 0;
          margin-top: -1px;
        }
      }
      // el-collapse
      .el-collapse {
        --el-collapse-border-color: var(--el-border-color);
        border-top: 0;
        border-bottom: 0;
        &-item {
          &__wrap {
            border-bottom: 0;
          }
          &__header {
            border: 1px solid var(--el-border-color);
            border-top: 0;
          }
          &__content {
            padding-bottom: 0;
          }
          &:last-child {
            margin-bottom: 0;
          }
        }
      }
      // el-divider
      .el-divider {
        //display: none;
        &--horizontal {
          border-color: var(--el-text-color-regular);
        }
      }
      // el-tabs
      .el-tabs {
        display: none;
      }
      // 子表单 SubformLayout
      .Everright-formEditor-SubformLayout {
        display: none;
      }
    }
  }
</style>

<style lang="scss">
  html.dark .local_print-table .er-approval-opinion img,
  html.dark .local_print-table .Everright-formEditor-FormTypesSignature_pc img {
    filter: invert(0.92) brightness(1.1);
  }
</style>
