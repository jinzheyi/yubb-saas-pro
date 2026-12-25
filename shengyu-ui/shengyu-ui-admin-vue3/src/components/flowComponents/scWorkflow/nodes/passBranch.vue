<!--自动通过-->
<template>
  <div class="node-wrap">
    <div class="node-wrap-box" :class="[disabled ? 'node-wrap-box--disabled' : '', `node-wrap-box--${nodeConfig.local_status}`]">
      <div class="title" style="background: var(--el-color-success)">
        <el-icon class="icon"><promotion /></el-icon>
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
        <span v-else class="placeholder">{{ $t('bpm.k1252') }}</span>
      </div>
    </div>
    <add-node v-model="nodeConfig.childNode" :disabled="disabled"/>
    <el-drawer v-model="drawer" :title="$t('bpm.k1093')" destroy-on-close append-to-body :size="isFullscreen ? '100%' : 640" class="aDrawer">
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
          <el-alert
            type="success"
            :closable="false"
            show-icon
            :title="$t('bpm.k1095')"
            :description="$t('bpm.k0906')"
            class="mb-4"
          />
          <el-form label-position="top">
            <el-form-item :label="$t('bpm.k1106')">
              <el-input v-model="form.nodeName" :placeholder="$t('bpm.k1248')" clearable />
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
  import { confirmDeleteNode } from '../utils/confirm.js';
  import addNode from './addNode.vue';
  import WindowZoomToggle from '../components/WindowZoomToggle.vue';
  import { ElMessage } from 'element-plus';
  import { generateNodeKey } from '../utils/extendConfig.js';
import { bt } from '@/utils/bpmI18n'

  export default {
    components: {
      addNode,
      WindowZoomToggle,
    },
    inject: ['select'],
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
        if (!this.nodeConfig.nodeName) {
          return ElMessage.warning(bt('bpm.k0854'));
        }
        this.isEditTitle = false;
      },
      save() {
        if (!this.form.nodeName) {
          return ElMessage.warning(bt('bpm.k1107'));
        }
        if (!this.form.nodeKey) {
          this.form.nodeKey = generateNodeKey(this.form.type);
        }
        this.$emit('update:modelValue', this.form);
        this.drawer = false;
      },
      delNode() {
        confirmDeleteNode(() => this.$emit('update:modelValue', this.nodeConfig.childNode));
      },
      selectHandle(type, assignees) {
        this.select(type, { assignees });
      },
      toText(nodeConfig) {
        return bt('bpm.k1093');
      },
    },
  };
</script>

<style></style>
