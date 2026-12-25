<!--发起人-->
<template>
  <div class="node-wrap">
    <div class="node-wrap-box start-node" :class="[disabled ? 'node-wrap-box--disabled' : '', `node-wrap-box--${nodeConfig.local_status}`]">
      <div class="title" style="background: var(--el-color-info)">
        <el-icon class="icon"><user-filled /></el-icon>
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
      </div>
      <div class="content" @click="show">
        <span>{{ toText(nodeConfig) }}</span>
      </div>
    </div>
    <add-node v-model="nodeConfig.childNode" :disabled="disabled"/>
    <el-drawer v-model="drawer" :title="$t('bpm.k0270')" destroy-on-close append-to-body :size="isFullscreen ? '100%' : 640" class="aDrawer">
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
          <el-form label-position="top">
            <el-alert v-if="!form.nodeAssigneeList?.length" :title="$t('bpm.k0064')" type="info" :closable="false" />

            <el-form-item :label="$t('bpm.k1303')">
              <el-button type="primary" icon="plus" round @click="selectHandle(3, form.nodeAssigneeList)">{{ $t('bpm.k1406') }}</el-button>
              <div class="tags-list">
                <el-tag v-for="(role, index) in form.nodeAssigneeList" :key="role.id" type="info" closable @close="delRole(index)">{{ role.name }}</el-tag>
              </div>
            </el-form-item>

            <el-form-item v-if="processType === 'main'" :label="$t('bpm.k1131')">
              <el-table ref="multipleTableRef" :data="form.extendConfig.formConfig" style="width: 100%" border>
                <el-table-column property="label" :label="$t('bpm.k1126')" align="center" />
                <el-table-column align="center">
                  <template #header>{{ $t('bpm.k0728') }}</template>
                  <template #default="scope">
                    <el-radio-group v-model="scope.row.opera">
                      <el-radio value="0" size="small">{{ $t('bpm.k0311') }}</el-radio>
                      <el-radio value="1" size="small">{{ $t('bpm.k1067') }}</el-radio>
                      <el-radio value="2" size="small">{{ $t('bpm.k1446') }}</el-radio>
                    </el-radio-group>
                  </template>
                </el-table-column>
              </el-table>
            </el-form-item>
          </el-form>
        </el-main>
        <el-footer>
          <el-button type="primary" @click="save">{{ $t('bpm.k0131') }}</el-button>
          <el-button @click="drawer = false">{{ $t('bpm.k0293') }}</el-button>
        </el-footer>
      </el-container>
    </el-drawer>
  </div>
</template>

<script>
  import addNode from './addNode.vue';
  import WindowZoomToggle from '../components/WindowZoomToggle.vue';
  import { ElMessage } from 'element-plus';
  import { mapState } from 'pinia';
  import useFlowStore from '@/store/modules/flow';
  import { patchExtendConfig, generateNodeKey } from '../utils/extendConfig.js';
import { bt } from '@/utils/bpmI18n'
  export default {
    components: {
      addNode,
      WindowZoomToggle,
    },
    inject: ['select', 'getProcessForm'],
    props: {
      modelValue: { type: Object, default: () => {} },
      disabled: {
        type: Boolean,
        default: false,
      },
    },
    data() {
      return {
        isFullscreen: false,
        nodeConfig: {},
        drawer: false,
        isEditTitle: false,
        form: {},
      };
    },
    computed: {
      /*Plus() {
			return Plus
		},*/
      ...mapState(useFlowStore, [/*'processForm',*/ 'processType']), //映射函数，取出processForm\processType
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
      show() {
        if (this.disabled) return;
        this.form = JSON.parse(JSON.stringify(this.nodeConfig));
        if (!this.form.extendConfig || typeof this.form.extendConfig !== 'object') {
          this.form.extendConfig = {};
        }
        if (!Array.isArray(this.form.nodeAssigneeList)) {
          this.form.nodeAssigneeList = [];
        }
        /* 自定义表单权限 - 发起人*/
        if (this.processType === 'main') {
          const { formStructure } = this.getProcessForm();
          const formConfig = this.form.extendConfig?.formConfig || [];
          const operateTable = (formStructure?.fields || []).map((item) => {
            let opera = '1';
            formConfig.map((i) => {
              if (item.id === i.id) {
                opera = i.opera;
              }
            });
            return {
              label: item.label,
              id: item.id,
              opera: opera,
            };
          });
          patchExtendConfig(this.form, { formConfig: operateTable });
        }
        /* 自定义表单权限 - 发起人*/
        this.isEditTitle = false;
        this.drawer = true;
      },
      editTitle(refName) {
        if (this.disabled) return;
        this.isEditTitle = true;
        this.$nextTick(() => {
          this.$refs[refName]?.focus();
        });
      },
      saveTitle() {
        const title = this.drawer ? this.form.nodeName : this.nodeConfig.nodeName;
        if (!title) {
          return ElMessage.warning(bt('bpm.k0854'));
        }
        this.isEditTitle = false;
      },
      selectHandle(type, assignees) {
        this.select(type, { assignees });
      },
      delRole(index) {
        this.form.nodeAssigneeList.splice(index, 1);
      },
      save() {
        if (!this.form.nodeKey) {
          this.form.nodeKey = generateNodeKey(this.form.type);
        }
        this.$emit('update:modelValue', this.form);
        this.drawer = false;
      },
      toText(nodeConfig) {
        if (nodeConfig.nodeAssigneeList && nodeConfig.nodeAssigneeList.length > 0) {
          return nodeConfig.nodeAssigneeList.map((item) => item.name).join('、');
        } else {
          return bt('bpm.k0635');
        }
      },
    },
  };
</script>

<style></style>
