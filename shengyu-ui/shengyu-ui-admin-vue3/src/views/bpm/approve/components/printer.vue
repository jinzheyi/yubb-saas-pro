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
      // type: Object as PropType<{ instanceId: string; createTime: string }>,
      default: () => ({
        // instanceId: undefined,
        // createTime: undefined,
      }),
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
          const { formStructure, formData } = props.opts;
          const _formStructure = { ...formStructure };
          _formStructure.fields = formStructure.fields.map((item1) => {
            return {
              ...item1,
              options: {
                ...item1.options,
                disabled: true,
              },
            };
          });
          PreviewRef.value.setData(_formStructure, formData);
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
  const submitForm = () => {
    printJS({
      printable: 'printJS-form',
      type: 'html',
      scanStyles: true, // 是否使用html附带的样式
      targetStyles: ['*'], // 如果上面是true, 这里就得这么写，表示使用全部样式
      style: `
         @page { margin:0 10mm },     // 打印时去掉眉页眉尾
         .print-table { margin-top: 50px; },
         @media print { .page-break { page-break-before: always; } }   // 强制打印分页
        `,
      // css: './print.scss'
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
  <el-dialog v-model="visibleDialog" class="le-dialog self-position" title="打印预览" width="700" destroy-on-close :close-on-click-modal="false">
    <div id="printJS-form" class="w-full text-[16px]">
      <div class="mb-[36px] text-center text-[22px] font-medium">请假审批</div>

      <div class="leading-7">
        审批编号: <span class="pl-[6px]">{{ currentTaskRow.instanceId }}</span>
      </div>
      <div class="leading-7">
        提交时间: <span class="pl-[6px]"> {{ currentTaskRow.createTime }} </span>
      </div>

      <!-- <div class="text-center flex-col-center absolute top-[20px] right-[24px]">
        <span class="mb-[3px] text-[#909399] inline-block">扫码查看流程</span>

        <div>
          <VueQrcode
            :value="qrUrl"
            :options="{
              width: 90,
              margin: 0,
            }"
          ></VueQrcode>
        </div>
      </div> -->
      <div class="local_print-table my-[12px]">
        <erFormPreview v-show="opts.formStructure?.fields?.length" ref="PreviewRef" :is-show-complete-button="false" />
      </div>

      <div class="flex justify-between">
        <div class="leading-7">
          打印人: <span class="pl-[6px]"> {{ userInfo.username || '' }} </span>
        </div>
        <div class="leading-7">
          打印时间: <span class="pl-[6px]"> {{ dayjs().format('YYYY-MM-DD HH:mm:ss') }} </span>
        </div>
      </div>
    </div>
    <template #footer>
      <span class="dialog-footer">
        <el-button class="dialog-btn" @click="closeDialog">取 消</el-button>
        <el-button type="primary" class="dialog-btn" @click="submitForm">打 印</el-button>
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
