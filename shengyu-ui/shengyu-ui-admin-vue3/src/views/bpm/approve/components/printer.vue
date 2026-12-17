<script setup>
  // lang="ts"
  import { computed, watch, ref, nextTick } from 'vue';
  import printJS from 'print-js';
  // import VueQrcode from '@chenfengyuan/vue-qrcode';
  import { erFormPreview } from '@/components/flowComponents/packages/formEditor';
  import { useUserStore } from '@/store/modules/user';
  import dayjs from 'dayjs';
  const user = useUserStore();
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
  });

  const $myEmit = defineEmits(['update:modelValue']);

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
        if (time) clearInterval(time);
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
      scanStyles: true, // 是否使用html附带的样式
      targetStyles: ['*'], // 如果上面是true, 这里就得这么写，表示使用全部样式
      style: `
         @page { size: A4; margin: 12mm; }
         .print-table { margin-top: 24px; width: 100%; border-collapse: collapse; }
         .print-audit-table { width: 100%; border-collapse: collapse; margin-top: 16px; font-size: 13px; }
         .print-audit-table th, .print-audit-table td { border: 1px solid #cbd5e1; padding: 8px 10px; text-align: left; }
         .print-audit-table th { background: #f8fafc; }
         @media print { .page-break { page-break-before: always; } }
        `,
    });
  };

  const userInfo = computed(() => {
    const _info = user.cur_userInfo || {};
    return { ..._info, userNameF: _info.userName?.substring(0, 1) };
  });

  const closeDialog = () => {
    $myEmit('update:modelValue', false);
  };
  const qrUrl = computed(() => {
    return `${location.origin}/#/approve/detail?id=${props.currentTaskRow?.instanceId}`;
  });
</script>

<template>
  <el-dialog v-model="visibleDialog" class="le-dialog self-position" title="打印 / 导出 PDF 预览" width="780" destroy-on-close :close-on-click-modal="false">
    <div id="printJS-form" class="w-full text-[15px] text-slate-800">
      <div class="mb-[20px] text-center text-[22px] font-semibold">{{ currentTaskRow?.processName || '业务审批单' }}</div>

      <div class="flex flex-wrap justify-between gap-2 border-b border-slate-200 pb-3 text-[13px] text-slate-600">
        <div>审批编号：<span class="font-medium text-slate-800">{{ currentTaskRow?.instanceId }}</span></div>
        <div>发起人：<span class="font-medium text-slate-800">{{ currentTaskRow?.createBy || '-' }}</span></div>
        <div>提交时间：<span class="font-medium text-slate-800">{{ formatPrintTime(currentTaskRow?.createTime) }}</span></div>
      </div>

      <div class="local_print-table my-[14px]">
        <erFormPreview v-show="opts.formStructure?.fields?.length" ref="PreviewRef" :is-show-complete-button="false" />
      </div>

      <!-- 审批流转与签批记录 -->
      <div v-if="steps && steps.length" class="mt-4">
        <div class="mb-2 text-[14px] font-semibold text-slate-700">审批签批记录</div>
        <table class="print-audit-table w-full border-collapse text-[13px]">
          <thead>
            <tr class="bg-slate-50">
              <th class="border border-slate-300 px-2.5 py-1.5 text-left">审批节点</th>
              <th class="border border-slate-300 px-2.5 py-1.5 text-left">处理人</th>
              <th class="border border-slate-300 px-2.5 py-1.5 text-left">审批意见</th>
              <th class="border border-slate-300 px-2.5 py-1.5 text-left">处理时间</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="(s, idx) in steps" :key="idx">
              <td class="border border-slate-300 px-2.5 py-1.5">{{ s.taskName || '-' }}</td>
              <td class="border border-slate-300 px-2.5 py-1.5">{{ s.createBy || '-' }}</td>
              <td class="border border-slate-300 px-2.5 py-1.5">{{ s.taskName === '发起人' ? '提交申请' : (s.content?.opinion || '-') }}</td>
              <td class="border border-slate-300 px-2.5 py-1.5">{{ formatPrintTime(s.createTime) }}</td>
            </tr>
          </tbody>
        </table>
      </div>

      <div class="mt-5 flex flex-wrap items-center justify-between border-t border-slate-200 pt-3 text-[12px] text-slate-500">
        <div>打印人：{{ userInfo.username || currentTaskRow?.createBy || '' }}</div>
        <div>打印时间：{{ dayjs().format('YYYY-MM-DD HH:mm:ss') }}</div>
        <div>防伪验真码：<span class="font-mono font-semibold text-slate-700">{{ verifyCode }}</span></div>
      </div>
    </div>
    <template #footer>
      <span class="dialog-footer">
        <el-button class="dialog-btn" @click="closeDialog">取 消</el-button>
        <el-button type="primary" class="dialog-btn" @click="submitForm">打印 / 另存为 PDF</el-button>
      </span>
    </template>
  </el-dialog>
</template>

<style scoped lang="scss">
  .print-table {
    width: 100%;
    border-collapse: collapse;
    border-radius: 10px; /* 设置表格的圆角半径为10px */
  }
  th,
  td {
    border: 1px solid black;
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
    // 相关打印样式...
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
        border: 1px solid #000;
        margin-bottom: 0;
        .el-form-item__label {
          padding: 0 6px;
        }
        .el-form-item__content {
          min-height: 32px;
          border-left: 1px solid #000;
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
        --el-collapse-border-color: #000;
        border-top: 0;
        border-bottom: 0;
        &-item {
          &__wrap {
            border-bottom: 0;
          }
          &__header {
            border: 1px solid #000;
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
