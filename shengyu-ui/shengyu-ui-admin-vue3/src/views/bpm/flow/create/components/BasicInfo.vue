<script setup name="BasicInfo">
  import useFlowStore from '@/store/modules/flow';
  import { ref, nextTick, onMounted } from 'vue';
  import UseSelect from '@/components/flowComponents/scWorkflow/select.vue';
  import group from '@/api/bpm/group';
  import { useRoute } from 'vue-router';
  import { flowIconPrefix, ImageArr } from '@/utils/index';
  import SelectProcessForm from './SelectProcessForm.vue';
  import CodeField from '@/components/flowComponents/scWorkflow/components/CodeField.vue';
  import { CODE_FIELD_HELP, generateCode, validateCodeFormat } from '@/components/flowComponents/scWorkflow/utils/codeField.js';
  import { processCheckKeyApi } from '@/api/bpm/process';
import { bt } from '@/utils/bpmI18n'
  const props = defineProps({
    from: {
      type: String,
      default: '',
    },
  });
  const route = useRoute();
  const flowInfo = useFlowStore();
  const iconPopoverRef = ref();
  const selectVisible = ref(false);
  const useSelectRef = ref(null);
  const nodeRoleList = ref([]);
  const currentNode = ref('nodeRoleList');
  const formRef = ref();
  const options = ref([]);
  const imgArr = ref(ImageArr);

  // 表单规则
  const rules = {
    processKey: [
      {
        required: true,
        // message: '请输入唯一标识',
        validator(rule, value, callback) {
          if (!value) return callback('请输入流程标识');
          const err = validateCodeFormat(value);
          if (err) return callback(`流程标识${err}`);
          callback();
        },
        trigger: 'blur',
      },
    ],
    processName: [
      {
        required: true,
        message: bt('bpm.k1233'),
        trigger: 'blur',
      },
    ],
    businessForm: [
      {
        required: true,
        validator: (rule, value, callback) => {
          if (!value || !value.formId) return callback('请选择流程表单');
          callback();
        },
        trigger: 'change',
      },
    ],
    categoryId: [
      {
        required: true,
        message: bt('bpm.k1257'),
        trigger: 'change',
      },
    ],
  };

  // 基础信息表单提交校验
  const validate = () => {
    return new Promise((resolve, reject) => {
      formRef.value.validate((valid, errObj) => {
        // console.error(valid, 'valid errObj', errObj)
        if (valid) {
          // cb?.(form.value)
          resolve();
          // return form.value
          return;
        }
        return reject(errObj);
      });
    });
  };

  // 弹窗显示隐藏
  const openApprovePerson = () => {
    selectVisible.value = !selectVisible.value;
  };

  // 点击选择管理员
  const selectHandle = (type, data, name) => {
    currentNode.value = name;
    openApprovePerson();
    nextTick(() => {
      useSelectRef.value.open(type, data);
    });
  };

  // 选中后进行回显
  const selectContentEv = (item) => {
    if (currentNode.value === 'nodeRoleList') {
      nodeRoleList.value = item;
      const flag = !item.length;
      flowInfo.useScope = flag ? 0 : 1;
      let processActorList = [];
      for (let i in item) {
        processActorList.push({
          actorId: item[i].id,
          actorName: item[i].name,
          actorType: 0,
        });
      }
      flowInfo.processActorList = processActorList;
    } else {
      let processPermissionList = [];
      for (let i in item) {
        processPermissionList.push({
          userId: item[i].id,
          userName: item[i].name,
          operateApproval: 1,
          operateOwner: 1,
          operateData: 1,
          id: item[i].id,
          name: item[i].name,
        });
      }
      flowInfo.processPermissionList = processPermissionList;
    }
  };

  const delRole = (index, itemName) => {
    if (itemName === 'nodeRoleList') {
      nodeRoleList.value.splice(index, 1);
    } else {
      flowInfo.processPermissionList.splice(index, 1);
    }
  };

  const getGroupList = async () => {
    const data = await group.flowGroupListAllApi({});
    options.value = data || [];
  };

  // icon图标点击保存
  const chooseIconEv = (item) => {
    flowInfo.processIcon = item;
    iconPopoverRef.value?.hide?.();
  };

  onMounted(() => {
    getGroupList();
    if (!(flowInfo.processId || route.query.id) && !flowInfo.processKey) {
      flowInfo.processKey = generateCode('flow');
    }
  });

  // 「恢复自动」时重新生成标识
  const onProcessKeyChange = (val) => {
    if (!val && !(flowInfo.processId || route.query.id)) {
      flowInfo.processKey = generateCode('flow');
      formRef.value?.clearValidate?.('processKey');
    }
  };

  // 唯一性由后端保存时强校验，这里提前给出提示（返回中文原因，空串表示可用）
  const checkProcessKeyUnique = async (key) => {
    try {
      const used = await processCheckKeyApi(key, flowInfo.processId || route.query.id);
      return used ? '该流程标识已被其它流程使用，请更换' : '';
    } catch {
      return '';
    }
  };

  defineExpose({
    formRef,
    validate,
  });
</script>

<template>
  <div class="base-info">
    <div class="base-info-panel" style="position: relative">
      <el-form class="base-info-form" ref="formRef" :model="flowInfo" :rules="rules" label-position="top">
        <el-form-item :label="$t('ui.icon')" prop="flowInfo.processIcon">
          <LeIcon class="icon-shower" :icon-class="`${flowIconPrefix}${flowInfo.processIcon}`" style="margin-right: 8px" />

          <el-popover ref="iconPopoverRef" placement="bottom-start" :width="420" trigger="click" class="base-popover">
            <div class="icon-selector__dialog__content">
              <div class="icon-selector-list">
                <div
                  v-for="item in imgArr"
                  :key="item"
                  class="icon-selector-item"
                  :class="{ 'is-active': flowInfo.processIcon === item }"
                  @click="chooseIconEv(item)"
                >
                  <LeIcon class="icon" :icon-class="`${flowIconPrefix}${item}`" />
                </div>
              </div>
            </div>
            <template #reference>
              <el-link :underline="false" type="primary">{{ $t('bpm.k0143') }}</el-link>
            </template>
          </el-popover>
        </el-form-item>
        <el-form-item :label="$t('ui.name')" prop="processName">
          <el-input v-model="flowInfo.processName" clearable maxlength="15"/>
        </el-form-item>
        <el-form-item v-if="from === 'business'" prop="businessForm">
          <SelectProcessForm v-model="flowInfo.businessForm" />
          <!-- <el-input class="hidden" :model-value="flowInfo.businessForm.formId" />
          <el-input class="hidden" :model-value="flowInfo.businessForm.formName" /> -->
        </el-form-item>
        <el-form-item :label="$t('bpm.k0302')" prop="remark">
          <el-input
            v-model="flowInfo.remark"
            type="textarea"
            clearable
            :placeholder="$t('bpm.k0833')"
          />
        </el-form-item>
        <el-form-item :label="$t('bpm.k0212')" prop="categoryId">
          <el-cascader
          v-model="flowInfo.categoryId"
          :options="options"
          :props="{ checkStrictly: true, emitPath: false, value: 'id', label: 'name', children: 'children' }"
          clearable/>
          <!-- <el-select v-model="flowInfo.categoryId">
            <el-option v-for="item in options" :key="item.id" :label="item.name" :value="item.id" />
          </el-select> -->
        </el-form-item>
        <el-form-item :label="$t('ui.admin')" prop="管理员">
          <div class="add-btn" @click="selectHandle(1, flowInfo.processPermissionList, 'nodeRoleManageList')">
            <el-icon :size="18"><Plus /></el-icon>
          </div>
          <div class="tags-list" style="margin-top: 15px; width: 100%">
            <el-tag
              v-for="(user, index) in flowInfo.processPermissionList"
              :key="user.userId"
              type="info"
              closable
              style="margin-right: 8px"
              @close="delRole(index, 'nodeRoleManageList')"
              >{{ user.userName }}
            </el-tag>
          </div>
        </el-form-item>
        <el-collapse class="advanced-collapse">
          <el-collapse-item name="advanced">
            <template #title>
              <span class="advanced-title">{{ $t('bpm.k1465') }}</span>
            </template>
            <el-form-item prop="processKey">
              <template #label>
                <span class="inline-flex items-center gap-1">
                  <span>{{ $t('bpm.k0899') }}</span>
                  <span class="text-xs font-normal text-slate-400">{{ $t('bpm.k1476') }}</span>
                </span>
              </template>
              <CodeField
                v-model="flowInfo.processKey"
                allow-custom
                auto-prefix="flow"
                :help="CODE_FIELD_HELP.processKey"
                :check-unique="checkProcessKeyUnique"
                @change="onProcessKeyChange"
              />
            </el-form-item>
          </el-collapse-item>
        </el-collapse>
      </el-form>
    </div>
    <use-select v-if="selectVisible" ref="useSelectRef" @closed="selectVisible = false" @update:selected="selectContentEv"/>
  </div>
</template>

<style scoped lang="scss">
  .flow-name {
    padding-right: 4px;
    color: var(--el-color-danger);
  }

  .base-info {
    box-sizing: border-box;
    padding: 20px 24px;
    height: 100%;
    overflow-y: auto;
    background-color: var(--ai-canvas, var(--el-bg-color-page));
    position: relative;
    &-panel {
      width: 100%;
      box-sizing: border-box;
      padding: 32px 36px;
      background-color: var(--ai-surface, var(--el-bg-color));
      border: 1px solid var(--ai-border, var(--el-border-color-lighter));
      border-radius: 14px;
      box-shadow: var(--ai-shadow-card);
      text-align: left;
    }
    &-form {
      width: 100%;
      max-width: 580px;
      margin-left: auto;
      margin-right: auto;
    }
  }

  .icon-selector__dialog__content {
    height: 384px;
    overflow-x: visible;
    overflow-y: scroll;
    scrollbar-width: none;
    -ms-overflow-style: none;
    .icon-selector-list {
      display: grid;
      //grid-template-columns: repeat(5, 64px);
      grid-template-columns: repeat(5, 1fr);
      //grid-template-rows: repeat(auto, 64px);
      grid-gap: 16px;
      /*justify-content: flex-start;
		align-items: flex-start;
		flex-wrap: wrap;*/
      .icon-selector-item {
        width: 64px;
        height: 64px;
        padding: 8px;
        border: 1px solid #d0d3d6;
        box-sizing: border-box;
        border-radius: 6px;
        cursor: pointer;
        &:hover {
          border-color: #3370ff;
        }
        .icon {
          border-radius: 4px;
          font-size: 46px;
        }
        /*img {
				width: 100%;
				height: 100%;
				border-radius: 4px;
				overflow: hidden;
			}*/
      }
    }
  }

  .icon-shower {
    width: 48px;
    font-size: 48px;
    //height: 48px;
    border-radius: 50%;
    overflow: hidden;
    /*img {
		width: 100%;
		height: 100%;
		object-fit: cover;
	}*/
  }

  .add-btn {
    width: 48px;
    height: 48px;
    font-family:
      PingFang SC,
      Microsoft YaHei;
    font-size: 14px;
    line-height: 20px;
    background-color: var(--el-fill-color);
    border-radius: 50%;
    cursor: pointer;
    display: flex;
    justify-content: center;
    align-items: center;
  }

  .advanced-collapse {
    margin-top: 12px;
    border: none;

    .advanced-title {
      font-size: 13px;
      color: var(--el-text-color-secondary);
    }
  }
</style>
