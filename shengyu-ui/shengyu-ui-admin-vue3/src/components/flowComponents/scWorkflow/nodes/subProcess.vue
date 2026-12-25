<!--子流程-->
<template>
  <div class="node-wrap">
    <!-- 节点显示 start -->
    <div class="node-wrap-box" :class="[disabled ? 'node-wrap-box--disabled' : '', `node-wrap-box--${nodeConfig.local_status}`]">
      <div class="title" style="background: #9260fa">
        <el-icon class="icon"><Money /></el-icon>
        <span v-show="!isEditTitle" class="title_label" @click="editTitle('box_nodeTitle')"
          >{{ nodeConfig.nodeName }}<el-icon v-if="!disabled" class="edit-icon"><edit /></el-icon
        ></span>
        <el-input
          v-show="isEditTitle"
          ref="box_nodeTitle"
          v-model="nodeConfig.nodeName"
          clearable
          size="small"
          @blur="saveTitle"
          @keyup.enter="saveTitle"
        />
        <el-icon v-if="!disabled" class="close" @click.stop="delNode()"><close /></el-icon>
      </div>
      <div class="content" @click="show">
        <span v-if="toText(nodeConfig)">{{ toText(nodeConfig) }}</span>
        <span v-else class="placeholder">{{ $t('bpm.k1265') }}</span>
      </div>
    </div>
    <!-- 节点显示 end -->

    <!-- 添加节点 start -->
    <add-node v-model="nodeConfig.childNode" :disabled="disabled"/>
    <!-- 添加节点 end -->

    <!-- 打开侧边弹窗 start -->
    <el-drawer v-model="drawer" :title="$t('bpm.k0422')" destroy-on-close append-to-body :size="isFullscreen ? '100%' : 760" class="aDrawer">
      <template #header>
        <div class="node-wrap-drawer__title flex items-center">
          <label v-show="!isEditTitle" @click="editTitle('nodeTitle')"
            >{{ form.nodeName }}<el-icon class="node-wrap-drawer__title-edit"><edit /></el-icon
          ></label>
          <el-input v-show="isEditTitle" ref="nodeTitle" v-model="form.nodeName" clearable class="w-40" @blur="saveTitle" @keyup.enter="saveTitle"/>
          <div class="ml-auto">
            <WindowZoomToggle v-model="isFullscreen" />
          </div>
        </div>
      </template>
      <el-container>
        <el-main>
          <!-- 设置子流程 -->
          <div>
            <div class="flex items-center">
              <el-text class="mx-1 font-medium">{{ $t('bpm.k1377') }}</el-text>
              <FieldHelpTip :content="$t('bpm.k1409')" />
            </div>
            <div>
              <el-select
                v-model="form.subProcessValue"
                :placeholder="$t('bpm.k1377')"
                filterable
                remote
                :remote-method="fetchData"
                :loading="loading"
                style="width: 280px; margin: 10px 16px 10px 0px"
                @change="chooseProcess"
              >
                <el-option v-for="item in options" :key="String(item.id)" :label="item.processName" :value="String(item.id)" />
              </el-select>

              <el-link :underline="false" @click="openViewEv"
                ><el-icon class="el-icon--right"><View /></el-icon> {{ $t('bpm.k1451') }}</el-link
              >
            </div>
            <div class="flex items-center">
              <el-checkbox v-model="form.callAsync" :label="$t('bpm.k0562')" />
              <FieldHelpTip :content="$t('bpm.k0554')" />
            </div>

            <el-divider content-position="left">{{ $t('bpm.k0089') }}</el-divider>
            <div class="mb-3">
              <div class="mb-1.5 flex items-center text-[13px] font-medium text-slate-700">
                <span>{{ $t('bpm.k0176') }}</span>
                <FieldHelpTip :content="$t('bpm.k0419')" />
              </div>
              <div v-for="(m, idx) in subProcessConfig.inputMappings" :key="`in-${idx}`" class="mb-2 flex items-center gap-2">
                <FlowFieldSelect
                  v-model="m.sourceFieldKey"
                  :form-structure="parentFormStructure"
                  :placeholder="$t('bpm.k0958')"
                  class="flex-1"
                />
                <span class="text-xs text-gray-400 shrink-0">→</span>
                <FlowFieldSelect
                  v-model="m.targetFieldKey"
                  :form-structure="childFormStructure"
                  :include-system-vars="false"
                  :placeholder="$t('bpm.k0420')"
                  class="flex-1"
                />
                <el-button link type="danger" icon="Delete" @click="subProcessConfig.inputMappings.splice(idx, 1)" />
              </div>
              <el-button link type="primary" icon="Plus" @click="subProcessConfig.inputMappings.push({ sourceFieldKey: '', targetFieldKey: '' })">{{ $t('bpm.k0924') }}</el-button>
            </div>

            <div v-if="!form.callAsync" class="mb-3">
              <div class="mb-1.5 flex items-center text-[13px] font-medium text-slate-700">
                <span>{{ $t('bpm.k0358') }}</span>
                <FieldHelpTip :content="$t('bpm.k0099')" />
              </div>
              <div v-for="(m, idx) in subProcessConfig.outputMappings" :key="`out-${idx}`" class="mb-2 flex items-center gap-2">
                <FlowFieldSelect
                  v-model="m.sourceFieldKey"
                  :form-structure="childFormStructure"
                  :include-system-vars="false"
                  :placeholder="$t('bpm.k0420')"
                  class="flex-1"
                />
                <span class="text-xs text-gray-400 shrink-0">→</span>
                <FlowFieldSelect
                  v-model="m.targetFieldKey"
                  :form-structure="parentFormStructure"
                  :placeholder="$t('bpm.k0957')"
                  class="flex-1"
                />
                <el-button link type="danger" icon="Delete" @click="subProcessConfig.outputMappings.splice(idx, 1)" />
              </div>
              <el-button link type="primary" icon="Plus" @click="subProcessConfig.outputMappings.push({ sourceFieldKey: '', targetFieldKey: '' })">{{ $t('bpm.k0931') }}</el-button>
            </div>

            <el-divider content-position="left">{{ $t('bpm.k0396') }}</el-divider>
            <div class="mb-3 rounded border border-slate-100 bg-slate-50/70 p-3">
              <div class="mb-2 flex items-center text-[13px] font-medium text-slate-700">
                <span>{{ $t('bpm.k1149') }}</span>
                <FieldHelpTip :content="$t('bpm.k0259')" />
              </div>
              <el-radio-group v-model="subProcessConfig.multiMode" size="small" class="mb-2" @change="handleMultiModeChange">
                <el-radio-button value="single">{{ $t('bpm.k0258') }}</el-radio-button>
                <el-radio-button value="multi_subform">{{ $t('bpm.k0678') }}</el-radio-button>
                <el-radio-button value="multi_users">{{ $t('bpm.k0675') }}</el-radio-button>
              </el-radio-group>
              <template v-if="subProcessConfig.multiMode !== 'single'">
                <div class="mt-2">
                  <div class="mb-1 flex items-center text-xs text-slate-600">
                    <span>{{ subProcessConfig.multiMode === 'multi_subform' ? '选择明细表（子表单）' : '选择表单中的员工/人员多选字段' }}</span>
                    <FieldHelpTip
                      :content="subProcessConfig.multiMode === 'multi_subform'
                        ? $t('bpm.k0109')
                        : $t('bpm.k0108')"
                    />
                  </div>
                  <FlowFieldSelect
                    v-model="subProcessConfig.multiSourceField"
                    :groups="multiSourceGroups"
                    :placeholder="subProcessConfig.multiMode === 'multi_subform' ? '请选择主表单中的明细表组件' : '请选择主表单中的员工选择组件'"
                  />
                  <div v-if="multiSourceEmptyTip" class="mt-1.5 rounded bg-amber-50 px-2.5 py-1.5 text-xs text-amber-700">
                    {{ multiSourceEmptyTip }}
                  </div>
                </div>
                <div class="mt-2 text-xs text-slate-500">
                  {{ $t('bpm.k1039') }} <code class="rounded bg-slate-200 px-1">_multiItem</code>{{ $t('bpm.k1479') }}
                </div>
              </template>
            </div>
            <div class="flex items-center">
              <el-checkbox v-model="subProcessConfig.onParentRevoke" :label="$t('bpm.k0959')" />
              <FieldHelpTip :content="$t('bpm.k0552')" />
            </div>
          </div>
        </el-main>
        <el-footer>
          <el-button type="primary" @click="save">{{ $t('bpm.k0131') }}</el-button>
          <el-button @click="drawer = false">{{ $t('bpm.k0293') }}</el-button>
        </el-footer>
      </el-container>
    </el-drawer>
    <!-- 打开侧边弹窗 end -->

    <!-- 页内子流程预览弹窗（对齐大厂设计：不跳转新浏览器标签页，支持窗口放大缩小） -->
    <el-dialog v-model="previewDialogVisible" :fullscreen="previewFullscreen" width="880px" append-to-body destroy-on-close>
      <template #header>
        <div class="flex items-center justify-between pr-6">
          <span class="text-base font-medium">{{ `子流程预览：${processName || $t('bpm.k0822')}` }}</span>
          <WindowZoomToggle v-model="previewFullscreen" />
        </div>
      </template>
      <el-tabs v-model="previewTab">
        <el-tab-pane :label="$t('bpm.k0888')" name="flow">
          <div style="max-height: 62vh; overflow: auto; background: #f8fafc; padding: 12px; border-radius: 8px;">
            <AsyncScWorkflow v-if="previewModelConfig && previewModelConfig.nodeName" :model-value="previewModelConfig" disabled />
            <el-empty v-else :description="$t('bpm.k1178')" />
          </div>
        </el-tab-pane>
        <el-tab-pane :label="$t('bpm.k0421')" name="form">
          <div style="max-height: 62vh; overflow: auto; padding: 8px;">
            <er-form-preview
              v-if="hasChildFormPreview"
              ref="childFormPreviewRef"
              :is-show-complete-button="false"
            />
            <el-empty v-else :description="$t('bpm.k1179')" />
          </div>
        </el-tab-pane>
      </el-tabs>
    </el-dialog>
  </div>
</template>

<script>
  import { confirmDeleteNode } from '../utils/confirm.js';
  import { defineAsyncComponent } from 'vue';
  import addNode from './addNode.vue';
  import FlowFieldSelect from '../components/FlowFieldSelect.vue';
  import FieldHelpTip from '../components/FieldHelpTip.vue';
  import WindowZoomToggle from '../components/WindowZoomToggle.vue';
  import { extractSubformContainers, extractUserSelectFields } from '../utils/formFields';
  import { patchExtendConfig, generateNodeKey } from '../utils/extendConfig.js';
  import { erFormPreview } from '@/components/flowComponents/packages/formEditor';
  import { ElMessage } from 'element-plus';
  import process from '@/api/bpm/process';
import { bt } from '@/utils/bpmI18n'

  const AsyncScWorkflow = defineAsyncComponent(() => import('../index.vue'));

  export default {
    components: {
      addNode,
      FlowFieldSelect,
      FieldHelpTip,
      WindowZoomToggle,
      AsyncScWorkflow,
      erFormPreview,
    },
    inject: ['getProcessForm'],
    props: {
      modelValue: { type: Object, default: () => {} },
      disabled: {
        type: Boolean,
        default: false,
      },
    },
    data() {
      return {
        nodeConfig: {},
        drawer: false,
        isEditTitle: false,
        form: {},
        options: [],
        loading: false,
        processName: '',
        parentFormFields: [],
        parentFormStructure: {},
        childFormStructure: {},
        previewDialogVisible: false,
        previewFullscreen: false,
        isFullscreen: false,
        previewTab: 'flow',
        previewModelConfig: {},
        subProcessConfig: {
          inputMappings: [],
          outputMappings: [],
          onParentRevoke: true,
          multiMode: 'single',
          multiSourceField: '',
          multiItemVar: '_multiItem',
        },
      };
    },
    computed: {
      multiSourceGroups() {
        if (this.subProcessConfig.multiMode === 'multi_subform') {
          const list = extractSubformContainers(this.parentFormStructure);
          return list.length ? [{ label: bt('bpm.k0091'), options: list }] : [];
        }
        if (this.subProcessConfig.multiMode === 'multi_users') {
          const list = extractUserSelectFields(this.parentFormStructure);
          return list.length ? [{ label: bt('bpm.k0090'), options: list }] : [];
        }
        return [];
      },
      multiSourceEmptyTip() {
        if (this.subProcessConfig.multiMode === 'multi_subform' && this.multiSourceGroups.length === 0) {
          return bt('bpm.k0575');
        }
        if (this.subProcessConfig.multiMode === 'multi_users' && this.multiSourceGroups.length === 0) {
          return bt('bpm.k0574');
        }
        return '';
      },
      hasChildFormPreview() {
        return Array.isArray(this.childFormStructure?.fields) && this.childFormStructure.fields.length > 0;
      },
    },
    watch: {
      modelValue() {
        this.nodeConfig = this.modelValue;
      },
    },
    mounted() {
      this.nodeConfig = this.modelValue;
    },
    methods: {
      chooseProcess(e) {
        const found = (this.options || []).find((i) => String(i.id) === String(e));
        this.processName = found ? found.processName : '';
        if (e) {
          this.getProcessDetail(e);
        }
      },
      handleMultiModeChange() {
        // 切换触发实例模式时清空上一次选择的来源字段，避免跨模式残留旧键值
        this.subProcessConfig.multiSourceField = '';
      },
      show() {
        if (this.disabled) return;
        this.form = JSON.parse(JSON.stringify(this.nodeConfig));
        // const { formStructure } = JSON.parse(this.processForm)
        const { formStructure } = this.getProcessForm();
        this.parentFormFields = formStructure?.fields || [];
        this.parentFormStructure = formStructure || {};
        const savedSubCfg = this.form.extendConfig?.subProcessConfig || {};
        this.subProcessConfig = {
          inputMappings: Array.isArray(savedSubCfg.inputMappings) ? JSON.parse(JSON.stringify(savedSubCfg.inputMappings)) : [],
          outputMappings: Array.isArray(savedSubCfg.outputMappings) ? JSON.parse(JSON.stringify(savedSubCfg.outputMappings)) : [],
          onParentRevoke: savedSubCfg.onParentRevoke !== false,
          multiMode: savedSubCfg.multiMode || 'single',
          multiSourceField: savedSubCfg.multiSourceField || '',
          multiItemVar: savedSubCfg.multiItemVar || '_multiItem',
        };
        const formConfig = this.form.extendConfig?.formConfig || [];
        const operateTable = (formStructure?.fields || []).map((item) => {
          let opera = '1';
          formConfig.map((i) => {
            if (item.id === i.id) {
              opera = i.opera;
            }
          });
          return { label: item.label, id: item.id, opera: opera };
        });
        patchExtendConfig(this.form, { formConfig: operateTable });
        /**
         * 将后台给的 callProcess 重新组装
         * 拿着id去获取process值，在塞入子流程下拉列中
         * @type {*}
         */
        const newCallProcess = this.form?.callProcess;
        if (newCallProcess) {
          const str = String(newCallProcess);
          const colonIdx = str.indexOf(':');
          const procId = colonIdx !== -1 ? str.slice(0, colonIdx) : str;
          const procName = colonIdx !== -1 ? str.slice(colonIdx + 1) : '';
          this.form.subProcessValue = String(procId);
          this.processName = procName;
          this.form.callProcess = `${procId}:${procName}`;
          this.getProcessDetail(procId);
        } else {
          process.childProcessTop10Api({ keyword: '' }).then((res) => {
            this.options = (res || []).map((item) => ({ ...item, id: String(item.id) }));
          });
        }
        this.drawer = true;
      },
      editTitle(refName) {
        if (this.disabled) return;
        this.isEditTitle = true;
        this.$nextTick(() => {
          if (this.$refs[refName]) {
            this.$refs[refName].focus();
          }
        });
      },
      saveTitle() {
        const title = this.drawer ? this.form.nodeName : this.nodeConfig.nodeName;
        if (!title) {
          return ElMessage.warning(bt('bpm.k0854'));
        }
        this.isEditTitle = false;
      },
      save() {
        if (!this.form.nodeKey) {
          this.form.nodeKey = generateNodeKey(this.form.type);
        }
        if (!this.form.subProcessValue) {
          return ElMessage.warning(bt('bpm.k1264'));
        }
        if (this.subProcessConfig.multiMode !== 'single' && !this.subProcessConfig.multiSourceField) {
          return ElMessage.warning(bt('bpm.k1288'));
        }
        this.form.callProcess = `${this.form.subProcessValue}:${this.processName}`;
        this.form.extendConfig = {
          ...(this.form.extendConfig || {}),
          subProcessConfig: {
            inputMappings: (this.subProcessConfig.inputMappings || []).filter((m) => m.sourceFieldKey && m.targetFieldKey),
            outputMappings: (this.subProcessConfig.outputMappings || []).filter((m) => m.sourceFieldKey && m.targetFieldKey),
            onParentRevoke: this.subProcessConfig.onParentRevoke !== false,
            multiMode: this.subProcessConfig.multiMode || 'single',
            multiSourceField: this.subProcessConfig.multiSourceField || '',
            multiItemVar: this.subProcessConfig.multiItemVar || '_multiItem',
          },
        };
        this.$emit('update:modelValue', this.form);
        this.drawer = false;
      },
      delNode() {
        confirmDeleteNode(() => this.$emit('update:modelValue', this.nodeConfig.childNode));
      },
      toText(nodeConfig) {
        const { callProcess } = nodeConfig;
        if (callProcess) {
          const str = String(callProcess);
          const colonIdx = str.indexOf(':');
          return colonIdx !== -1 ? str.slice(colonIdx + 1) : str;
        } else {
          return false;
        }
      },
      async fetchData(query) {
        // 如果输入为空，则不调用接口
        if (!query) {
          return;
        }
        this.loading = true;
        try {
          const data = await process.childProcessTop10Api({ keyword: query });
          this.options = (data || []).map((item) => ({ ...item, id: String(item.id) }));
          this.loading = false;
        } catch (e) {
          this.loading = false;
        }
      },
      async getProcessDetail(id) {
        const detail = await process.processDetailApi(id);
        const { processId, processName, processForm, modelContent } = detail || {};
        if (processId != null) {
          const strId = String(processId);
          if (!this.options.some((o) => String(o.id) === strId)) {
            this.options = [{ id: strId, processName }, ...this.options];
          }
          if (!this.processName && processName) {
            this.processName = processName;
          }
        }
        try {
          const parsedForm = typeof processForm === 'string' ? JSON.parse(processForm || '{}') : processForm || {};
          this.childFormStructure = parsedForm?.formStructure || parsedForm || {};
        } catch {
          this.childFormStructure = {};
        }
        try {
          const parsedModel = typeof modelContent === 'string' ? JSON.parse(modelContent || '{}') : modelContent || {};
          this.previewModelConfig = parsedModel?.nodeConfig || {};
        } catch {
          this.previewModelConfig = {};
        }
      },
      async openViewEv() {
        const id = this.form.subProcessValue;
        if (!id) {
          ElMessage.warning(bt('bpm.k1200'));
          return false;
        }
        await this.getProcessDetail(id);
        this.previewTab = 'flow';
        this.previewDialogVisible = true;
        if (this.hasChildFormPreview) {
          this.$nextTick(() => {
            this.$refs.childFormPreviewRef?.setData?.(this.childFormStructure);
          });
        }
      },
    },
  };
</script>

<style></style>
