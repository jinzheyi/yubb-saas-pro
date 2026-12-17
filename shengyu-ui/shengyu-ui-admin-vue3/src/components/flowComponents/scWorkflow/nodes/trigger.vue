<!--触发器-->
<template>
  <div class="node-wrap">
    <!-- 节点显示 start -->
    <div class="node-wrap-box" :class="[disabled ? 'node-wrap-box--disabled' : '', `node-wrap-box--${nodeConfig.local_status}`]">
      <div class="title" style="background: #2bb58b">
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
        <span v-else class="placeholder">请选择触发器规则</span>
      </div>
    </div>
    <!-- 节点显示 end -->

    <!-- 添加节点 start -->
    <add-node v-model="nodeConfig.childNode" :disabled="disabled"/>
    <!-- 添加节点 end -->

    <!-- 打开侧边弹窗 start -->
    <el-drawer v-model="drawer" title="触发器设置" destroy-on-close append-to-body :size="isFullscreen ? '100%' : 760" class="aDrawer">
      <template #header>
        <div class="node-wrap-drawer__title flex items-center">
          <label v-show="!isEditTitle" @click="editTitle('nodeTitle')"
            >{{ form.nodeName }}<el-icon class="node-wrap-drawer__title-edit"><edit /></el-icon
          ></label>
          <el-input v-show="isEditTitle" ref="nodeTitle" v-model="form.nodeName" clearable class="w-40" @blur="saveTitle" @keyup.enter="saveTitle"/>
          <el-input v-model="form.nodeKey" clearable class="w-40 pl-1.5" placeholder="请填写nodeKey"/>
          <div class="ml-auto">
            <WindowZoomToggle v-model="isFullscreen" />
          </div>
        </div>
      </template>
      <el-container>
        <el-main>
          <el-radio-group v-model="form.triggerType" style="margin-bottom: 15px">
            <el-radio label="1">立即执行</el-radio>
            <el-radio label="2">延迟执行</el-radio>
          </el-radio-group>
          <el-form label-position="top">
            <template v-if="form.triggerType === '2'">
              <el-form-item label="">
                <el-radio-group v-model="form.delayType">
                  <el-radio-button v-for="v of delayProcessSelfOptions" :key="v.value" :label="v.value">{{ v.label }}</el-radio-button>
                </el-radio-group>
              </el-form-item>

              <el-form-item v-if="form.delayType === '1'">
                <el-input v-model="fixedDuration" style="max-width: 300px" type="number" min="0" class="input-with-select">
                  <template #append>
                    <el-select v-model="fixedDurationType" style="width: 115px">
                      <el-option v-for="item in options" :key="item.value" :label="item.label" :value="item.value"/>
                    </el-select>
                  </template> </el-input
                ><span>后进入下一步</span>
              </el-form-item>

              <el-form-item v-if="form.delayType === '2'">
                <el-time-picker v-model="automaticComputed" placeholder="时间点" value-format="HH:mm:ss" />
                <span>后进入下一步</span>
              </el-form-item>
            </template>
            <el-form-item label="执行模式">
              <el-radio-group v-model="triggerConfig.execMode">
                <el-radio label="async">异步通知（不阻塞，失败进台账重试）</el-radio>
                <el-radio label="sync">同步服务调用（等待响应并回写变量）</el-radio>
              </el-radio-group>
            </el-form-item>

            <el-form-item label="触发动作">
              <el-select v-model="triggerConfig.actionCode" placeholder="请选择触发器动作" style="width: 100%">
                <el-option v-for="act in triggerActions" :key="act.actionCode" :label="act.actionName" :value="act.actionCode">
                  <div class="flex items-center justify-between">
                    <span>{{ act.actionName }}</span>
                    <span class="text-xs text-gray-400">{{ act.actionCode }}</span>
                  </div>
                </el-option>
              </el-select>
            </el-form-item>

            <template v-if="triggerConfig.actionCode === 'datasource'">
              <el-form-item label="绑定数据源">
                <el-select v-model="triggerConfig.dsCode" filterable placeholder="请选择已注册数据源" style="width: 100%">
                  <el-option v-for="ds in dataSourceList" :key="ds.dsCode" :label="`${ds.dsName} (${ds.dsCode})`" :value="ds.dsCode" />
                </el-select>
              </el-form-item>
            </template>

            <template v-if="triggerConfig.actionCode === 'spring_bean'">
              <el-form-item label="Spring Bean 与方法名">
                <div class="flex w-full gap-2">
                  <el-input v-model="triggerConfig.beanName" placeholder="beanName" />
                  <el-input v-model="triggerConfig.methodName" placeholder="methodName" />
                </div>
              </el-form-item>
            </template>

            <template v-if="triggerConfig.actionCode === 'http_webhook'">
              <el-form-item label="请求方式与回调地址">
                <div class="flex w-full gap-2">
                  <el-select v-model="triggerConfig.method" style="width: 100px">
                    <el-option label="POST" value="POST" />
                    <el-option label="GET" value="GET" />
                  </el-select>
                  <el-input v-model="triggerConfig.url" placeholder="请输入回调接口 URL（如 https://...）" clearable class="flex-1" />
                </div>
              </el-form-item>
            </template>

            <el-form-item>
              <template #label>
                <span>参数映射（将表单/系统变量传递给动作）</span>
                <FieldHelpTip content="将主表单字段、明细表字段或系统变量（实例ID/发起人）映射为触发器动作的入参字段。" />
              </template>
              <div class="w-full space-y-2">
                <div v-for="(row, idx) in triggerConfig.paramMappings" :key="idx" class="flex items-center gap-2">
                  <el-input v-model="row.targetKey" placeholder="目标参数名" style="width: 130px" />
                  <el-select v-model="row.sourceType" style="width: 115px" @change="row.sourceValue = ''">
                    <el-option label="表单字段" value="formField" />
                    <el-option label="系统变量" value="systemVar" />
                    <el-option label="固定值" value="fixed" />
                  </el-select>
                  <FlowFieldSelect
                    v-if="row.sourceType === 'formField'"
                    v-model="row.sourceValue"
                    :form-structure="local_formStructure"
                    placeholder="选择表单字段或输入自定义变量"
                    class="flex-1"
                  />
                  <el-select v-else-if="row.sourceType === 'systemVar'" v-model="row.sourceValue" placeholder="选择系统变量" class="flex-1">
                    <el-option label="流程实例ID" value="instanceId" />
                    <el-option label="发起人ID" value="startUserId" />
                    <el-option label="发起人姓名" value="startUserName" />
                  </el-select>
                  <el-input v-else v-model="row.sourceValue" placeholder="固定值" class="flex-1" />
                  <el-button link type="danger" icon="Delete" @click="triggerConfig.paramMappings.splice(idx, 1)" />
                </div>
                <el-button link type="primary" icon="Plus" @click="addParamMapping">添加参数映射</el-button>
              </div>
            </el-form-item>

            <el-collapse class="mt-2">
              <el-collapse-item title="高级 / 开发者兼容模式（可选）" name="advanced">
                <el-form-item label="自定义 TaskTrigger 实现类（留空走动作注册中心）">
                  <el-input v-model="form.extendConfig.trigger" placeholder="可选，自定义 TaskTrigger 实现类全限定名" clearable />
                </el-form-item>
                <el-form-item label="兼容 JSON 参数（可选）">
                  <el-input v-model="form.extendConfig.args" :rows="3" type="textarea" placeholder="可选，旧版执行参数(json格式)" />
                </el-form-item>
              </el-collapse-item>
            </el-collapse>
          </el-form>
        </el-main>
        <el-footer>
          <el-button type="primary" @click="save">保存</el-button>
          <el-button @click="drawer = false">取消</el-button>
        </el-footer>
      </el-container>
    </el-drawer>
    <!-- 打开侧边弹窗 end -->
  </div>
</template>

<script>
  import addNode from './addNode.vue';
  import FlowFieldSelect from '../components/FlowFieldSelect.vue';
  import FieldHelpTip from '../components/FieldHelpTip.vue';
  import WindowZoomToggle from '../components/WindowZoomToggle.vue';
  import { delayProcessSelfOptions } from './config';
  import { ElMessage } from 'element-plus';
  import processApi from '@/api/bpm/process';
  import bpmDataSourceApi from '@/api/bpm/datasource';
  const mapTip = {
    d: '天',
    h: '小时',
    m: '分钟',
  };
  export default {
    components: {
      addNode,
      FlowFieldSelect,
      FieldHelpTip,
      WindowZoomToggle,
    },
    inject: {
      getProcessForm: { default: () => () => ({ formStructure: { fields: [] } }) },
    },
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
        options: [
          { label: '天', value: 'd' },
          { label: '小时', value: 'h' },
          { label: '分钟', value: 'm' },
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
        triggerActions: [
          { actionCode: 'http_webhook', actionName: 'HTTP Webhook 接口回调' },
          { actionCode: 'system_log', actionName: '流程节点审计日志记录' },
        ],
        triggerConfig: {
          execMode: 'async',
          actionCode: 'http_webhook',
          dsCode: '',
          beanName: '',
          methodName: '',
          method: 'POST',
          url: '',
          paramMappings: [],
        },
        dataSourceList: [],
        formFields: [],
        local_formStructure: {},
        isFullscreen: false,
      };
    },
    watch: {
      modelValue() {
        this.nodeConfig = this.modelValue;
      },
    },
    mounted() {
      this.nodeConfig = this.modelValue;
      const { delayType, triggerType } = this.nodeConfig;

      // 检查 extendConfig 是否存在，如果不存在则初始化
      if (!this.nodeConfig.hasOwnProperty('extendConfig')) {
        this.nodeConfig.extendConfig = {
          time: '', // 立即执行 time不用设置
          args: '',
          trigger: '',
        };
        return;
      }
      if (triggerType === '1') return;
      const timeStr = this.nodeConfig?.extendConfig?.time;
      if (delayType === '1' && typeof timeStr === 'string' && timeStr.includes(':')) {
        const extendConfig = timeStr.split(':');
        this.fixedDuration = extendConfig[0] || 1;
        this.fixedDurationType = extendConfig[1] || 'm';
      }
      if (delayType === '2' && timeStr) {
        this.automaticComputed = timeStr;
      }
    },
    methods: {
      show() {
        if (this.disabled) return;
        this.form = JSON.parse(JSON.stringify(this.nodeConfig));
        if (!this.form.extendConfig) {
          this.form.extendConfig = { time: '', args: '', trigger: '' };
        }
        const savedCfg = this.form.extendConfig.triggerConfig;
        this.triggerConfig = {
          execMode: savedCfg?.execMode || 'async',
          actionCode: savedCfg?.actionCode || 'http_webhook',
          dsCode: savedCfg?.dsCode || '',
          beanName: savedCfg?.beanName || '',
          methodName: savedCfg?.methodName || '',
          method: savedCfg?.method || 'POST',
          url: savedCfg?.url || '',
          paramMappings: Array.isArray(savedCfg?.paramMappings) ? JSON.parse(JSON.stringify(savedCfg.paramMappings)) : [],
        };
        bpmDataSourceApi.simpleList().then((res) => {
          this.dataSourceList = Array.isArray(res) ? res : [];
        }).catch(() => {});
        const { formStructure } = this.getProcessForm?.() || {};
        this.formFields = formStructure?.fields || [];
        this.local_formStructure = formStructure || {};
        processApi.getTriggerActionsApi?.().then((res) => {
          if (Array.isArray(res) && res.length) {
            this.triggerActions = res;
          }
        }).catch(() => {});
        this.drawer = true;
      },
      addParamMapping() {
        this.triggerConfig.paramMappings.push({
          targetKey: '',
          sourceType: 'formField',
          sourceValue: '',
        });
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
          return ElMessage.warning('标题不能为空');
        }
        this.isEditTitle = false;
      },
      save() {
        if (!this.form.nodeKey) {
          return ElMessage.error('请填写nodeKey');
        }
        if (this.form.triggerType === '2' && this.form.delayType === '1' && !Number(this.fixedDuration)) {
          return ElMessage.warning('等待时间数值最小为1');
        }
        if (this.triggerConfig.actionCode === 'http_webhook' && !this.triggerConfig.url?.trim() && !this.form.extendConfig?.args) {
          return ElMessage.warning('请输入 Webhook 回调接口 URL');
        }
        this.form.extendConfig.time =
          this.form.triggerType === '2' ? (this.form.delayType === '1' ? `${this.fixedDuration}:${this.fixedDurationType}` : `${this.automaticComputed}`) : '';
        this.form.extendConfig.triggerConfig = JSON.parse(JSON.stringify(this.triggerConfig));
        this.$emit('update:modelValue', this.form);
        this.drawer = false;
      },
      delNode() {
        this.$emit('update:modelValue', this.nodeConfig.childNode);
      },
      toText(nodeConfig) {
        const { triggerType, delayType } = nodeConfig;
        if (triggerType === '1') {
          return `立即执行`;
        } else if (triggerType === '2') {
          if (delayType === '1') {
            return `延迟执行，等待${this.fixedDuration}${mapTip[this.fixedDurationType]}`;
          } else if (delayType === '2') {
            const tip = `延迟执行，至当天`;
            return !this.automaticComputed ? tip : `${tip}${this.automaticComputed}`;
          }
        } else {
          return false;
        }
      },
    },
  };
</script>

<style></style>
