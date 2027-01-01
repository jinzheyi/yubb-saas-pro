<!--
 * @Description: 
 * @Author: 
 * @Date: 2026-01-14 09:52:17
-->
<template>
  <div class="flow-detail-content">
    <div class="flow-detail-container">
      <!-- 2、内容体 -->
      <div class="flow-detail-box">
        <!--头部-->
        <div class="header-box">
          <div class="summary-info">
            <div class="title">{{ flowInfo?.processName }}</div>
            <FlowStatusTag :status="flowInfo?.instanceState" />
            <el-button v-hasPermi="['bpm:monitor:update']" link type="primary" size="small" class="ml-2" @click="openBasicInfoEdit">{{ $t('bpm.k0144') }}</el-button>
          </div>
          <div class="initiator-info">
            <FlowNodeAvatar :name="flowInfo?.createBy" />
            <div class="begin-time">{{ flowInfo?.createTime ? formatTimestamp(flowInfo.createTime) : '' }} 提交</div>
          </div>
        </div>
        <el-tabs v-model="tabName">
          <el-tab-pane
            v-for="v of tabList"
            :key="v.value"
            :label="v.label"
            :name="v.value"
          />
        </el-tabs>

        <!-- 审批信息 -->
        <div v-show="tabName === 'ApprovalInfo'" class="scroll-wrap">
          <!-- 系统表单-->
          <component
            v-if="dyVueComponent"
            :is="dyVueComponent"
            ref="dyVueComponentRef"
            @form-valid="openComment('consentOrRefuseVisible', 'agree')"
          />
          <!-- 自主设计表单 -->
          <div v-else v-loading="validateForm.loading" class="form-wrap self-Everright-formEditor">
            <erFormPreview
              v-show="validateForm.rule.length"
              ref="EReditorRef"
              :is-show-complete-button="false"
            />
            <el-empty v-if="!validateForm.loading && !validateForm.rule.length" :description="$t('bpm.k0804')" />
          </div>
          <div class="mt-4 flex justify-end">
            <el-button v-hasPermi="['bpm:monitor:update']" type="primary" @click="onSaveFormInfo" :loading="saveLoading">{{ $t('bpm.k0139') }}</el-button>
          </div>
        </div>
        <!-- 流程图 -->
        <div v-show="tabName === 'FlowChart'" class="scroll-wrap">
          <div class="create-approval-header-tab-list">
            <div
              v-for="(item, idx) in componentsArr"
              :key="idx"
              class="create-approval-header-tab-item"
              :class="[item.value === activeTab ? 'active' : '']"
              @click="activeComponent(idx)"
            >
              <span>{{ item.label }}</span>
            </div>
            <el-button v-hasPermi="['bpm:monitor:update']" type="primary" @click="onSaveFormModel" :loading="saveModelLoading" class="save-btn">{{ $t('bpm.k0141') }}</el-button>
          </div>
          <div class="create-approval-main" style="padding-top: 70px">
            <component :is="item.component" v-for="(item, idx) in componentsArr" v-show="item.value === activeTab" ref="compRefs" :key="idx" from="business" />
          </div>
        </div>
        <!--审批记录-->
        <div v-show="tabName === 'approvalRecord'">
          <VerticalStep
            v-if="activeData.length > 0"
            :busInstId="flowInfo.instanceId"
            :steps="activeData"
            :title="flowInfo?.processName + $t('bpm.k0443')"
            :showGoProcessDetails="false"
          />
          <el-empty v-else :description="$t('bpm.k0792')" style="margin: 50px 0" />
        </div>
      </div>
    </div>

    <el-dialog v-model="basicInfoVisible" :title="$t('bpm.k0145')" width="520px" append-to-body destroy-on-close>
      <el-alert
        type="warning"
        :closable="false"
        show-icon
        :title="$t('bpm.k0101')"
        :description="$t('bpm.k0513')"
        class="mb-3"
      />
      <el-form label-width="90px">
        <el-form-item :label="$t('ui.processName')">
          <el-input v-model="basicInfoForm.processName" maxlength="128" show-word-limit :placeholder="$t('bpm.k1244')" />
        </el-form-item>
        <el-form-item :label="$t('bpm.k0631')">
          <el-cascader
            v-model="basicInfoForm.categoryId"
            :options="categoryOptions"
            :props="{ checkStrictly: true, emitPath: false, value: 'id', label: 'name', children: 'children' }"
            clearable
            style="width: 100%"
            :placeholder="$t('bpm.k1279')"
          />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="basicInfoVisible = false">{{ $t('ui.cancel') }}</el-button>
        <el-button type="primary" :loading="basicInfoSaving" @click="submitBasicInfoEdit">{{ $t('ui.save') }}</el-button>
      </template>
    </el-dialog>
  </div>
</template>
<script setup lang="ts">
import { computed, ref, defineAsyncComponent, provide, nextTick } from "vue";
import {
  processTaskApprovalInfo,

} from "@/api/bpm/processTask";
import { formatTimestamp } from "@/utils/datetime";
import { updateProcessForm, updateProcessModel, updateProcessInfo } from './api'
import flowGroup from '@/api/bpm/group';
import VerticalStep from "@/views/bpm/components/verticalStep.vue";
import FlowStatusTag from "@/components/flowComponents/Flow/FlowStatusTag.vue";
import FlowNodeAvatar from "@/components/flowComponents/Flow/FlowNodeAvatar.vue";
import FlowDesignTab from './FlowDesign.vue';
import ExtendSetTab from './ExtendSet.vue';
import useFlowStore from '@/store/modules/flowMonitor';
import { useRoute } from 'vue-router';
import { ElMessage as message, ElMessageBox } from "element-plus";
import { erFormPreview } from '@/components/flowComponents/packages/formEditor';
import { bt } from '@/utils/bpmI18n'

const flowStore = useFlowStore();
const modules = import.meta.glob("@/views/**/*.vue");
const flowInfo = ref<any>({}); //流程详情
const activeData = ref<any>([]); //审批记录
const modelContentConfig = ref<any>({});
const localProcessForm = ref<any>({});
const EReditorRef = ref<any>();
const curFormStructure = ref<any>(null);

const dyVueComponent = ref<any>(undefined);
const dyVueComponentRef = ref();
const dyVueForm = ref({});
provide('dyVueForm', dyVueForm);

const saveLoading = ref(false)
const saveModelLoading = ref(false)

// 系统表单

const modelContentData = ref();
const validateForm = ref({
  rule: [],
  loading: false,
});

const tabName = ref("ApprovalInfo");
const tabList = computed(() => {
  const list = [
    {
      label: bt('bpm.k0458'),
      value: "ApprovalInfo",
    },
    {
      label: bt('bpm.k0901'),
      value: "FlowChart",
    },
    {
      label: bt('bpm.k0479'),
      value: "approvalRecord",
    },
  ];
  return list;
});

const activeTab = ref('流程设计');
const compRefs = ref(); // 实例化子组件
const cache_components = ref({});
const componentsArr = [
  {
    component: FlowDesignTab,
    label: bt('bpm.k0913'),
    value: '流程设计',
  },
  {
    component: ExtendSetTab,
    label: bt('bpm.k0652'),
    value: '扩展设置',
  },
];


const activeComponent = async (index) => {
  const cur = componentsArr[index];
  if (!cur || activeTab.value === cur.value) return;
  const prevTab = activeTab.value;
  await saveCurrentPageData(prevTab);
  if (prevTab === '表单设计') {
    compRefs.value[1]?.exportJsonEv?.();
  }
  activeTab.value = cur.value;
  const cachedData = flowStore.getPageData(cur.value);
  if (cachedData) {
    // 如果有缓存数据，直接使用缓存数据设置组件
    const comp = compRefs.value[index];
    if (comp && comp.setData) {
      comp.setData(cachedData);
    }
  } else {
    // 如果没有缓存数据，才使用详情数据初始化
    if (!cache_components.value[index]) {
      const updateCompInfo = compRefs.value[index]?.updateCompInfo;
      if (updateCompInfo) {
        updateCompInfo(flowInfo.value);
      }
    }
  }
};

// 保存当前页面的数据到store
const saveCurrentPageData = async (pageName) => {
  const index = componentsArr.findIndex(item => item.value === pageName);
  if (index !== -1 && compRefs.value && compRefs.value[index]) {
    const comp = compRefs.value[index];
    let data = null;
    
    // 根据不同页面获取数据
    if (pageName === '流程设计') {
      data = await comp.saveDesign();
    } else if (pageName === '扩展设置') {
      data = await comp.getData();
    }
    
    // 保存到store
    if (data !== null) {
      flowStore.updatePageData(pageName, data);
    }
  }
};

const setData = (item) => {
  flowInfo.value = item;
  // getCurrentProcessDetailEv(item.processId)
  processTaskApprovalInfo({
    taskId: item.taskId,
    instanceId: item.instanceId,
    monitor: true
    // instanceState: item.instanceState,
  })
    .then(async (data) => {
      flowInfo.value = data;
      dyVueComponent.value = undefined;
      curFormStructure.value = null;
      validateForm.value.rule = [];

      flowStore.clearAllCache();
      
      const _refs = compRefs.value || [];
      for (let i = 0; i < _refs.length; i++) {
        const updateCompInfo = compRefs.value[i]?.updateCompInfo;
        if (updateCompInfo) {
          updateCompInfo(data);
        }
      }
      //用于模块详情跳转过来流程详情，手动添加到store

      const activeList = data.processApprovals || [];
      activeList.forEach((v) => {
        v.local_timestamp = v.id && formatTimestamp(v.createTime);
        const _content = v.content;
        v.local_nodeUserList = _content?.nodeUserList || [];
        v.local_nodeRoleList = _content?.nodeRoleList || [];
        v.local_content = _content?.opinion;
      });
      activeData.value = activeList;

      try {
        modelContentData.value = JSON.parse(data.modelContent || "{}");
        const modelContent = JSON.parse(data.modelContent || "{}");
        const modelContent_config = modelContent.nodeConfig; // ?? modelContent.childNode
        if (modelContent_config) {
          // package_modelContentConfig(modelContent_config, data.renderNodes || {});
        }
        modelContentConfig.value = modelContent_config || {};

        /* 这里主要是表单设计的逻辑 start */
        let formContent = null;
        // const { processType } = currentTaskRow.value;
        if (data.processType === "business") {
          if (data?.formTemplate?.type === 1) {
            // 这里包裹获取到流程表单数据
            const formContentObj = JSON.parse(data.formContent);

            dyVueForm.value = {
              ...formContentObj,
              flowFormConfig: data.formConfig ?? [
                { label: bt('bpm.k1468'), id: "1", opera: "0" },
              ],
              allData: data,
            };
            // dyVueComponent.value = markRaw(defineAsyncComponent(() => import('@/views/bpm/test/test1.vue')))
            if (data.formTemplate.pcUrl && modules[data.formTemplate.pcUrl]) {
              dyVueComponent.value = defineAsyncComponent(
                async () => await /* @vite-ignore */ modules[data.formTemplate.pcUrl]()
              );
            }
            return;
          } else {
            formContent = data.formContent;
          }
        } else {
          formContent = data.formContent;
        }
        if (formContent) {
          const processForm = typeof formContent === 'string' ? JSON.parse(formContent) : formContent;
          const { formStructure, formData } = processForm || {};
          localProcessForm.value = processForm || {};
          if (formStructure) {
            curFormStructure.value = formStructure;
            validateForm.value.rule = formStructure.fields || [];
            await nextTick();
            EReditorRef.value?.setData(formStructure, formData || {});
          }
        }
        /* 这里主要是表单设计的逻辑 end */
      } catch (e) {
        console.error("解析 descItems 数据出现问题", e);
        // descItemsData.value.list = []
        validateForm.value.rule = [];
      }
    })
    .finally(() => {
      validateForm.value.loading = false;
    });
};

//保存表单信息
const onSaveFormInfo = async () => {
  try {
    let formContent: any;
    if (dyVueComponentRef.value?.validateForm) {
      const formDataC = await dyVueComponentRef.value.validateForm();
      formContent = { formData: formDataC };
    } else if (EReditorRef.value) {
      const formRef = EReditorRef.value.getSelfFormRef?.();
      if (formRef?.validate) {
        await formRef.validate();
      }
      const formDataC = EReditorRef.value.getData();
      formContent = {
        ...(localProcessForm.value || {}),
        formStructure: curFormStructure.value || localProcessForm.value?.formStructure,
        formData: formDataC,
      };
    } else {
      message.warning(bt('bpm.k0603'));
      return;
    }
    const { value: reason } = await ElMessageBox.prompt(bt('bpm.k1240'), bt('bpm.k1348'), {
      confirmButtonText: bt('bpm.k1007'),
      cancelButtonText: bt('bpm.k0293'),
      inputPlaceholder: '例如：申请人填错报销金额，运维核实后代为修正',
      inputValidator: (val) => (val && val.trim().length > 0 ? true : '请填写干预原因'),
    });
    saveLoading.value = true;
    const params = {
      instanceId: flowInfo.value.instanceId,
      processForm: JSON.stringify(formContent),
      reason: reason.trim(),
    };
    const res = await updateProcessForm(params);
    if (res) {
      message.success(bt('bpm.k0727'));
    } else {
      message.error(bt('bpm.k0725'));
    }
  } catch (error) {
    if (error !== 'cancel') {
    }
  } finally {
    saveLoading.value = false;
  }
}

//保存表单模型
const onSaveFormModel = async () => {
  saveModelLoading.value = true

  try {
    // 先校验流程模型合法性，防止非法模型热写入运行中实例
    if (compRefs.value[0]?.validate) {
      await compRefs.value[0].validate();
    }
    // 先保存当前页面的数据到store
    await saveCurrentPageData(activeTab.value);
    // 从store获取所有页面的数据
    const allPageData = flowStore.getAllPageData();

    let modelContent = allPageData['流程设计'];
    if (!modelContent && compRefs.value[0]) {
      modelContent = await compRefs.value[0].saveDesign();
    }

    // 获取扩展设置数据（优先用缓存，没有就用当前组件的数据）
    let processSetting = allPageData['扩展设置'];
    if (!processSetting && compRefs.value[1]) {
      processSetting = await compRefs.value[1].getData();
    }

    const content = JSON.parse(flowInfo.value.modelContent)
    const params = {
      instanceId: flowInfo.value.instanceId,
      modelContent: JSON.stringify({
        key: content.key,
        name: content.name,
        nodeConfig: JSON.parse(modelContent || '{}'),
      }),
      processSetting
    }

    const res = await updateProcessModel(params)
    if (res) {
      message.success(bt('bpm.k0726'))
    } else {
      message.error(bt('bpm.k0725'))
    }
  } catch (error: any) {
    if (!Array.isArray(error)) {
      message.error(error?.message || bt('bpm.k0725'))
    }
  } finally {
    saveModelLoading.value = false
  }
}

const openComment = async (visibleType, item) => {};

// 修改流程基础信息（名称/分类，仅影响新发起实例）
const basicInfoVisible = ref(false);
const basicInfoSaving = ref(false);
const basicInfoForm = ref<{ processName: string; categoryId: any }>({ processName: '', categoryId: undefined });
const categoryOptions = ref<any[]>([]);

const openBasicInfoEdit = async () => {
  basicInfoForm.value = {
    processName: flowInfo.value?.processName || '',
    categoryId: flowInfo.value?.categoryId ?? undefined,
  };
  basicInfoVisible.value = true;
  if (!categoryOptions.value.length) {
    try {
      const res: any = await flowGroup.flowGroupListAllApi({});
      categoryOptions.value = Array.isArray(res) ? res : res?.data || res?.list || [];
    } catch {
      categoryOptions.value = [];
    }
  }
};

const submitBasicInfoEdit = async () => {
  if (!basicInfoForm.value.processName || !basicInfoForm.value.processName.trim()) {
    message.warning(bt('bpm.k1244'));
    return;
  }
  basicInfoSaving.value = true;
  try {
    const ok = await updateProcessInfo({
      instanceId: flowInfo.value.instanceId,
      processName: basicInfoForm.value.processName.trim(),
      categoryId: basicInfoForm.value.categoryId ?? null,
    });
    if (ok) {
      message.success(bt('bpm.k0377'));
      basicInfoVisible.value = false;
      flowInfo.value = { ...flowInfo.value, processName: basicInfoForm.value.processName.trim() };
    } else {
      message.error(bt('bpm.k0135'));
    }
  } catch (e) {
    // 接口错误已由拦截器提示
  } finally {
    basicInfoSaving.value = false;
  }
};

defineExpose({
  setData,
});
</script>
<style lang="less" scoped>
.flow-detail-content {
  height: 100%;
  overflow: hidden;
  background: var(--el-bg-color);
  border-radius: 6px;
  flex: 1;
  // max-height: calc(100vh - 126px);
  .flow-detail-container {
    display: flex;
    flex-direction: column;
    position: relative;
    //z-index: 0;
    height: 100%;
    overflow: hidden;

    // max-height: calc(-126px + 100vh);
  }


  .flow-detail-box {
    flex: 1;
    min-height: 0;
    padding: 0 20px;
    display: flex;
    flex-direction: column;
    height: 100%;
    .header-box {
      display: flex;
      justify-content: center;
      .summary-info {
        display: flex;
        align-items: center;
        padding-top: 10px;
        font-size: 24px;
        .title {
          font-family: PingFangSC-Semibold, PingFang SC;
          color: var(--el-text-color-primary);
        }
      }
      .initiator-info {
        display: flex;
        align-items: center;
        margin-top: 16px;
        .begin-time {
          margin-left: 16px;
          font-weight: 350;
          color: var(--el-text-color-placeholder);
          font-size: 13px;
          -webkit-user-select: none;
          user-select: none;
        }
      }
    }

    .scroll-wrap {
      position: relative;
      overflow: hidden;
      overflow-y: auto;
      flex: 1;
      padding-bottom: 10px;
      .tags-desc {
        position: absolute;
        left: 6px;
        top: 10px;
        z-index: 1;
      }

      :deep(.zoom-scale) {
        position: absolute;
        top: 16px;
        right: 16px;
      }
    }
  }
}
.create-approval-header-tab-list {
    margin-left: 10px;
    flex-shrink: 0;
    display: flex;
    justify-content: center;
}
.create-approval-header-tab-item {
  font-family: PingFang SC, Microsoft YaHei;
    font-size: 18px;
    line-height: 28px;
    color: #646a73;
    margin-right: 42px;
    border-bottom: 2px solid transparent;
    cursor: pointer;
}
.create-approval-header-tab-item.active {
    border-bottom-color: var(--el-color-primary);
    color: var(--el-color-primary);
    font-weight: 500;
}
.save-btn {
  position: absolute;
  right: 0;
  top: 70px;
}
</style>
