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
          <div class="ml-auto">
            <WindowZoomToggle v-model="isFullscreen" />
          </div>
        </div>
      </template>
      <el-container>
        <el-main>
          <el-radio-group v-model="form.triggerType" style="margin-bottom: 15px">
            <el-radio :label="1">立即执行</el-radio>
            <el-radio :label="2">延迟执行</el-radio>
          </el-radio-group>
          <el-form label-position="top">
            <template v-if="form.triggerType === 2">
              <el-form-item label="">
                <el-radio-group v-model="form.delayType">
                  <el-radio-button v-for="v of delayProcessSelfOptions" :key="v.value" :label="v.value">{{ v.label }}</el-radio-button>
                </el-radio-group>
              </el-form-item>

              <el-form-item v-if="form.delayType === 1">
                <el-input v-model="fixedDuration" style="max-width: 300px" type="number" min="0" class="input-with-select">
                  <template #append>
                    <el-select v-model="fixedDurationType" style="width: 115px">
                      <el-option v-for="item in options" :key="item.value" :label="item.label" :value="item.value"/>
                    </el-select>
                  </template> </el-input
                ><span>后进入下一步</span>
              </el-form-item>

              <el-form-item v-if="form.delayType === 2">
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
              <el-select v-model="triggerConfig.actionCode" placeholder="请选择触发器动作" style="width: 100%" @change="onActionCodeChange">
                <el-option v-for="act in triggerActions" :key="act.actionCode" :label="act.actionName" :value="act.actionCode">
                  <div class="flex items-center justify-between">
                    <span>{{ act.actionName }}</span>
                    <span class="text-xs text-gray-400">{{ act.actionCode }}</span>
                  </div>
                </el-option>
              </el-select>
            </el-form-item>

            <template v-if="triggerConfig.actionCode === 'datasource'">
              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-1">
                    <span>绑定数据源</span>
                    <FieldHelpTip content="选择数据源注册中心里已启用的数据源（字典 / 只读SQL / 外部HTTP / 后端服务），触发器执行时按「参数映射」传参调用并把结果映射为出参。数据源配置里的入参默认值（系统变量/固定值）此处自动生效、无需重复传；流程上下文变量（发起人 ${sys.startUserId} 等）会按当前实例解析。可在「数据源管理」里先试跑验证。" />
                  </span>
                </template>
                <el-select v-model="triggerConfig.dsCode" filterable placeholder="请选择已注册数据源" style="width: 100%">
                  <el-option v-for="ds in dataSourceList" :key="ds.dsCode" :label="`${ds.dsName} (${ds.dsCode})`" :value="ds.dsCode" />
                </el-select>
              </el-form-item>
            </template>

            <template v-if="triggerConfig.actionCode === 'spring_bean'">
              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-1">
                    <span>已注册服务</span>
                    <FieldHelpTip :content="CODE_FIELD_HELP.beanName" />
                  </span>
                </template>
                <BeanMethodSelect
                  :bean-name="triggerConfig.beanName"
                  :method-name="triggerConfig.methodName"
                  @update:bean-name="(v) => (triggerConfig.beanName = v)"
                  @update:method-name="(v) => (triggerConfig.methodName = v)"
                />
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

            <template v-if="triggerConfig.actionCode === 'system_log'">
              <el-alert
                type="info"
                :closable="false"
                show-icon
                title="无需额外配置"
                description="执行到该节点时，系统自动写入一条流程节点审计日志（包含流程实例、当前节点、触发时间与操作人），用于流程留痕与审计追溯。"
              />
            </template>

            <el-form-item>
              <template #label>
                <span>参数映射（将表单/系统变量传递给动作）</span>
                <FieldHelpTip content="把值传给触发器动作的入参：左侧=动作入参名（数据源动作=「入参定义」里登记的参数名，可选可手输），右侧=取值来源三选一：表单字段（按字段标识取填写值）/ 系统变量（实例ID、发起人、当前审批人等，执行时取流程真实值）/ 固定值。数据源里已配默认值（系统变量/固定值）的参数可以不映射，执行时自动生效。" />
              </template>
              <ParamMappingEditor
                v-model="triggerConfig.paramMappings"
                :form-structure="local_formStructure"
                :param-options="triggerParamOptions"
                :allow-custom-param="triggerConfig.actionCode !== 'datasource'"
                :param-help="CODE_FIELD_HELP.paramKey"
                :param-placeholder="triggerConfig.actionCode === 'datasource' ? '选择数据源参数' : '接口参数名'"
              />
            </el-form-item>

            <el-collapse class="mt-2">
              <el-collapse-item title="高级 / 开发者兼容模式（仅实施顾问，普通配置请忽略）" name="advanced">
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
  import { confirmDeleteNode } from '../utils/confirm.js';
  import addNode from './addNode.vue';
  import FlowFieldSelect from '../components/FlowFieldSelect.vue';
  import FieldHelpTip from '../components/FieldHelpTip.vue';
  import BeanMethodSelect from '../components/BeanMethodSelect.vue';
  import ParamMappingEditor from '../components/ParamMappingEditor.vue';
  import { CODE_FIELD_HELP, extractDataSourceParams } from '../utils/codeField.js';
  import WindowZoomToggle from '../components/WindowZoomToggle.vue';
  import { delayProcessSelfOptions } from './config';
  import { ElMessage } from 'element-plus';
  import processApi from '@/api/bpm/process';
  import bpmDataSourceApi from '@/api/bpm/datasource';
  import { patchExtendConfig, generateNodeKey } from '../utils/extendConfig.js';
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
      BeanMethodSelect,
      ParamMappingEditor,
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
        CODE_FIELD_HELP,
        formFields: [],
        local_formStructure: {},
        isFullscreen: false,
      };
    },
    computed: {
      // 数据源动作：参数名从数据源配置中自动识别，供下拉选择
      triggerParamOptions() {
        if (this.triggerConfig.actionCode !== 'datasource') return [];
        const ds = this.dataSourceList.find((d) => d.dsCode === this.triggerConfig.dsCode);
        return extractDataSourceParams(ds);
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
      syncTimeFromNodeConfig() {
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
        this.form.triggerType = Number(this.form.triggerType ?? 1);
        this.form.delayType = Number(this.form.delayType ?? 1);
        patchExtendConfig(this.form, {});
        this.syncTimeFromNodeConfig();
        if (this.form.triggerType === 2 && this.form.delayType === 1 && (!this.fixedDuration || this.fixedDuration <= 0)) {
          this.fixedDuration = 1;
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
      onActionCodeChange(code) {
        // 切换动作类型时清理不再适用的专属参数，避免旧入参串到新动作上
        const next = {
          execMode: this.triggerConfig.execMode,
          actionCode: code,
          dsCode: '',
          beanName: '',
          methodName: '',
          method: code === 'http_webhook' ? 'POST' : this.triggerConfig.method,
          url: '',
          paramMappings: [],
        };
        this.triggerConfig = next;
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
          return ElMessage.warning('标题不能为空');
        }
        this.isEditTitle = false;
      },
      save() {
        if (!this.form.nodeKey) {
          this.form.nodeKey = generateNodeKey(this.form.type);
        }
        this.form.triggerType = Number(this.form.triggerType ?? 1);
        this.form.delayType = Number(this.form.delayType ?? 1);
        if (this.form.triggerType === 2 && this.form.delayType === 1 && !Number(this.fixedDuration)) {
          return ElMessage.warning('等待时间数值最小为1');
        }
        if (this.form.triggerType === 2 && this.form.delayType === 2 && !this.automaticComputed) {
          return ElMessage.warning('请选择自动计算的触发时刻');
        }
        if (this.triggerConfig.actionCode === 'http_webhook' && !this.triggerConfig.url?.trim() && !this.form.extendConfig?.args) {
          return ElMessage.warning('请输入 Webhook 回调接口 URL');
        }
        if (this.triggerConfig.actionCode === 'datasource' && !this.triggerConfig.dsCode) {
          return ElMessage.warning('请选择要调用的数据源');
        }
        if (this.triggerConfig.actionCode === 'spring_bean' && (!this.triggerConfig.beanName || !this.triggerConfig.methodName)) {
          return ElMessage.warning('请填写后端 Bean 名称与方法名');
        }
        const timeValue =
          this.form.triggerType === 2
            ? this.form.delayType === 1
              ? `${this.fixedDuration}:${this.fixedDurationType}`
              : `${this.automaticComputed}`
            : '';
        // 只更新自己负责的两个键，保留 extendConfig 上的其它配置
        patchExtendConfig(this.form, {
          time: timeValue,
          triggerConfig: JSON.parse(JSON.stringify(this.triggerConfig)),
        });
        this.$emit('update:modelValue', this.form);
        this.drawer = false;
      },
      delNode() {
        confirmDeleteNode(() => this.$emit('update:modelValue', this.nodeConfig.childNode));
      },
      toText(nodeConfig) {
        const triggerType = Number(nodeConfig?.triggerType);
        const delayType = Number(nodeConfig?.delayType);
        if (triggerType === 1) {
          return `立即执行`;
        } else if (triggerType === 2) {
          const timeStr = nodeConfig?.extendConfig?.time || '';
          const parts = String(timeStr).split(':');
          if (delayType === 1) {
            const num = parts[0];
            const unit = parts[1] || 'm';
            if (!num) return '延迟执行（等待时间未设置）';
            return `延迟执行，等待${num}${mapTip[unit] || unit}`;
          } else if (delayType === 2) {
            const tip = `延迟执行，至当天`;
            const time = nodeConfig?.extendConfig?.time;
            return !time ? tip : `${tip}${time}`;
          }
        } else {
          return false;
        }
      },
    },
  };
</script>

<style></style>
