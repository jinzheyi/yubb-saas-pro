<!--延迟等待-->
<template>
  <div class="node-wrap">
    <!-- 节点显示 start -->
    <div class="node-wrap-box" :class="[disabled ? 'node-wrap-box--disabled' : '', `node-wrap-box--${nodeConfig.local_status}`]">
      <div class="title" style="background: var(--el-color-danger)">
        <el-icon class="icon"><Clock /></el-icon>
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
        <span v-else class="placeholder">{{ $t('bpm.k1269') }}</span>
      </div>
    </div>
    <!-- 节点显示 end -->

    <!-- 添加节点 start -->
    <add-node v-model="nodeConfig.childNode" :disabled="disabled"/>
    <!-- 添加节点 end -->

    <!-- 打开侧边弹窗 start -->
    <el-drawer v-model="drawer" :title="$t('bpm.k0542')" destroy-on-close append-to-body :size="isFullscreen ? '100%' : 640" class="aDrawer">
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
            <el-form-item :label="$t('bpm.k0543')">
              <el-radio-group v-model="form.delayType">
                <el-radio-button v-for="v of delayProcessSelfOptions" :key="v.value" :value="v.value">{{ $t(v.label) }}</el-radio-button>
              </el-radio-group>
            </el-form-item>

            <el-form-item v-if="form.delayType === 1">
              <el-input v-model="fixedDuration" style="max-width: 300px" type="number" min="1" class="input-with-select">
                <template #append>
                  <el-select v-model="fixedDurationType" style="width: 115px">
                    <el-option v-for="item in options" :key="item.value" :label="item.label" :value="item.value"/>
                  </el-select>
                </template> </el-input
              ><span>{{ $t('bpm.k0342') }}</span>
            </el-form-item>

            <el-form-item v-if="form.delayType === 2">
              <el-time-picker v-model="automaticComputed" :placeholder="$t('bpm.k0774')" value-format="HH:mm:ss" />
              <span>{{ $t('bpm.k0342') }}</span>
            </el-form-item>
          </el-form>
        </el-main>
        <el-footer>
          <el-button type="primary" @click="save">{{ $t('bpm.k0131') }}</el-button>
          <el-button @click="drawer = false">{{ $t('bpm.k0293') }}</el-button>
        </el-footer>
      </el-container>
    </el-drawer>
    <!-- 打开侧边弹窗 end -->
  </div>
</template>

<script>
  import { confirmDeleteNode } from '../utils/confirm.js';
  import addNode from './addNode.vue';
  import WindowZoomToggle from '../components/WindowZoomToggle.vue';
  import { delayProcessSelfOptions } from './config';
  import { ElMessage } from 'element-plus';
  import { patchExtendConfig, generateNodeKey } from '../utils/extendConfig.js';
import { bt } from '@/utils/bpmI18n'
  const mapTip = {
    d: '天',
    h: '小时',
    m: '分钟',
  };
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
        options: [
          { label: bt('bpm.k0403'), value: 'd' },
          { label: bt('bpm.k0497'), value: 'h' },
          { label: bt('bpm.k0218'), value: 'm' },
        ],
        // 固定时长 start
        fixedDuration: 1,
        fixedDurationType: 'm',
        selectedLabel: '分钟',
        // 固定时长 end

        // 自动计算 start
        automaticComputed: '',
        // 自动计算 end
        delayProcessSelfOptions,
      };
    },
    watch: {
      modelValue() {
        this.nodeConfig = this.modelValue;
      },
    },
    mounted() {
      this.nodeConfig = this.modelValue;
      this.syncFromNodeConfig();
    },
    methods: {
      syncFromNodeConfig() {
        // 每次打开都以当前节点配置为准，避免节点被外部更新后仍沿用上次解析的组件状态
        const delayType = Number(this.nodeConfig?.delayType ?? 1);
        const timeStr = this.nodeConfig?.extendConfig?.time;
        if (delayType === 1 && typeof timeStr === 'string' && timeStr.includes(':')) {
          const parts = timeStr.split(':');
          this.fixedDuration = parts[0] || 1;
          this.fixedDurationType = parts[1] || 'm';
        }
        if (delayType === 2) {
          this.automaticComputed = timeStr || '';
        }
      },
      show() {
        if (this.disabled) return;
        this.form = JSON.parse(JSON.stringify(this.nodeConfig));
        this.form.delayType = Number(this.form.delayType ?? 1);
        this.syncFromNodeConfig();
        // 延迟节点没有固定时长的扩展键时给默认值，防止界面上出现 undefined
        if (this.form.delayType === 1 && (!this.fixedDuration || this.fixedDuration <= 0)) {
          this.fixedDuration = 1;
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
        this.form.delayType = Number(this.form.delayType ?? 1);
        if (this.form.delayType === 1 && !Number(this.fixedDuration)) {
          return ElMessage.warning(bt('bpm.k1029'));
        }
        if (this.form.delayType === 2 && !this.automaticComputed) {
          return ElMessage.warning(bt('bpm.k1283'));
        }
        // 只更新 time 键，保留 extendConfig 上的其它扩展配置
        patchExtendConfig(this.form, {
          time: this.form.delayType === 1 ? `${this.fixedDuration}:${this.fixedDurationType}` : `${this.automaticComputed}`,
        });
        this.$emit('update:modelValue', this.form);
        this.drawer = false;
      },
      delNode() {
        confirmDeleteNode(() => this.$emit('update:modelValue', this.nodeConfig.childNode));
      },
      toText(nodeConfig) {
        const delayType = Number(nodeConfig?.delayType);
        if (delayType === 1) {
          const timeStr = nodeConfig?.extendConfig?.time || '';
          const parts = String(timeStr).split(':');
          const num = parts[0];
          const unit = parts[1] || 'm';
          if (!num) return bt('bpm.k1030');
          return `等待${num}${mapTip[unit] || unit}`;
        } else if (delayType === 2) {
          const time = nodeConfig?.extendConfig?.time;
          return !time ? `至当天` : `至当天${time}`;
        } else {
          return false;
        }
      },
    },
  };
</script>

<style></style>
