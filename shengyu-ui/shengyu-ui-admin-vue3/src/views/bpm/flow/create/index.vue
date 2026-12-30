<template>
  <div class="column-page-wrap create-approval">
    <div class="create-approval-header flex flex-align-center">
      <div class="create-approval-header-back" @click="router.push('/bpm/group')">
        <el-icon :size="20">
          <ArrowLeft />
        </el-icon>
      </div>
      <div class="create-approval-header-left-zh">
        <div class="create-approval-header-name">
          <LeIcon class="icon-shower" :icon-class="`${flowIconPrefix}${processIcon}`" style="margin-right: 8px" />
          <le-text :value="processName"/>
          <el-tag :type="processTypeMeta.tagType" size="small" effect="light" round style="margin-left: 8px; flex-shrink: 0">{{ processTypeMeta.label }}</el-tag>
        </div>
      </div>
      <el-scrollbar class="scrollbar">
        <div class="create-approval-header-tab-list">
          <div
            v-for="(item, idx) in componentsArr"
            :key="idx"
            class="create-approval-header-tab-item"
            :class="[item.value === activeTab ? 'active' : '']"
            @click="activeComponent(idx)"
          >
            <span class="create-approval-header-tab-counter">{{ idx + 1 }}</span>
            <span>{{ item.label }}</span>
          </div>
        </div>
      </el-scrollbar>
      <div class="create-approval-header-right">
        <el-button v-show="!isView" type="primary" :loading="submitting" @click="submitHandler">{{ $t('ui.publish') }}</el-button>
      </div>
    </div>
    <div v-loading="loading" class="create-approval-main" :class="{ 'is-canvas-tab': activeTab === '表单设计' || activeTab === '流程设计' }">
      <component :is="item.component" v-for="item in componentsArr" v-show="item.value === activeTab" ref="compRefs" :key="`${currentProcessType}-${item.value}`" :from="currentProcessType" />
    </div>
  </div>
</template>

<script setup>
  defineOptions({ name: 'BpmCreate' })
  import { computed, nextTick, ref, onActivated } from 'vue';
  import { storeToRefs } from 'pinia';
  import useFlowStore from '@/store/modules/flow';
  import BasicInfoTab from './components/BasicInfo.vue';
  import ExtendSetTab from './components/ExtendSet.vue';
  import FlowDesignTab from './components/FlowDesign.vue';
  import FormDesignTab from './components/FormDesign.vue';
  import { useRoute, useRouter } from 'vue-router';
  import process from '@/api/bpm/process';
  import { useTagsViewStore } from '@/store/modules/tagsView';
  import { ElMessage } from 'element-plus';
  import { flowIconPrefix } from '@/utils';
import { bt } from '@/utils/bpmI18n'
  const tagsView = useTagsViewStore();
  const router = useRouter();
  const route = useRoute();
  const flowStore = useFlowStore();
  const loading = ref(false);
  const submitting = ref(false);
  const { categoryId, processId, processIcon, processKey, processName, processType, formId, businessForm, remark, modelContent, processForm, processSetting, processPermissionList, oaFlowTodo, oaTodoMessage, oaRejectMessage, oaArchiveMessage, oaCcMessage, oaTransferMessage } =
    storeToRefs(flowStore);
  const compRefs = ref(); // 实例化子组件
  const cache_components = ref({});
  const normalizeProcessType = (raw) => {
    if (raw === 'business' || raw === 'child') return raw;
    return 'main';
  };
  const currentProcessType = computed(() => normalizeProcessType(processType.value || route.query.type));
  const processTypeMeta = computed(() => {
    const map = {
      main: { label: bt('bpm.k1081'), tagType: 'primary' },
      business: { label: bt('bpm.k0083'), tagType: 'success' },
      child: { label: bt('bpm.k0187'), tagType: 'warning' },
    };
    return map[currentProcessType.value] || map.main;
  });
  const componentsArr = computed(() => {
    const basic = { component: BasicInfoTab, label: bt('bpm.k0375'), value: '基础信息' };
    const form = { component: FormDesignTab, label: bt('bpm.k1134'), value: '表单设计' };
    const flow = { component: FlowDesignTab, label: bt('bpm.k0913'), value: '流程设计' };
    const extend = { component: ExtendSetTab, label: bt('bpm.k0652'), value: '扩展设置' };
    if (currentProcessType.value === 'business') return [basic, flow, extend];
    if (currentProcessType.value === 'child') return [basic, form, flow];
    return [basic, form, flow, extend];
  });
  const activeTab = ref('基础信息');
  const removeCurTab = () => {
    
    cache_components.value = {};
    const _view = tagsView.visitedViews.find((v) => v.path === route.path);
    if (_view) {
      Promise.resolve(tagsView.delView(_view)).then(() => {
        const latestView = tagsView.visitedViews.slice(-1)[0];
        if (latestView && latestView.fullPath) {
          router.push(latestView.fullPath);
        } else {
          router.push('/bpm/group');
        }
        flowStore.$reset();
      });
    } else {
      router.push('/bpm/group');
      flowStore.$reset();
    }
  };
  const submitHandler = async () => {
    if (submitting.value) return;
    submitting.value = true;
    try {
      let leavePageFlag = await validateTabs();
      if (!leavePageFlag) return;
      const params = {
        categoryId: categoryId.value,
        processIcon: processIcon.value,
        processType: currentProcessType.value,
        formId: currentProcessType.value === 'business' ? (formId.value || businessForm.value?.formId) : undefined,
        businessForm: currentProcessType.value === 'business' ? JSON.stringify(businessForm.value || {}) : undefined,
        processKey: processKey.value,
        processName: processName.value,
        remark: remark.value,
        processId: processId.value,
        processForm: processForm.value,
        modelContent: JSON.stringify({
          key: processKey.value,
          name: processName.value,
          nodeConfig: JSON.parse(modelContent.value || '{}'),
        }),
        processSetting: {
          ...processSetting.value,
          oaMessageFlow: {
            appId: processSetting.value.appId,
            oaAppId: processSetting.value.oaAppId,
            oaSysCode: processSetting.value.oaSysCode,
            oaPcRoute: processSetting.value.oaPcRoute,
            oaMobileRoute: processSetting.value.oaMobileRoute,
            oaFlowTodo: oaFlowTodo.value,
            oaTodoMessage: oaTodoMessage.value,
            oaRejectMessage: oaRejectMessage.value,
            oaArchiveMessage: oaArchiveMessage.value,
            oaCcMessage: oaCcMessage.value,
            oaTransferMessage: oaTransferMessage.value
          }
        },
        processPermissionList: processPermissionList.value,
      };
      await process.progressCreateApi(params);
      ElMessage.success(bt('bpm.k0726'));
      // 创建完成 删除 当前tab页
      removeCurTab();
    } finally {
      submitting.value = false;
    }
  };

  // 切换选项卡之前，做相应的保存操作
  const validateTabs = async () => {
    const _refs = compRefs.value;
    // await nextTick()
    for (let i = 0; i < _refs.length; i++) {
      let bool = true;
      /*// 若没开启过的 tab 需要尝试 进行更新数据
		if (!cache_components.value[i]) {
			cache_components.value[i]?.updateCompInfo()
		}*/
      const _validate =
        _refs[i]?.validate ||
        function () {
          return Promise.resolve();
        };
      await _validate().catch((e) => {
        const tabValue = componentsArr.value[i].value;
        activeTab.value = tabValue;
        if (tabValue === '表单设计') {
          ElMessage.error(bt('bpm.k1187'));
        } else if (tabValue === '流程设计') {
          const list = Array.isArray(e) ? e : [];
          const msg = list.length
            ? `流程设计校验未通过：${list.slice(0, 3).join('；')}${list.length > 3 ? ` 等共 ${list.length} 项` : ''}`
            : '流程设计校验未通过，请检查流程节点配置';
          ElMessage.error({ message: msg, duration: 6000, showClose: true });
        } else if (e?.message) {
          ElMessage.error(e.message);
        }
        bool = false;
      });
      if (!bool) return false;
    }
    return true;
  };

  const activeComponent = (index) => {
    const cur = componentsArr.value[index];
    if (activeTab.value !== cur.value) {
      if (activeTab.value === '表单设计') {
        const formTabIdx = componentsArr.value.findIndex((t) => t.value === '表单设计');
        if (formTabIdx !== -1) {
          compRefs.value[formTabIdx]?.exportJsonEv?.();
        }
      }
      // 当前缓存
      if (!cache_components.value[index]) {
        cache_components.value[index] = true;
        // 更新数据
        const updateCompInfo = compRefs.value[index]?.updateCompInfo;
        // console.error('刷新数据')
        // console.error(updateCompInfo, 'updateCompInfo')
        if (updateCompInfo) {
          updateCompInfo();
        }
      }
      activeTab.value = cur.value;
    }
  };

  const queryObj = computed(() => route.query);
  // 纯查看判断
  const isView = computed(() => {
    return queryObj.value?.view === '1';
  });

  const lastId = ref(Symbol('init'));
  const getCurrentProcessDetailEv = async () => {
    let _id = queryObj.value.id;
    if (lastId.value !== _id) {
      activeTab.value = '基础信息';
      lastId.value = _id;
      flowStore.$reset();
      flowStore.setProcessType(normalizeProcessType(queryObj.value.type));
      if (_id) {
        loading.value = true;
        cache_components.value = {};
        process
          .processDetailApi(_id)
          .then((res) => {
            processId.value = res.processId;
            categoryId.value = res.categoryId;
            processIcon.value = res.processIcon;
            processKey.value = res.processKey;
            processName.value = res.processName;
            remark.value = res.remark;
            flowStore.setProcessType(normalizeProcessType(res.processType || queryObj.value.type));
            if (res.formId) {
              formId.value = res.formId;
            }
            if (res.businessForm) {
              try {
                businessForm.value = typeof res.businessForm === 'string' ? JSON.parse(res.businessForm) : res.businessForm;
              } catch (e) {
                businessForm.value = {};
              }
            }
            let nodeConfig = JSON.parse(res.modelContent).nodeConfig;
            modelContent.value = JSON.stringify(nodeConfig);
            processForm.value = res.processForm;
            flowStore.setProcessSetting(res.processSetting);
            flowStore.setMessage(res.processSetting?.oaMessageFlow)
            processPermissionList.value = (res.processPermissionList || []).map((i) => ({
              ...i,
              id: i.userId,
              name: i.userName,
            }));
            // 默认执行一次保存
            const _refs = compRefs.value;
            for (let i = 0; i < _refs.length; i++) {
              const updateCompInfo = compRefs.value[i]?.updateCompInfo;
              if (updateCompInfo) {
                cache_components.value[i] = true;
                updateCompInfo();
              }
            }
          })
          .finally(() => {
            loading.value = false;
          });
      } else {
        cache_components.value = {};
        nextTick(() => {
          // 默认执行一次保存
          const _refs = compRefs.value;
          for (let i = 0; i < _refs.length; i++) {
            const updateCompInfo = compRefs.value[i]?.updateCompInfo;
            if (updateCompInfo) {
              cache_components.value[i] = true;
              updateCompInfo();
            }
          }
        });
      }
    }
  };
  getCurrentProcessDetailEv();
  onActivated(() => {
    getCurrentProcessDetailEv();
  });
</script>

<style scoped lang="scss">
  .create-approval {
    display: flex;
    flex-direction: column;
    // 精确贴合布局可用高度（顶栏 + 标签栏 + 页脚 + 上下内边距），确保滚轮与滚动条始终落在可视区域内
    height: calc(
      100vh - var(--top-tool-height, 50px) - var(--tags-view-height, 35px) - var(--app-footer-height, 48px) - 2 * var(--app-content-padding, 20px)
    );
    min-height: 500px;
    background-color: var(--el-bg-color-page);
    .scrollbar {
      margin: 0 12px;
      flex: 1;
      :deep(.el-scrollbar__wrap) {
        overflow-y: hidden;
      }
      :deep(.el-scrollbar__bar) {
        &.is-horizontal {
          height: 2px;
        }
        &.is-vertical {
          display: none !important;
        }
      }
    }
    &-header {
      justify-content: flex-start;
      height: 58px;
      flex-shrink: 0;
      position: relative;
      border-bottom: 1px solid var(--el-border-color-lighter);
      box-shadow: 0 1px 3px 0 rgba(15, 23, 42, 0.04);
      background-color: var(--el-bg-color);
      padding: 0 16px 0 8px;
      //padding-right: 20px;
      &-back {
        display: flex;
        justify-content: flex-start;
        align-items: center;
        //height: 100%;
        margin-left: 4px;
        margin-right: 4px;
        padding: 8px;
        cursor: pointer;
        &:hover {
          color: var(--el-color-primary);
        }
      }

      &-left-zh {
        //width: calc(50% - 316.5px);
        width: 20%;
        min-width: 90px;
      }

      &-name {
        font-weight: 500;
        font-size: 14px;
        //white-space: nowrap;
        //cursor: pointer;
        //width: -webkit-fit-content;
        //width: -moz-fit-content;
        //width: fit-content;
        //max-width: 100%;
        //height: 24px;
        //overflow: hidden;
        //text-overflow: ellipsis;
        display: flex;
        align-items: center;
        .icon-shower {
          width: 24px;
          font-size: 24px;
          //height: 48px;
          border-radius: 50%;
          overflow: hidden;
          flex-shrink: 0;
        }
      }

      &-time {
        width: 100%;
        height: 20px;
        line-height: 20px;
        font-size: 12px;
        color: #8f959e;
        overflow: hidden;
        white-space: nowrap;
        text-overflow: ellipsis;
      }

      &-tab-list {
        //margin: 0 6px;
        //flex-shrink: 0;
        display: flex;
        justify-content: center;
        width: max-content;
      }

      &-tab-item {
        flex-shrink: 0;
        font-size: 15px;
        line-height: 24px;
        color: #646a73;
        margin-right: 24px;
        padding: 16px 4px;
        border-bottom: 2px solid transparent;
        transition: color 0.2s, border-color 0.2s;
        cursor: pointer;

        &.active {
          border-bottom-color: var(--el-color-primary);
          color: var(--el-color-primary);
          font-weight: 500;

          .create-approval-header-tab-counter {
            border-color: var(--el-color-primary);
            background-color: var(--el-color-primary);
            color: var(--el-color-white);
            font-weight: 500;
          }
        }
      }

      &-tab-counter {
        display: inline-block;
        margin-right: 6px;
        width: 22px;
        height: 22px;
        border-radius: 50%;
        border: 1px solid #94a3b8;
        font-size: 13px;
        line-height: 20px;
        text-align: center;
      }

      &-right {
        flex: 1 1;
        flex-shrink: 0;
        display: flex;
        justify-content: flex-end;
        align-items: center;
        position: relative;
        height: 100%;
        width: -webkit-fit-content;
        width: -moz-fit-content;
        width: fit-content;
      }
    }
    &-main {
      flex: 1;
      min-height: 0;
      overflow-y: auto;
      overflow-x: hidden;
      &.is-canvas-tab {
        overflow: hidden;
        display: flex;
        flex-direction: column;
      }
    }
  }
  // 手机端兼容
  .app-mobile {
    .create-approval-header-tab {
      &-item {
        //background: #f00;
        font-size: 14px;
        margin-right: 6px;
      }
      &-counter {
        width: 18px;
        height: 18px;
        line-height: 16px;
        margin-right: 4px;
        font-size: 13px;
      }
    }
  }
</style>
