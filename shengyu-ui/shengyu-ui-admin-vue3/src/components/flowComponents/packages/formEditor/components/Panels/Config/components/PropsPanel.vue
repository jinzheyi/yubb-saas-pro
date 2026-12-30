<script>
  import { ElMessage, ElMessageBox } from 'element-plus';
  import { ref, computed, reactive, watchEffect, watch, unref, provide, onMounted, inject } from 'vue';
  import utils from '@/components/flowComponents/packages/utils';
  import { evalArithmetic } from '@/components/flowComponents/packages/utils/arithmetic.js';
  import hooks from '@/components/flowComponents/packages/hooks';
  import PanelsConfigComponentsCheckboxComponent from './CheckboxComponent.vue';
  import PanelsConfigComponentsCollapseComponent from './CollapseComponent.vue';
  import PanelsConfigComponentsTypeComponent from './TypeComponent.vue';
  import PanelsConfigComponentsBorderComponent from './BorderComponent.vue';
  import PanelsConfigComponentsLimitComponent from './LimitComponent.vue';
  import PanelsConfigComponentsAllsidesComponent from './AllsidesComponent.vue';
  import PanelsConfigComponentsBackgroundComponent from './BackgroundComponent.vue';
  import PanelsConfigComponentsDataComponent1 from './DataComponent1.jsx';
  import PanelsConfigComponentsDataComponent2 from './DataComponent2.jsx';
  import PanelsConfigComponentsDataComponent3 from './DataComponent3.vue';
  import PanelsConfigComponentsSubformDefaultValue from './SubformDefaultValue.vue';
  import Icon from '@/components/flowComponents/packages/icon';
  import { CopyDocument, QuestionFilled, MagicStick, Refresh } from '@element-plus/icons-vue';
  import useFlowStore from '@/store/modules/flow';
  import modelApi from '@/api/bpm/process';
  import { CODE_FIELD_HELP, validateCodeFormat } from '@/components/flowComponents/scWorkflow/utils/codeField.js';
  import { collectAllFields, findFieldKeyDuplicates } from '@/components/flowComponents/packages/utils/fieldRefs.js';
  import { nanoid } from '@/components/flowComponents/packages/utils/nanoid';
  import _ from 'lodash-es';
  export default {
    name: 'ConfigPropsPanel',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
import { bt } from '@/utils/bpmI18n'

  const ER = inject('Everright');
  const ns = hooks.useNamespace('PropsPanel');
  const { t } = hooks.useI18n();
  const flowStore = useFlowStore();
  const flowNodeRefreshTick = ref(0);
  const refreshingFlowNodes = ref(false);

  const extractWorkflowNodes = (rawContent) => {
    if (!rawContent) return [];
    let root = rawContent;
    if (typeof rawContent === 'string') {
      try {
        root = JSON.parse(rawContent);
      } catch {
        return [];
      }
    }
    if (root?.nodeConfig) root = root.nodeConfig;
    const list = [];
    const seen = new Set();
    const walk = (node) => {
      if (!node || typeof node !== 'object') return;
      const tNum = Number(node.type);
      if ((tNum === 1 || tNum === 2 || tNum === 5) && node.nodeName) {
        const uniq = `${node.nodeKey || ''}::${node.nodeName}`;
        if (!seen.has(uniq)) {
          seen.add(uniq);
          list.push({
            nodeKey: node.nodeKey || '',
            nodeName: node.nodeName,
            type: tNum,
          });
        }
      }
      if (Array.isArray(node.conditionNodes)) node.conditionNodes.forEach(walk);
      if (Array.isArray(node.parallelNodes)) node.parallelNodes.forEach(walk);
      if (node.childNode) walk(node.childNode);
    };
    walk(root);
    return list;
  };

  const flowNodeOptions = computed(() => {
    void flowNodeRefreshTick.value;
    return extractWorkflowNodes(flowStore?.modelContent);
  });

  const missingBoundNodes = computed(() => {
    const selected = target.value?.options?.bindNodeNames;
    if (!Array.isArray(selected) || !selected.length || !flowNodeOptions.value.length) return [];
    return selected.filter((name) => !flowNodeOptions.value.some((n) => n.nodeName === name || n.nodeKey === name));
  });

  const refreshWorkflowNodes = async () => {
    refreshingFlowNodes.value = true;
    try {
      if (flowStore?.processId && !flowStore?.modelContent) {
        const res = await modelApi.getProcessDetail({ id: flowStore.processId });
        if (res?.modelContent) {
          const parsed = JSON.parse(res.modelContent);
          flowStore.setModelContent(JSON.stringify(parsed?.nodeConfig || parsed));
        }
      }
      flowNodeRefreshTick.value++;
      ElMessage.success(`已同步最新流程节点（共 ${flowNodeOptions.value.length} 个）`);
    } catch {
      flowNodeRefreshTick.value++;
    } finally {
      refreshingFlowNodes.value = false;
    }
  };
  const { type, state, checkTypeBySelected, target, isSelectField, isSelectGrid, isSelectTabs, isSelectCollapse, isSelectTable, isPc, isSelectSubform } =
    hooks.useTarget();
  defineEmits(['changePanel']);
  const bgStatus = ref(false);
  provide('Everright-propsPanel', {
    bgStatus,
  });
  const dialogVisible = ref(false);
  const dataRef = ref();
  const titleRef = ref();
  const options = [
    {
      value: 'date',
      label: 'date',
    },
    {
      value: 'dates',
      label: 'dates',
    },
    {
      value: 'datetime',
      label: 'datetime',
    },
    // {
    //   value: 'week',
    //   label: 'week'
    // },
    {
      value: 'datetimerange',
      label: 'datetimerange',
    },
    {
      value: 'daterange',
      label: 'daterange',
    },
    // {
    //   value: 'monthrange',
    //   label: 'monthrange'
    // }
  ];
  const options0 = computed(() => {
    let result = [];
    if (checkTypeBySelected(['time'])) {
      result = [
        {
          label: 'HH:mm',
          value: 'HH:mm',
        },
        {
          label: 'HH:mm:ss',
          value: 'HH:mm:ss',
        },
        {
          label: bt('bpm.k0019'),
          value: 'HH时mm分ss秒',
        },
      ];
    }
    if (checkTypeBySelected(['date'])) {
      if (target.value.options.type === 'datetime') {
        result = [
          {
            label: 'YYYY-MM-DD HH:mm:ss',
            value: 'YYYY-MM-DD HH:mm:ss',
          },
          {
            label: 'YYYY-MM-DD hh:mm:ss',
            value: 'YYYY-MM-DD hh:mm:ss',
          },
        ];
      } else {
        result = [
          {
            label: 'YYYY-MM-DD',
            value: 'YYYY-MM-DD',
          },
          {
            label: 'YYYY/MM/DD',
            value: 'YYYY/MM/DD',
          },
          {
            label: bt('bpm.k0027'),
            value: 'YYYY年MM月DD日',
          },
        ];
      }
    }
    return result;
  });
  const widthOptions = ['1/4', '1/3', '1/2', '2/3', '3/4', '1'];
  const options1 = computed(() => {
    return widthOptions.map((e, index) => {
      const result = {
        value: e,
        disabled: false,
        icon: `widthRatioP${index + 1}`,
      };
      const otherNodes = target.value.context.parent.columns;
      switch (otherNodes.length) {
        case 2:
          result.disabled = /^(1)$/.test(result.value);
          break;
        case 3:
          result.disabled = /^(1|3\/4|2\/3|1\/4)$/.test(result.value);
          break;
      }
      return result;
    });
  });
  const options2 = ['none', 'solid', 'dotted', 'dashed', 'double', 'groove', 'ridge', 'inset', 'outset'];
  const options4 = computed(() => {
    return [
      {
        label: t('er.config.tabsLayout.style.options[0]'),
        value: '',
        icon: 'tabStyleP1',
      },
      {
        label: t('er.config.tabsLayout.style.options[1]'),
        value: 'card',
        icon: 'tabStyleP2',
      },
      {
        label: t('er.config.tabsLayout.style.options[2]'),
        value: 'border-card',
        icon: 'tabStyleP3',
      },
    ];
  });
  const options5 = computed(() => {
    return [
      {
        label: t('er.config.tabsLayout.tabPosition.options[0]'),
        value: 'top',
        icon: 'tabsLocationP1',
      },
      {
        label: t('er.config.tabsLayout.tabPosition.options[1]'),
        value: 'bottom',
        icon: 'tabsLocationP2',
      },
      {
        label: t('er.config.tabsLayout.tabPosition.options[2]'),
        value: 'left',
        icon: 'tabsLocationP3',
      },
      {
        label: t('er.config.tabsLayout.tabPosition.options[3]'),
        value: 'right',
        icon: 'tabsLocationP4',
      },
    ];
  });
  const options6 = computed(() => {
    return [
      {
        label: t('er.config.gridLayout.justify.options[0]'),
        value: 'start',
        icon: 'horizontalLayoutP1',
      },
      {
        label: t('er.config.gridLayout.justify.options[1]'),
        value: 'end',
        icon: 'horizontalLayoutP2',
      },
      {
        label: t('er.config.gridLayout.justify.options[2]'),
        value: 'center',
        icon: 'horizontalLayoutP3',
      },
      {
        label: t('er.config.gridLayout.justify.options[3]'),
        value: 'space-around',
        icon: 'horizontalLayoutP4',
      },
      {
        label: t('er.config.gridLayout.justify.options[4]'),
        value: 'space-between',
        icon: 'horizontalLayoutP5',
      },
    ];
  });
  const options7 = computed(() => {
    return [
      {
        label: t('er.config.propsPanel.layout.options[0]'),
        value: 'block',
      },
      {
        label: t('er.config.propsPanel.layout.options[1]'),
        value: 'inline',
      },
    ];
  });
  const options8 = computed(() => {
    return [
      {
        label: t('er.config.propsPanel.region.options[0]'),
        value: 1,
      },
      {
        label: t('er.config.propsPanel.region.options[1]'),
        value: 2,
      },
      {
        label: t('er.config.propsPanel.region.options[2]'),
        value: 3,
      },
    ];
  });
  const options9 = computed(() => {
    return [
      {
        icon: 'numberButtonP2',
        value: false,
      },
      {
        icon: 'numberButtonP1',
        value: true,
      },
    ];
  });
  const options10 = computed(() => {
    return [
      {
        icon: 'dividerLocationP1',
        value: 'left',
      },
      {
        icon: 'dividerLocationP2',
        value: 'center',
      },
      {
        icon: 'dividerLocationP3',
        value: 'right',
      },
    ];
  });
  // const typeProps = computed(() => {
  //   return utils.bindProps(target.value, true)
  // })
  const typeProps = hooks.useProps(state, target, true, false, (type, props) => {
    switch (type) {
      case 'time':
      case 'cascader':
      case 'number':
      case 'date':
      case 'rate':
      case 'switch':
      case 'slider':
        delete props.disabled;
        break;
    }
  });
  const checkLogicData = () => {
    if (utils.checkIdExistInLogic(target.value.id, state.logic)) {
      ElMessage({
        showClose: true,
        duration: 4000,
        message: t('er.logic.logicSuggests'),
        type: 'warning',
      });
      utils.removeLogicDataByid(target.value.id, state.logic);
    }
  };
  const handleChange0 = (value) => {
    checkLogicData();
    if (/^(dates|datarange)$/.test(value)) {
      target.value.options.defaultValue = [];
    } else {
      target.value.options.defaultValue = '';
    }
    if (!options0.value.includes(value)) {
      target.value.options.format = options0.value[0].value;
    }
  };
  const handleChange1 = () => {
    checkLogicData();
    target.value.options.defaultValue = '';
  };
  const handleMultipleChange = (value) => {
    checkLogicData();
    if (value) {
      target.value.options.defaultValue = [];
    } else {
      target.value.options.defaultValue = '';
    }
  };
  const handleAction = (type, value) => {
    switch (type) {
      case 1:
        if (state.mode === 'config') {
          unref(dataRef)
            .getData()
            .then(({ data }) => {
              dialogVisible.value = false;
            });
          return false;
        }
        if (checkTypeBySelected(['cascader'])) {
          unref(dataRef)
            .getData()
            .then(({ data }) => {
              state.data[target.value.options.dataKey].list = data;
              dialogVisible.value = false;
            });
        } else {
          unref(dataRef)
            .getData()
            .then(({ data, defaultValue }) => {
              // {[key]: data}
              let _config = state.data[target.value.options.dataKey];
              if (!_config) {
                _config = state.data[target.value.options.dataKey] = { list: [] };
              }
              _config.list = data;
              target.value.options.defaultValue = defaultValue;
              dialogVisible.value = false;
            });
        }
        break;
      case 2:
        dialogVisible.value = false;
        break;
    }
  };
  const handleTypeListener = ({ property, data }) => {
    switch (property) {
      case 'width':
        // 仅求值简单四则运算算式，禁止 eval / 任意代码执行（见 utils/arithmetic.js）
        const ratio = evalArithmetic(data.value);
        if (!Number.isFinite(ratio)) {
          ElMessage.warning(bt('bpm.k0482'));
          return;
        }
        const val = Number((ratio * 100).toFixed(2));
        utils.syncWidthByPlatform(target.value, state.platform, false, val);
        break;
      case 'type':
        target.value.options.type = data.value;
        break;
      case 'tabPosition':
        target.value.options.tabPosition = data.value;
        break;
      case 'justify':
        target.value.options.justify = data.value;
        break;
      case 'displayStyle':
        target.value.options.displayStyle = data.value;
        break;
      case 'selectType':
        target.value.options.selectType = data.value;
        target.value.options.defaultValue = '';
        break;
      case 'controlsPosition':
        target.value.options.controlsPosition = data.value;
        break;
      case 'contentPosition':
        target.value.options.contentPosition = data.value;
        break;
    }
  };
  onMounted(() => {
    titleRef.value && titleRef.value.focus();
  });
  const keyInputOld = ref('');
  const keyPlaceholder = '如：leaveDays';
  /** 字段标识格式：字母开头，字母 / 数字 / 下划线 */
  const FIELD_KEY_PATTERN = /^[A-Za-z][A-Za-z0-9_]*$/;
  const copyFieldKey = async () => {
    try {
      await navigator.clipboard.writeText(String(target.value?.key ?? ''));
      ElMessage.success(bt('bpm.k0518'));
    } catch {
      ElMessage.warning(bt('bpm.k0592'));
    }
  };
  const fieldReferences = computed(() => {
    const cur = target.value;
    if (!cur || !ER?.getFieldReferences) return [];
    return ER.getFieldReferences(cur);
  });
  /** 当前 key 与画布其它字段冲突时的实时提示 */
  const keyDuplicateHint = computed(() => {
    const cur = target.value;
    const k = String(cur?.key ?? '').trim();
    if (!k) return '';
    const info = checkKeyDuplicate(k);
    return info ? `⚠ 字段标识重复：${info}` : '';
  });
  const onKeyFocus = () => {
    keyInputOld.value = target.value?.key ?? '';
  };
  /** 全画布（含明细/子表单子字段）查重：不允许与其它字段共用 key */
  const checkKeyDuplicate = (candidateKey) => {
    const dup = findFieldKeyDuplicates(ER?.state || {});
    const list = dup.get(String(candidateKey).trim());
    if (!list) return null;
    const others = list.filter((f) => f.id !== target.value?.id);
    if (!others.length) return null;
    return others.map((f) => `「${f.label || f.type}」(key: ${f.key})`).join('、');
  };
  const applyGeneratedKey = () => {
    const cur = target.value;
    if (!cur) return;
    const oldKey = keyInputOld.value || cur.key || '';
    const newKey = `${cur.type}_${String(nanoid()).replace(/[^a-zA-Z0-9]/g, '').slice(0, 8).toLowerCase()}`;
    cur.key = newKey;
    const refs = ER?.getFieldReferences ? ER.getFieldReferences(cur, oldKey) : [];
    if (!refs.length) {
      ElMessage.success(`已生成字段标识：${newKey}`);
      return;
    }
    ElMessageBox.confirm(
      `字段标识已由「${oldKey}」重置为「${newKey}」，检测到以下引用：\n${refs.join('\n')}\n\n是否同步更新这些引用为新标识？`,
      '字段引用同步',
      {
        type: 'warning',
        confirmButtonText: bt('bpm.k0329'),
        cancelButtonText: bt('bpm.k1359'),
        distinguishCancelAndClose: true,
      }
    )
      .then(() => {
        const count = ER?.renameFieldReferences ? ER.renameFieldReferences(oldKey, newKey) : 0;
        ElMessage.success(`已生成字段标识：${newKey}，并同步更新 ${count} 处引用`);
      })
      .catch((action) => {
        if (action !== 'close') cur.key = oldKey;
      });
    keyInputOld.value = newKey;
  };
  const onKeyBlur = () => {
    const cur = target.value;
    if (!cur) return;
    const oldKey = keyInputOld.value;
    const newKey = cur.key;
    if (oldKey === newKey) return;
    if (!newKey || !String(newKey).trim()) {
      cur.key = oldKey;
      ElMessage.warning(bt('bpm.k0435'));
      return;
    }
    // 统一按编码规则校验，并自动去除首尾空格
    const normalized = String(newKey).trim();
    const err = validateCodeFormat(normalized) || (!FIELD_KEY_PATTERN.test(normalized) ? '字段标识只能使用字母、数字和下划线' : '');
    if (err) {
      cur.key = oldKey;
      ElMessage.warning(`字段标识${err}`);
      return;
    }
    cur.key = normalized;
    const dupInfo = checkKeyDuplicate(normalized);
    if (dupInfo) {
      cur.key = oldKey;
      ElMessage.warning(`字段标识「${normalized}」与画布中其它字段重复：${dupInfo}，请换一个`);
      return;
    }
    const refs = ER?.getFieldReferences ? ER.getFieldReferences(cur, oldKey) : [];
    if (!refs.length) return;
    ElMessageBox.confirm(
      `字段标识已由「${oldKey}」修改为「${newKey}」，检测到以下引用：\n${refs.join('\n')}\n\n是否同步更新这些引用为新标识？`,
      '字段引用同步',
      {
        type: 'warning',
        confirmButtonText: bt('bpm.k0329'),
        cancelButtonText: bt('bpm.k1359'),
        distinguishCancelAndClose: true,
      }
    )
      .then(() => {
        const count = ER?.renameFieldReferences ? ER.renameFieldReferences(oldKey, newKey) : 0;
        ElMessage.success(`已同步更新 ${count} 处引用`);
      })
      .catch(() => {
        cur.key = oldKey;
      });
  };
  const onValidateFormatChange = (val) => {
    const cur = target.value;
    if (!cur || !cur.options) return;
    if (val !== 'regex') {
      delete cur.options.validatePattern;
    }
  };
</script>
<template>
  <div :class="ns.b()">
    <!--    <el-form-item label="唯一标识" prop="id">-->
    <!--      <el-tag type="warning">-->
    <!--        {{target.id}}-->
    <!--      </el-tag>-->
    <!--    </el-form-item>-->
    <!-- 字段标识 -->
    <el-form-item v-if="isSelectField" v-bind="utils.addTestId('configPanel:id')" prop="key">
      <template #label>
        <span class="inline-flex items-center gap-1">
          <span>{{ t('er.config.propsPanel.id') }}</span>
          <el-tooltip :content="CODE_FIELD_HELP.fieldKey" placement="top" :max-width="320">
            <el-icon class="cursor-help text-[14px] text-slate-400 hover:text-indigo-500"><QuestionFilled /></el-icon>
          </el-tooltip>
        </span>
      </template>
      <div class="w-full">
        <el-input
          v-model="target.key"
          :placeholder="keyPlaceholder"
          @focus="onKeyFocus"
          @blur="onKeyBlur"
        >
          <template #suffix>
            <el-tooltip :content="$t('bpm.k1430')" placement="top">
              <el-icon class="cursor-pointer text-slate-400 hover:text-indigo-500" @click="applyGeneratedKey"><MagicStick /></el-icon>
            </el-tooltip>
            <el-tooltip v-if="target.key" :content="$t('bpm.k0388')" placement="top">
              <el-icon class="cursor-pointer text-slate-400 hover:text-indigo-500" @click="copyFieldKey"><CopyDocument /></el-icon>
            </el-tooltip>
          </template>
        </el-input>
        <div class="mt-1 text-xs leading-5 text-slate-400">
          {{ $t('bpm.k0548') }}
        </div>
        <div v-if="fieldReferences.length" class="text-xs leading-5 text-orange-500">
          被引用：{{ fieldReferences.join('；') }}
        </div>
        <div v-if="keyDuplicateHint" class="text-xs leading-5 text-red-500">
          {{ keyDuplicateHint }}
        </div>
      </div>
    </el-form-item>
    <!-- 标题 -->
    <PanelsConfigComponentsCollapseComponent
      v-if="isSelectField"
      :label="t('er.config.propsPanel.title')"
      operation-key="options"
      field="isShowLabel"
      v-bind="utils.addTestId('propsPanel:title')"
    >
      <template #content>
        <div :class="[ns.e('collapseWrap'), ns.e('collapseWrap-left')]">
          <el-row justify="space-between" align="middle">
            <el-col :span="isSelectSubform ? 24 : isPc ? 11 : 24">
              <el-form-item v-bind="utils.addTestId('configPanel:title')">
                <template #label>
                  <Icon icon="title" />
                </template>
                <el-input ref="titleRef" v-model="target.label" clearable />
              </el-form-item>
            </el-col>
            <el-col v-if="isPc && !isSelectSubform" :span="12">
              <el-form-item v-bind="utils.addTestId('configPanel:titleWidth')">
                <template #label>
                  <Icon icon="dragWidth" />
                </template>
                <el-input-number v-model="target.options.labelWidth" controls-position="right" />
              </el-form-item>
            </el-col>
          </el-row>
        </div>
      </template>
    </PanelsConfigComponentsCollapseComponent>
    <!-- 默认内容填充 -->
    <PanelsConfigComponentsTypeComponent
      v-if="
        checkTypeBySelected(['subform'], 'defaultValue')
          ? target.list[0].length
          : checkTypeBySelected(
              ['input', 'textarea', 'time', 'date', 'number', 'rate', 'color', 'switch', 'slider', 'button', 'divider', 'cascader', 'selectDepart', 'region'],
              'defaultValue'
            ) ||
            ([2, 3].indexOf(target.options.renderType) > -1 && target.type === 'select')
      "
      :label="t('er.config.propsPanel.defaultContent')"
      :layout-type="0"
    >
      <template v-if="checkTypeBySelected(['cascader', 'selectDepart', 'region'], 'defaultValue')">
        <el-cascader
          v-model="target.options.defaultValue"
          :class="[utils.addTestId('configPanel-defaultValue', 'id')]"
          v-bind="typeProps"
          clearable
          style="width: 100%"
        />
      </template>
      <template v-else-if="checkTypeBySelected(['textarea'], 'defaultValue')">
        <el-input v-model="target.options.defaultValue" type="textarea" rows="4" v-bind="utils.addTestId('configPanel:defaultValue')" />
      </template>
      <template v-else-if="checkTypeBySelected(['input', 'divider'], 'defaultValue')">
        <el-input v-model="target.options.defaultValue" clearable v-bind="utils.addTestId('configPanel:defaultValue')" />
      </template>
      <template v-else-if="checkTypeBySelected(['number'], 'defaultValue')">
        <el-input-number v-bind="_.merge(typeProps, utils.addTestId('configPanel:defaultValue'))" v-model="target.options.defaultValue" style="width: 100%" />
      </template>
      <template v-else-if="checkTypeBySelected(['time'], 'defaultValue')">
        <el-time-picker v-bind="typeProps" v-model="target.options.defaultValue" style="width: 100%" clearable />
      </template>
      <template v-else-if="checkTypeBySelected(['date'], 'defaultValue')">
        <el-date-picker
          v-bind="typeProps"
          v-model="target.options.defaultValue"
          :class="[utils.addTestId('configPanel-defaultValue', 'id')]"
          style="width: 100%"
          clearable
        />
      </template>
      <template v-else-if="checkTypeBySelected(['rate'], 'defaultValue')">
        <el-rate v-bind="_.merge(typeProps, utils.addTestId('configPanel:defaultValue'))" v-model="target.options.defaultValue" />
        <el-button v-if="target.options.defaultValue > 0" link @click="target.options.defaultValue = 0">{{ t('er.public.clear') }}</el-button>
      </template>
      <template v-else-if="checkTypeBySelected(['switch'], 'defaultValue')">
        <el-switch v-bind="_.merge(typeProps, utils.addTestId('configPanel:defaultValue'))" v-model="target.options.defaultValue" />
      </template>
      <template v-else-if="checkTypeBySelected(['slider'], 'defaultValue')">
        <el-slider v-bind="_.merge(typeProps, utils.addTestId('configPanel:defaultValue'))" v-model="target.options.defaultValue" style="padding: 0 14px" />
      </template>
      <template v-else-if="checkTypeBySelected(['subform'], 'defaultValue')">
        <PanelsConfigComponentsSubformDefaultValue />
      </template>
      <template v-else-if="checkTypeBySelected(['select', 'selectDict'], 'defaultValue') && [2, 3, 4].indexOf(target.options.renderType) > -1">
        <el-select v-model="target.options.defaultValue" :class="[utils.addTestId('configPanel-defaultValue', 'id')]" v-bind="typeProps">
          <el-option v-for="item in typeProps.options" :key="item.value" :label="item.label" :value="item.value" />
        </el-select>
      </template>
    </PanelsConfigComponentsTypeComponent>
    <!-- 数据录入 -->
    <PanelsConfigComponentsTypeComponent
      v-if="
        checkTypeBySelected(['radio', 'checkbox'], 'dataEntry') ||
        (target.type === 'select' && target.options.renderType !== 2) ||
        (target.type === 'cascader' && target.options.renderType === 1)
      "
      :label="t('er.public.Data')"
      :layout-type="0"
    >
      <el-button style="width: 100%" type="primary" v-bind="utils.addTestId('configPanel:dataEntry')" @click="dialogVisible = true">
        {{ t('er.public.dataEntry') }}
      </el-button>
    </PanelsConfigComponentsTypeComponent>
    <!-- rate 配置星星数量 -->
    <PanelsConfigComponentsTypeComponent v-if="checkTypeBySelected(['rate'], 'star')" :label="t('er.config.propsPanel.star')" :layout-type="0">
      <el-input-number v-bind="utils.addTestId('configPanel:star')" v-model="target.options.max" :min="1" controls-position="right" />
    </PanelsConfigComponentsTypeComponent>
    <!-- placeholder -->
    <PanelsConfigComponentsTypeComponent
      v-if="checkTypeBySelected(['input', 'textarea', 'select', 'selectDict', 'selectDepart', 'cascader', 'time', 'date', 'html', 'region'], 'placeholder')"
      :layout-type="0"
      :label="t('er.config.propsPanel.placeholder')"
    >
      <el-input
        v-if="checkTypeBySelected(['input', 'select', 'selectDict', 'selectDepart', 'cascader', 'time', 'date', 'html', 'region'], 'placeholder')"
        v-model="target.options.placeholder"
        clearable
        v-bind="utils.addTestId('configPanel:placeholder')"
      />
      <el-input
        v-else-if="checkTypeBySelected(['textarea'], 'placeholder')"
        v-model="target.options.placeholder"
        type="textarea"
        clearable
        v-bind="utils.addTestId('configPanel:placeholder')"
      />
    </PanelsConfigComponentsTypeComponent>
    <!-- selectDict类型 选择字典类型 -->
    <PanelsConfigComponentsTypeComponent
      v-if="checkTypeBySelected(['selectDict'], 'dictCode')"
      :layout-type="0"
      :label="t('er.config.propsPanel.dictCode')"
      prop="dictCode"
    >
      <el-select v-model="target.options.dictCode" filterable clearable :placeholder="$t('bpm.k1266')" style="width: 100%" v-bind="utils.addTestId('configPanel:dictCode')">
        <el-option v-for="item in ER.dictParentList.value" :key="item.value" :label="item.label" :value="item.value" />
      </el-select>
    </PanelsConfigComponentsTypeComponent>
    <!-- formula 公式计算配置 -->
    <PanelsConfigComponentsTypeComponent v-if="target.type === 'formula'" :layout-type="0" :label="$t('bpm.k1155')">
      <el-input
        v-model="target.options.expression"
        type="textarea"
        :rows="3"
        :placeholder="$t('bpm.k0729')"
      />
      <div class="mt-2 flex flex-wrap gap-1.5">
        <el-tag
          v-for="f in (ER.state.fields || []).filter((i) => ['number', 'formula', 'input', 'date'].includes(i.type) && i.id !== target.id)"
          :key="f.id"
          size="small"
          effect="plain"
          class="cursor-pointer"
          @click="target.options.expression = (target.options.expression || '') + (f.type === 'date' ? `DAYS({${f.key || f.id}})` : `{${f.key || f.id}}`)"
        >
          + {{ f.label }}{{ f.type === 'date' ? ' (天数)' : '' }}
        </el-tag>
      </div>
    </PanelsConfigComponentsTypeComponent>
    <PanelsConfigComponentsTypeComponent v-if="target.type === 'formula'" :layout-type="0" :label="$t('bpm.k0496')">
      <div class="flex w-full gap-2">
        <el-input-number v-model="target.options.precision" :min="0" :max="6" controls-position="right" style="width: 110px" />
        <el-input v-model="target.options.unit" :placeholder="$t('bpm.k0257')" class="flex-1" />
      </div>
    </PanelsConfigComponentsTypeComponent>
    <!-- moneyCapital 金额大写配置 -->
    <PanelsConfigComponentsTypeComponent v-if="target.type === 'moneyCapital'" :layout-type="0" :label="$t('bpm.k0191')">
      <el-select v-model="target.options.sourceField" filterable clearable :placeholder="$t('bpm.k1300')" style="width: 100%">
        <el-option
          v-for="f in (ER.state.fields || []).filter((i) => ['number', 'formula', 'input', 'date'].includes(i.type) && i.id !== target.id)"
          :key="f.id"
          :label="f.label"
          :value="f.key || f.id"
        />
      </el-select>
    </PanelsConfigComponentsTypeComponent>
    <!-- systemField 系统信息类型 -->
    <PanelsConfigComponentsTypeComponent v-if="target.type === 'systemField'" :layout-type="0" :label="$t('bpm.k1043')">
      <div class="flex w-full flex-col gap-2">
        <el-select v-model="target.options.sysType" style="width: 100%">
          <el-option :label="$t('bpm.k0274')" value="userName" />
          <el-option :label="$t('bpm.k0279')" value="deptName" />
          <el-option label="当前人岗位" value="postName" />
          <el-option label="当前人手机号" value="mobile" />
          <el-option :label="$t('bpm.k0585')" value="currentDate" />
          <el-option :label="$t('bpm.k0587')" value="currentDateTime" />
        </el-select>
        <el-radio-group v-model="target.options.renderMode" size="small">
          <el-radio-button value="input">输入框</el-radio-button>
          <el-radio-button value="text">纯文本(公文)</el-radio-button>
        </el-radio-group>
      </div>
    </PanelsConfigComponentsTypeComponent>
    <!-- staticText 静态标签配置 -->
    <PanelsConfigComponentsTypeComponent v-if="target.type === 'staticText'" :layout-type="0" label="静态标签内容">
      <div class="flex w-full flex-col gap-2">
        <el-input v-model="target.options.text" placeholder="请输入标签文本" />
        <div class="flex items-center gap-2">
          <el-checkbox v-model="target.options.bold" label="加粗" />
          <el-input-number v-model="target.options.fontSize" :min="12" :max="24" size="small" style="width: 100px" />
          <el-color-picker v-model="target.options.color" size="small" />
        </div>
        <el-radio-group v-model="target.options.align" size="small">
          <el-radio-button value="left">居左</el-radio-button>
          <el-radio-button value="center">居中</el-radio-button>
          <el-radio-button value="right">居右</el-radio-button>
        </el-radio-group>
      </div>
    </PanelsConfigComponentsTypeComponent>
    <!-- date 工作日历联动开关 -->
    <PanelsConfigComponentsTypeComponent v-if="target.type === 'date'" :layout-type="0" label="工作日历联动">
      <div class="flex w-full items-center justify-between">
        <span class="text-xs text-slate-500">标注法定节假日(休)与调休补班(班)</span>
        <el-switch v-model="target.options.linkWorkCalendar" />
      </div>
    </PanelsConfigComponentsTypeComponent>
    <!-- approvalOpinion 节点审批意见配置 -->
    <PanelsConfigComponentsTypeComponent v-if="target.type === 'approvalOpinion'" :layout-type="0" label="节点审批意见配置">
      <div class="flex w-full flex-col gap-2">
        <div class="flex items-center gap-1.5">
          <el-select
            v-model="target.options.bindNodeNames"
            multiple
            filterable
            allow-create
            default-first-option
            placeholder="选择或输入绑定节点名称（如：部门负责人）"
            class="flex-1"
          >
            <el-option
              v-for="item in flowNodeOptions"
              :key="item.nodeKey || item.nodeName"
              :label="item.nodeName"
              :value="item.nodeName"
            >
              <div class="flex items-center justify-between gap-2">
                <span>{{ item.nodeName }}</span>
                <span class="text-xs text-slate-400">{{ item.type === 2 ? '抄送' : '审批' }}</span>
              </div>
            </el-option>
          </el-select>
          <el-tooltip content="刷新同步流程设计器节点" placement="top">
            <el-button
              :icon="Refresh"
              :loading="refreshingFlowNodes"
              size="small"
              circle
              @click="refreshWorkflowNodes"
            />
          </el-tooltip>
        </div>
        <div v-if="missingBoundNodes.length" class="text-xs text-amber-500">
          未在当前流程中找到节点：{{ missingBoundNodes.join('、') }}，请核对或刷新同步
        </div>
        <div class="flex flex-wrap gap-2">
          <el-checkbox v-model="target.options.showOpinion" label="显示意见" />
          <el-checkbox v-model="target.options.showAttachments" label="显示附件" />
          <el-checkbox v-model="target.options.showSignature" label="优先签名图" />
        </div>
        <div class="flex items-center gap-2">
          <span class="shrink-0 text-xs text-slate-500">展示策略</span>
          <el-select v-model="target.options.displayStrategy" size="small" class="flex-1">
            <el-option label="仅最新一条" value="latest" />
            <el-option label="展示全部记录" value="all" />
          </el-select>
        </div>
        <div class="flex items-center gap-2">
          <span class="shrink-0 text-xs text-slate-500">对齐方式</span>
          <el-radio-group v-model="target.options.align" size="small">
            <el-radio-button value="left">左</el-radio-button>
            <el-radio-button value="center">中</el-radio-button>
            <el-radio-button value="right">右</el-radio-button>
          </el-radio-group>
        </div>
      </div>
    </PanelsConfigComponentsTypeComponent>
    <!-- subform 表格化配置 -->
    <PanelsConfigComponentsTypeComponent v-if="isSelectSubform" :layout-type="0" label="明细表样式与交互">
      <div class="flex w-full flex-col gap-2">
        <el-radio-group v-model="target.options.displayMode" size="small">
          <el-radio-button value="card">卡片流</el-radio-button>
          <el-radio-button value="table">公文网格表</el-radio-button>
        </el-radio-group>
        <div v-if="target.options.displayMode === 'table'" class="flex flex-wrap gap-2">
          <el-checkbox v-model="target.options.showSelection" label="复选框" />
          <el-checkbox v-model="target.options.showIndex" label="序号列" />
          <el-checkbox v-model="target.options.allowCopyRow" label="复制行" />
          <el-checkbox v-model="target.options.showPagination" label="分页条" />
        </div>
      </div>
    </PanelsConfigComponentsTypeComponent>
    <!-- 明细表列汇总开关 -->
    <PanelsConfigComponentsCheckboxComponent
      v-if="checkTypeBySelected(['number', 'formula'], 'enableSummary')"
      label="明细表列开启合计"
      field="enableSummary"
    />
    <!-- serialNo 流水号配置 -->
    <PanelsConfigComponentsTypeComponent v-if="target.type === 'serialNo'" :layout-type="0" :label="$t('bpm.k0235')">
      <div class="flex w-full gap-2">
        <el-input v-model="target.options.prefix" :placeholder="$t('bpm.k0236')" class="flex-1" />
        <el-input-number v-model="target.options.digits" :min="2" :max="8" controls-position="right" style="width: 110px" />
      </div>
    </PanelsConfigComponentsTypeComponent>
    <!-- relateProcess 关联审批单配置 -->
    <PanelsConfigComponentsTypeComponent v-if="target.type === 'relateProcess'" :layout-type="0" :label="$t('bpm.k0192')">
      <div class="flex w-full flex-col gap-2">
        <el-select v-model="target.options.relateScope" style="width: 100%">
          <el-option :label="$t('bpm.k0620')" value="myApplication" />
          <el-option :label="$t('bpm.k0623')" value="approved" />
        </el-select>
        <div class="flex items-center gap-3">
          <el-checkbox v-model="target.options.onlyPassed" :label="$t('bpm.k0105')" />
          <el-checkbox v-model="target.options.multiple" :label="$t('bpm.k0159')" />
        </div>
      </div>
    </PanelsConfigComponentsTypeComponent>
    <!-- signature 签名配置 笔画颜色  -->
    <PanelsConfigComponentsTypeComponent
      v-if="checkTypeBySelected(['signature'], 'brushColor')"
      :layout-type="0"
      :label="t('er.config.propsPanel.brushColor')"
      v-bind="utils.addTestId('configPanel:brushColor')"
    >
      <el-color-picker v-model="target.options.penColor" color-format="rgb" />
    </PanelsConfigComponentsTypeComponent>
    <!-- iframe 配置 高度  -->
    <PanelsConfigComponentsTypeComponent
      v-if="checkTypeBySelected(['iframe'], 'height')"
      :layout-type="0"
      :label="t('er.config.propsPanel.iframeHeight')"
      v-bind="utils.addTestId('configPanel:iframeHeight')"
    >
      <el-input-number v-model="target.options.height" controls-position="right" :min="40" :max="1000" />
    </PanelsConfigComponentsTypeComponent>
    <!-- iframe 配置 src  -->
    <PanelsConfigComponentsTypeComponent
      v-if="checkTypeBySelected(['iframe'], 'src')"
      :layout-type="0"
      :label="t('er.config.propsPanel.url')"
      v-bind="utils.addTestId('configPanel:src')"
    >
      <el-input v-model="target.options.src" :placeholder="$t('bpm.k1229')" />
    </PanelsConfigComponentsTypeComponent>
    <!-- 时间类型 格式显示  -->
    <PanelsConfigComponentsTypeComponent v-if="checkTypeBySelected(['time', 'date'], 'format')" :layout-type="0" :label="t('er.config.propsPanel.format')">
      <el-select v-model="target.options.format" style="width: 100%" v-bind="utils.addTestId('configPanel:format')">
        <el-option v-for="item in options0" :key="item.value" :label="item.label" :value="item.value" />
      </el-select>
    </PanelsConfigComponentsTypeComponent>
    <!-- el-date-picker 时间类型 日期类型  -->
    <PanelsConfigComponentsTypeComponent v-if="checkTypeBySelected(['date'], 'dateType')" :layout-type="0" :label="t('er.config.propsPanel.dateType')">
      <el-select v-model="target.options.type" style="width: 100%" v-bind="utils.addTestId('configPanel:dateType')" @change="handleChange0">
        <el-option v-for="item in options" :key="item.value" :label="item.label" :value="item.value" />
      </el-select>
    </PanelsConfigComponentsTypeComponent>
    <!-- 'radio', 'checkbox' 布局方式  -->
    <PanelsConfigComponentsTypeComponent
      v-if="checkTypeBySelected(['radio', 'checkbox'], 'displayStyle')"
      property="displayStyle"
      :label="t('er.config.propsPanel.layout.label')"
      :val="target.options.displayStyle"
      :nodes="options7"
      :layout-type="2"
      v-bind="utils.addTestId('configPanel:displayStyle')"
      @listener="handleTypeListener"
    />
    <!-- divider 文案位置  -->
    <PanelsConfigComponentsTypeComponent
      v-if="checkTypeBySelected(['divider'], 'contentPosition')"
      :label="t('er.config.propsPanel.contentPosition.label')"
      property="contentPosition"
      :height="50"
      :font-size="80"
      :nodes="options10"
      :val="target.options.contentPosition"
      v-bind="utils.addTestId('configPanel:contentPosition')"
      @listener="handleTypeListener"
    />
    <!--textarea rows 高度设置  -->
    <PanelsConfigComponentsTypeComponent
      v-if="checkTypeBySelected(['textarea'], 'textareaHeight')"
      :layout-type="0"
      :label="t('er.config.propsPanel.textareaHeight')"
    >
      <el-slider v-model="target.options.rows" :max="10" show-input v-bind="utils.addTestId('configPanel:textareaHeight')" />
    </PanelsConfigComponentsTypeComponent>
    <!--textarea rows 高度设置  -->
    <div v-if="checkTypeBySelected(['uploadfile'], 'uploadfile')">
      <el-form-item :label="t('er.config.propsPanel.uploadfile.fileType')" v-bind="utils.addTestId('configPanel:accept')">
        <el-input v-model="target.options.accept" :placeholder="$t('bpm.k1340')" />
      </el-form-item>
      <el-row :gutter="8">
        <el-col :span="12">
          <el-form-item :label="t('er.config.propsPanel.uploadfile.uploadLimit')" v-bind="utils.addTestId('configPanel:uploadLimit')">
            <el-input-number v-model="target.options.limit" style="width: 100%" :min="1" controls-position="right" />
          </el-form-item>
        </el-col>
        <el-col :span="12">
          <el-form-item :label="`${t('er.config.propsPanel.uploadfile.fileSize')}(MB)`" v-bind="utils.addTestId('configPanel:fileSize')">
            <el-input-number v-model="target.options.size" style="width: 100%" controls-position="right" :min="1" />
          </el-form-item>
        </el-col>
      </el-row>
    </div>
    <el-row v-if="checkTypeBySelected(['input'], 'affix') && target.options.renderType === 1 && isPc" :gutter="8">
      <el-col :span="12">
        <el-form-item :label="t('er.config.propsPanel.prepend')" v-bind="utils.addTestId('configPanel:prepend')">
          <el-input v-model="target.options.prepend" style="width: 100%" />
        </el-form-item>
      </el-col>
      <el-col :span="12">
        <el-form-item :label="t('er.config.propsPanel.append')" v-bind="utils.addTestId('configPanel:append')">
          <el-input v-model="target.options.append" style="width: 100%" />
        </el-form-item>
      </el-col>
    </el-row>
    <el-row v-if="checkTypeBySelected(['number', 'slider'], 'step')" :gutter="8">
      <el-col :span="type !== 'slider' ? 12 : 24">
        <el-form-item :label="t('er.config.propsPanel.step')" v-bind="utils.addTestId('configPanel:step')">
          <el-input-number v-model="target.options.step" :min="0" style="width: 100%" controls-position="right" />
        </el-form-item>
      </el-col>
      <el-col :span="12">
        <el-form-item v-if="type !== 'slider'" :label="t('er.config.propsPanel.precision')" v-bind="utils.addTestId('configPanel:precision')">
          <el-input-number v-model="target.options.precision" :min="0" controls-position="right" />
        </el-form-item>
      </el-col>
    </el-row>
    <el-row v-if="checkTypeBySelected(['slider'], 'sliderCount')" :gutter="8" v-bind="utils.addTestId('configPanel:sliderCount')">
      <el-col :span="12">
        <el-form-item :label="t('er.public.max')">
          <el-input-number v-model="target.options.max" controls-position="right" />
        </el-form-item>
      </el-col>
      <el-col :span="12">
        <el-form-item :label="t('er.public.min')">
          <el-input-number v-model="target.options.min" controls-position="right" />
        </el-form-item>
      </el-col>
    </el-row>
    <PanelsConfigComponentsTypeComponent
      v-if="checkTypeBySelected(['region'], 'regionType')"
      :label="t('er.config.propsPanel.region.label')"
      :layout-type="0"
      v-bind="utils.addTestId('configPanel:regionType')"
    >
      <el-select v-model="target.options.selectType" @change="handleChange1">
        <el-option v-for="item in options8" :key="item.value" :label="item.label" :value="item.value" />
      </el-select>
    </PanelsConfigComponentsTypeComponent>
    <PanelsConfigComponentsTypeComponent
      v-if="utils.checkIslineChildren(target) && target.context.parent.columns.length !== 4 && !(ER.props.layoutType === 1 && !isPc)"
      property="width"
      :label="t('er.public.width')"
      :height="40"
      :font-size="28"
      :nodes="options1"
      v-bind="utils.addTestId('configPanel:width')"
      @listener="handleTypeListener"
    />
    <PanelsConfigComponentsCheckboxComponent
      v-if="checkTypeBySelected(['input', 'textarea'], 'isShowTrim')"
      :label="t('er.config.propsPanel.trim')"
      field="isShowTrim"
      v-bind="utils.addTestId('configPanel:isShowTrim')"
    />
    <PanelsConfigComponentsCheckboxComponent
      v-if="
        (checkTypeBySelected(['input'], 'wordLimit') && target.options.renderType === 1) ||
        checkTypeBySelected(['textarea', 'number', 'selectUser', 'selectRole'], 'wordLimit')
      "
      :label="t('er.config.propsPanel.wordLimit')"
      field="isShowWordLimit"
      v-bind="utils.addTestId('configPanel:wordLimit')"
    >
      <el-row align="middle" :gutter="8">
        <el-col :span="11">
          <el-form-item :label="t('er.public.min')">
            <el-input-number
              v-model="target.options.min"
              controls-position="right"
              :max="target.options.max === null || target.options.max === undefined ? undefined : target.options.max - 1"
            />
          </el-form-item>
        </el-col>
        <el-col :span="2">~</el-col>
        <el-col :span="11">
          <el-form-item :label="t('er.public.max')">
            <el-input-number v-model="target.options.max" :min="target.options.min + 1" controls-position="right" :step="10" />
          </el-form-item>
        </el-col>
      </el-row>
    </PanelsConfigComponentsCheckboxComponent>
    <PanelsConfigComponentsCheckboxComponent
      v-if="checkTypeBySelected(['date'], 'dateRange')"
      :label="t('er.config.propsPanel.dateRange')"
      field="isShowWordLimit"
      v-bind="utils.addTestId('configPanel:dateRange')"
    >
      <PanelsConfigComponentsLimitComponent />
    </PanelsConfigComponentsCheckboxComponent>
    <PanelsConfigComponentsCheckboxComponent
      v-if="isSelectField && !checkTypeBySelected(['rate', 'switch', 'slider', 'divider'], 'required')"
      :label="t('er.validateMsg.required')"
      field="required"
      v-bind="utils.addTestId('configPanel:required')"
    />
    <!-- 格式校验增强：常用格式 + 自定义正则 + 自定义错误文案 -->
    <PanelsConfigComponentsTypeComponent
      v-if="isSelectField && !checkTypeBySelected(['rate', 'switch', 'slider', 'divider', 'uploadfile', 'signature', 'subform'], 'validateFormat')"
      :layout-type="0"
      :label="$t('bpm.k0858')"
    >
      <div class="flex w-full flex-col gap-2">
        <el-select
          v-model="target.options.validateFormat"
          clearable
          :placeholder="$t('bpm.k1277')"
          style="width: 100%"
          @change="onValidateFormatChange"
        >
          <el-option :label="$t('bpm.k0641')" value="phone" />
          <el-option :label="$t('bpm.k1417')" value="email" />
          <el-option :label="$t('bpm.k1328')" value="idCard" />
          <el-option :label="$t('bpm.k1076')" value="url" />
          <el-option :label="$t('bpm.k1049')" value="number" />
          <el-option :label="$t('bpm.k0086')" value="chinese" />
          <el-option :label="$t('bpm.k1101')" value="regex" />
        </el-select>
        <el-input
          v-if="target.options.validateFormat === 'regex'"
          v-model="target.options.validatePattern"
          clearable
          :placeholder="$t('bpm.k1243')"
        />
        <el-input
          v-if="target.options.validateFormat"
          v-model="target.options.validateMessage"
          clearable
          maxlength="100"
          :placeholder="$t('bpm.k1102')"
        />
      </div>
    </PanelsConfigComponentsTypeComponent>
    <PanelsConfigComponentsTypeComponent
      v-if="isSelectGrid"
      property="justify"
      :label="t('er.config.gridLayout.justify.label')"
      :height="40"
      :font-size="40"
      :val="target.options.justify"
      :nodes="options6"
      v-bind="utils.addTestId('configPanel:justify')"
      @listener="handleTypeListener"
    />
    <PanelsConfigComponentsDataComponent3 v-if="checkTypeBySelected(['collapse', 'tabs'], 'Data3')" v-bind="utils.addTestId('configPanel:dataEntry3')" />
    <PanelsConfigComponentsTypeComponent
      v-if="isSelectTabs"
      property="type"
      :label="t('er.config.tabsLayout.style.label')"
      :height="66"
      :font-size="70"
      :val="target.options.type"
      :nodes="options4"
      v-bind="utils.addTestId('configPanel:tabsType')"
      @listener="handleTypeListener"
    />
    <PanelsConfigComponentsTypeComponent
      v-if="isSelectTabs"
      property="tabPosition"
      :label="t('er.config.tabsLayout.tabPosition.label')"
      :height="40"
      :font-size="66"
      :val="target.options.tabPosition"
      :nodes="options5"
      v-bind="utils.addTestId('configPanel:tabPosition')"
      @listener="handleTypeListener"
    />
    <!--  <PanelsConfigComponentsTabsLayout-->
    <!--    v-if="isSelectTabs"-->
    <!--  />-->
    <PanelsConfigComponentsCollapseComponent
      v-if="checkTypeBySelected(['table', 'grid', 'col', 'collapse', 'collapseCol', 'tabs', 'tabsCol'], 'margin')"
      :label="t('er.public.margin')"
      operation-key="style"
      field="isShowMargin"
      v-bind="utils.addTestId('configPanel:margin')"
    >
      <template #content>
        <PanelsConfigComponentsAllsidesComponent field="margin" />
      </template>
    </PanelsConfigComponentsCollapseComponent>

    <PanelsConfigComponentsCollapseComponent
      v-if="checkTypeBySelected(['grid', 'col', 'collapse', 'collapseCol', 'tabs', 'tabsCol', 'td'], 'padding')"
      :label="t('er.public.padding')"
      operation-key="style"
      field="isShowPadding"
      v-bind="utils.addTestId('configPanel:padding')"
    >
      <template #content>
        <PanelsConfigComponentsAllsidesComponent field="padding" />
      </template>
    </PanelsConfigComponentsCollapseComponent>
    <PanelsConfigComponentsTypeComponent v-if="checkTypeBySelected(['td'], 'tdAlign')" :layout-type="0" label="单元格对齐">
      <div class="flex w-full flex-col gap-2">
        <el-radio-group v-model="target.style.textAlign" size="small">
          <el-radio-button value="left">居左</el-radio-button>
          <el-radio-button value="center">居中</el-radio-button>
          <el-radio-button value="right">居右</el-radio-button>
        </el-radio-group>
        <el-radio-group v-model="target.style.verticalAlign" size="small">
          <el-radio-button value="top">顶部</el-radio-button>
          <el-radio-button value="middle">垂直居中</el-radio-button>
          <el-radio-button value="bottom">底部</el-radio-button>
        </el-radio-group>
      </div>
    </PanelsConfigComponentsTypeComponent>
    <PanelsConfigComponentsCollapseComponent
      v-if="checkTypeBySelected(['grid', 'col', 'collapse', 'collapseCol', 'tabs', 'tabsCol', 'td', 'table'], 'background')"
      :label="t('er.public.background')"
      operation-key="style"
      field="isShowBackground"
      v-bind="utils.addTestId('configPanel:background')"
    >
      <template #subSelect>
        <div :class="[ns.e('collapseSubSelect')]">
          <el-dropdown
            @command="
              (command) => {
                bgStatus = command;
              }
            "
          >
            <span>
              {{ bgStatus ? t('er.public.image') : t('er.public.color')
              }}<el-icon class="el-icon--right">
                <svg viewBox="0 0 1024 1024" xmlns="http://www.w3.org/2000/svg" data-v-ea893728="">
                  <path
                    fill="currentColor"
                    d="M831.872 340.864 512 652.672 192.128 340.864a30.592 30.592 0 0 0-42.752 0 29.12 29.12 0 0 0 0 41.6L489.664 714.24a32 32 0 0 0 44.672 0l340.288-331.712a29.12 29.12 0 0 0 0-41.728 30.592 30.592 0 0 0-42.752 0z"
                  />
                </svg>
              </el-icon>
            </span>
            <template #dropdown>
              <el-dropdown-menu>
                <el-dropdown-item :command="0">{{ t('er.public.color') }}</el-dropdown-item>
                <el-dropdown-item :command="1">{{ t('er.public.image') }}</el-dropdown-item>
              </el-dropdown-menu>
            </template>
          </el-dropdown>
        </div>
      </template>
      <template #content>
        <PanelsConfigComponentsBackgroundComponent />
      </template>
    </PanelsConfigComponentsCollapseComponent>
    <!--  <PanelsConfigComponentsBackgroundComponent-->
    <!--    v-if="checkTypeBySelected(['grid', 'col', 'collapse', 'collapseCol', 'tabs', 'tabsCol', 'td', 'table'])"-->
    <!--  />-->
    <PanelsConfigComponentsCollapseComponent
      v-if="checkTypeBySelected(['grid', 'col', 'collapse', 'collapseCol', 'tabs', 'tabsCol', 'table'], 'borderLine')"
      :label="t('er.config.borderComponent.borderLine')"
      operation-key="style"
      field="isShowBorder"
      v-bind="utils.addTestId('configPanel:borderLine')"
    >
      <template v-if="!checkTypeBySelected(['table', 'borderLine'])" #subSelect>
        <div :class="[ns.e('collapseSubSelect')]">
          <el-dropdown @command="(command) => (target.style.border.style = command)">
            <span>
              {{ target.style.border && target.style.border.style
              }}<el-icon class="el-icon--right">
                <svg viewBox="0 0 1024 1024" xmlns="http://www.w3.org/2000/svg" data-v-ea893728="">
                  <path
                    fill="currentColor"
                    d="M831.872 340.864 512 652.672 192.128 340.864a30.592 30.592 0 0 0-42.752 0 29.12 29.12 0 0 0 0 41.6L489.664 714.24a32 32 0 0 0 44.672 0l340.288-331.712a29.12 29.12 0 0 0 0-41.728 30.592 30.592 0 0 0-42.752 0z"
                  />
                </svg>
              </el-icon>
            </span>
            <template #dropdown>
              <el-dropdown-menu>
                <el-dropdown-item v-for="item in options2" :key="item" :command="item">{{ item }}</el-dropdown-item>
              </el-dropdown-menu>
            </template>
          </el-dropdown>
        </div>
      </template>
      <template #content>
        <div :class="[ns.e('collapseWrap'), ns.e('collapseWrap-left')]">
          <PanelsConfigComponentsBorderComponent />
        </div>
      </template>
    </PanelsConfigComponentsCollapseComponent>
    <PanelsConfigComponentsCheckboxComponent
      v-if="isSelectCollapse"
      :label="t('er.config.propsPanel.accordion')"
      field="accordion"
      v-bind="utils.addTestId('configPanel:accordion')"
    />
    <template v-if="isSelectField && !checkTypeBySelected(['divider'])">
      <PanelsConfigComponentsCheckboxComponent :label="t('er.public.disabled')" field="disabled" v-bind="utils.addTestId('configPanel:disabled')"/>
      <PanelsConfigComponentsCheckboxComponent
        v-if="checkTypeBySelected(['input'], 'showPassword') && target.options.renderType === 1"
        :label="t('er.config.propsPanel.showPassword')"
        field="showPassword"
      />
      <PanelsConfigComponentsCheckboxComponent
        v-if="checkTypeBySelected(['select', 'selectDict', 'selectDepart', 'cascader', 'uploadfile'], 'multiple')"
        :label="t('er.config.propsPanel.multiple')"
        field="multiple"
        v-bind="utils.addTestId('configPanel:multiple')"
        @change="handleMultipleChange"
      />
      <PanelsConfigComponentsCheckboxComponent
        v-if="checkTypeBySelected(['select', 'selectDict', 'selectDepart', 'cascader', 'transfer', 'region'], 'filterable')"
        :label="t('er.config.propsPanel.filterable')"
        field="filterable"
        v-bind="utils.addTestId('configPanel:filterable')"
      />
      <PanelsConfigComponentsCheckboxComponent
        v-if="isPc && checkTypeBySelected(['number'], 'controls')"
        :label="t('er.config.propsPanel.numberControls.label')"
        field="controls"
        v-bind="utils.addTestId('configPanel:controls')"
      >
        <PanelsConfigComponentsTypeComponent
          property="controlsPosition"
          :height="30"
          :font-size="50"
          :nodes="options9"
          :val="target.options.controlsPosition"
          @listener="handleTypeListener"
        />
      </PanelsConfigComponentsCheckboxComponent>
      <PanelsConfigComponentsCheckboxComponent
        v-if="checkTypeBySelected(['rate'], 'allowHalf')"
        :label="t('er.config.propsPanel.allowHalf')"
        field="allowHalf"
        v-bind="utils.addTestId('configPanel:allowHalf')"
      />
      <PanelsConfigComponentsCheckboxComponent v-if="checkTypeBySelected(['color'], 'alpha')" :label="t('er.config.propsPanel.alpha')" field="showAlpha"/>
      <PanelsConfigComponentsCheckboxComponent
        v-if="checkTypeBySelected(['cascader', 'selectDepart'], 'anyNode')"
        :label="t('er.config.propsPanel.anyNode')"
        field="checkStrictly"
        v-bind="utils.addTestId('configPanel:anyNode')"
        @change="checkLogicData"
      />
      <PanelsConfigComponentsCheckboxComponent
        v-if="checkTypeBySelected(['input', 'select', 'selectDict', 'time', 'date', 'cascader', 'selectDepart', 'region'], 'clearable')"
        :label="t('er.config.propsPanel.clearable')"
        field="clearable"
        v-bind="utils.addTestId('configPanel:clearable')"
      />
    </template>
  </div>
  <el-dialog
    v-model="dialogVisible"
    :title="t('er.public.dataEntry')"
    :destroy-on-close="true"
    :close-on-click-modal="false"
    :close-on-press-escape="false"
    append-to-body
    width="80%"
    draggable
  >
    <PanelsConfigComponentsDataComponent2 v-if="checkTypeBySelected(['cascader'], 'data2')" ref="dataRef"/>
    <PanelsConfigComponentsDataComponent1 v-else ref="dataRef"/>
    <template #footer>
      <span class="dialog-footer">
        <el-button @click="handleAction(2)">
          {{ t('er.public.cancel') }}
        </el-button>
        <el-button type="primary" @click="handleAction(1)">
          {{ t('er.public.confirm') }}
        </el-button>
      </span>
    </template>
  </el-dialog>
</template>
