<script>
  import { ClickOutside as vClickOutside, ElMessage, ElMessageBox } from 'element-plus';
  import { defineProps, ref, reactive, computed, provide, getCurrentInstance, nextTick, onMounted, onBeforeUnmount, watch } from 'vue';
  import FieldsPanel from '@/components/flowComponents/packages/formEditor/components/Panels/Fields';
  import CanvesPanel from '@/components/flowComponents/packages/formEditor/components/Panels/Canves';
  import ConfigPanel from '@/components/flowComponents/packages/formEditor/components/Panels/Config/index.vue';
  import StructTreePanel from '@/components/flowComponents/packages/formEditor/components/Panels/StructTree.vue';
  import DeviceSwitch from '@/components/flowComponents/packages/formEditor/components/DeviceSwitch.vue';
  import erFormPreview from './preview.vue';
  import Icon from '@/components/flowComponents/packages/icon/index.vue';
  import hooks from '@/components/flowComponents/packages/hooks';
  import utils from '@/components/flowComponents/packages/utils';
  import { collectFieldReferences, renameFieldKeyReferences, collectAllFields, findFieldKeyDuplicates } from '@/components/flowComponents/packages/utils/fieldRefs.js';
  import _ from 'lodash-es';
  import defaultProps from './defaultProps';
  import generatorData from './generatorData';

  export default {
    name: 'EverrightFormEditor',
  };
</script>
<script setup>
  import { useAppStore } from '@/store/modules/app';
  import { ls } from '@/utils/index';
  import user from '@/api/bpm/system/user';
  import role from '@/api/bpm/system/role';
  // import department from '@/api/bpm/system/department'
  import dict from '@/api/bpm/system/dict';
import { bt } from '@/utils/bpmI18n'

  const token = ls.get('token');
  const userOptList = ref([]);
  const roleOptList = ref([]);
  // const departmentOptList = ref([])
  const dictParentList = ref([]);
  const emit = defineEmits(['listener']);
  const props = defineProps(
    _.merge(
      {
        fieldsPanelWidth: {
          type: String,
          default: '220px',
        },
        fieldsPanelDefaultOpeneds: {
          type: Array,
          default: () => ['defaultField', 'field', 'container'],
        },
        delHandle: {
          type: Function,
          default: () => {},
        },
        copyHandle: {
          type: Function,
          default: () => {},
        },
        inlineMax: {
          type: Number,
          default: 4,
        },
        isShowClear: {
          type: Boolean,
          default: true,
        },
        isShowI18n: {
          type: Boolean,
          default: true,
        },
        dragMode: {
          type: String,
          default: 'icon',
          validator: (value) => ['full', 'icon'].includes(value),
        },
        checkFieldsForNewBadge: {
          type: Function,
          default: () => {},
        },
      },
      defaultProps
    )
  );
  const layout = {
    pc: [],
    mobile: [],
  };
  const previewPlatform = ref('pc');
  const previewLoading = ref(true);
  const appStore = useAppStore();
  const isDarkTheme = computed(() => appStore.getIsDark);

  const handlePreviewValidate = async () => {
    const formRef = EReditorPreviewRef.value?.getSelfFormRef?.();
    if (formRef?.validate) {
      let ok = true;
      const isVantForm = previewPlatform.value === 'mobile' || formRef.$el?.classList?.contains('van-form');
      if (isVantForm) {
        try {
          await formRef.validate();
        } catch {
          ok = false;
        }
      } else {
        ok = await new Promise((resolve) => {
          formRef.validate((valid) => resolve(Boolean(valid)));
        });
      }
      if (!ok) {
        ElMessage.warning('存在未通过校验的必填项');
        return;
      }
    }
    const logicRes = EReditorPreviewRef.value?.validateLogic?.();
    if (logicRes && logicRes.valid === false) {
      ElMessage.warning(logicRes.messages?.[0] || '逻辑校验未通过');
      return;
    }
    const enhanceRes = await EReditorPreviewRef.value?.validateEnhance?.();
    if (enhanceRes && enhanceRes.valid === false) {
      ElMessage.warning(enhanceRes.message || 'JS增强校验未通过');
      return;
    }
    ElMessage.success('表单校验与增强逻辑全部通过');
  };
  const state = reactive({
    store: [],
    selected: {},
    mode: 'edit',
    platform: 'pc',
    children: [],
    config: props.globalConfig,
    previewVisible: false,
    widthScaleLock: false,
    data: {},
    validateStates: [],
    fields: [],
    // Ctrl/Cmd+点击字段切换显示字段标识（FormLabelKey）
    showKeyIds: new Set(),
    Namespace: 'formEditor',
    logic: {},
    dataSources: [],
    jsEnhance: { enabled: false, onFormLoad: '', onFieldChange: '', beforeSubmit: '' },
  });
  const isFoldFields = ref(true);
  const isFoldConfig = ref(true);
  state.validator = (target, fn) => {
    if (target) {
      const count = _.countBy(state.validateStates, 'data.key');
      const newValue = target.key.trim();
      if (utils.isNull(newValue)) {
        _.find(state.validateStates, { data: { key: target.key } }).isWarning = true;
        fn && fn(0);
        return false;
      } else {
        const regex = /^[A-Za-z][A-Za-z0-9_]*$/; // 字母开头，支持字母、数字、下划线
        if (!regex.test(newValue)) {
          _.find(state.validateStates, { data: { key: target.key } }).isWarning = true;
          fn && fn(3);
          return false;
        }
      }
      state.validateStates.forEach((e) => {
        if (count[e.data.key] > 1) {
          e.isWarning = true;
        } else {
          e.isWarning = false;
        }
      });
      if (fn) {
        fn(!(count[newValue] > 1) ? 1 : 2);
      }
    } else {
      fn(state.validateStates.every((e) => !e.isWarning));
    }
  };
  const { canUndo, canRedo, undo, redo, restart: restartHistory } = hooks.useHistory(state, () => {
    setSelection(state.config);
  });
  const { t, lang } = hooks.useI18n(props);
  const EReditorPreviewRef = ref('');
  const isShow = ref(true);
  const isShowConfig = ref(true);

  // 人员列表
  const getUserList = async () => {
    const res = await user.userPageApi({ page: 1, pageSize: 99999 });
    userOptList.value = res.records.map((item) => {
      return {
        value: item.id,
        label: item.username,
      };
    });
  };
  getUserList();

  // 角色列表
  const getRoleList = async () => {
    let res = await role.rolePageApi({ page: 1, pageSize: 99999 });
    roleOptList.value = res.records.map((item) => {
      return {
        value: item.id,
        label: item.name,
      };
    });
  };
  getRoleList();

  /*// 部门列表
const getDepartmentList = async () => {
	let data = await department.departmentPageApi({ page: 1, pageSize: 99999 })
	departmentOptList.value = data || []
}
getDepartmentList()*/
  // 字典下拉配置
  const getDictParentList = async () => {
    let data = await dict.dictListParentApi().then(async (res) => {
      const options = (res || []).map((v) => {
        return {
          ...v,
          label: v.label || (v.name && v.code && v.name !== v.code ? `${v.name}（${v.code}）` : v.name || v.code),
          value: v.value || v.code,
        };
      });
      /*await Promise.all(options.map(v => dict.dictListSelectOptionApi(v.code))).then(codesOptions => {
			options.map((v, i) => {
				v.options = (codesOptions[i] || []).map(({ title, content }) => ({ label: title, value: content }))
			})
		})*/
      return options;
    });
    dictParentList.value = data;
  };
  getDictParentList();

  const setSelection = (node) => {
    let result = '';
    if (node === 'root') {
      result = state.config;
    } else {
      if (node.type === 'inline') {
        result = node.columns[0];
      } else {
        result = node;
      }
    }
    isShowConfig.value = state.selected === result;
    state.selected = result;
    nextTick(() => {
      isShowConfig.value = true;
    });
  };
  setSelection(state.config);
  const addField = (node) => {
    if (utils.checkIsField(node)) {
      const findIndex = _.findIndex(state.fields, {
        id: node.id,
      });
      if (findIndex === -1) {
        state.fields.push(node);
      } else {
        state.fields.splice(findIndex, 1, node);
      }
    }
  };
  const delField = (node) => {
    const fieldIndex = _.findIndex(state.fields, {
      id: node.id,
    });
    if (fieldIndex !== -1) {
      if (utils.checkIdExistInLogic(node.id, state.logic)) {
        ElMessage({
          showClose: true,
          duration: 4000,
          message: t('er.logic.logicSuggests'),
          type: 'warning',
        });
        utils.removeLogicDataByid(node.id, state.logic);
      }
      state.fields.splice(fieldIndex, 1);
    }
  };
  const getFieldReferences = (node, keyOverride) => {
    if (!node) return [];
    if (keyOverride === undefined || keyOverride === null) {
      return collectFieldReferences(state, node);
    }
    return collectFieldReferences(state, { key: keyOverride, id: node.id });
  };
  const renameFieldReferences = (oldKey, newKey) => renameFieldKeyReferences(state, oldKey, newKey);
  const beforeDeleteField = (node) => {
    const refs = getFieldReferences(node);
    if (!refs.length) return Promise.resolve(true);
    return ElMessageBox.confirm(
      `字段「${node?.label || node?.key || node?.id}」被以下位置引用：\n${refs.join('\n')}\n\n删除后这些引用将失效，是否继续？`,
      '字段引用提示',
      {
        type: 'warning',
        confirmButtonText: bt('bpm.k0107'),
        cancelButtonText: bt('bpm.k0293'),
        distinguishCancelAndClose: true,
      }
    )
      .then(() => true)
      .catch(() => false);
  };
  const addFieldData = (node, isCopy = false) => {
    if (/^(radio|cascader|checkbox|select)$/.test(node.type)) {
      if (node.type === 'select') {
        if (node.options.renderType === 2) {
          // 选择人员
          node.options.options = userOptList.value;
        } /*else if (node.options.renderType === 3) {
				// 选择角色
				node.options.options = roleOptList.value
			} else if (node.options.renderType === 4) {
				// dictListSelectOptionApi
				// 字典父级 // 选择 todo...字典 dict
				node.options.options = dictParentList.value
			}*/
      } /* else if (node.type === 'cascader') {
			// 部门类型
			if (node.options.renderType === 2) {
				node.options.options = departmentOptList.value
			}
		}*/
      if (isCopy) {
        state.data[node.id] = _.cloneDeep(state.data[node.options.dataKey]);
        node.options.dataKey = node.id;
      } else {
        if (!state.data[node.id]) {
          node.options.dataKey = node.id;
          state.data[node.id] = {
            type: node.type,
            list: utils.generateOptions(3).map((e, i) => {
              e.label += i + 1;
              return e;
            }),
          };
        }
      }
    }
    if (/^(uploadfile|signature|html)$/.test(node.type)) {
      node.options.headers = { accessToken: token };
      node.options.action = props.fileUploadURI;
    }
  };
  const wrapElement = (el, isWrap = true, isSetSelection = true, sourceBlock = true, resetWidth = true) => {
    const node = sourceBlock
      ? generatorData(el, isWrap, lang.value, sourceBlock, (node) => {
          addFieldData(node);
          addField(node);
        })
      : isWrap
        ? {
            type: 'inline',
            columns: [el],
          }
        : el;
    if (!sourceBlock && resetWidth) {
      if (utils.checkIsField(el)) {
        if (state.platform === 'pc') {
          el.style.width.pc = '100%';
        } else {
          el.style.width.mobile = '100%';
        }
        // el.style.width = {
        //   pc: '100%',
        //   mobile: '100%'
        // }
      } else {
        el.style.width = '100%';
      }
    }
    if (isSetSelection) {
      // nextTick(() => {
      //   setSelection(node)
      // })
    }
    return node;
  };
  const syncLayout = (platform, fn) => {
    const isPc = platform === 'pc';
    const original = _.cloneDeep(state.store);
    utils.disassemblyData2(original);
    layout[isPc ? 'mobile' : 'pc'] = original;
    if (_.isEmpty(isPc ? layout.pc : layout.mobile)) {
      // const newData = _.cloneDeep(state.fields.map(e => wrapElement(e, true, false)))
      const newData = state.fields.filter((field) => !utils.checkIsInSubform(field)).map((e) => wrapElement(e, true, false, false, false));
      fn && fn(newData);
    } else {
      // debugger
      const layoutFields = utils.pickfields(isPc ? layout.pc : layout.mobile).map((e) => {
        return {
          id: e,
        };
      });
      const copyData = _.cloneDeep(isPc ? layout.pc : layout.mobile);
      const addFields = _.differenceBy(
        state.fields.filter((field) => !utils.checkIsInSubform(field)),
        layoutFields,
        'id'
      );
      const delFields = _.differenceBy(layoutFields, state.fields, 'id');
      utils.repairLayout(copyData, delFields);
      utils.combinationData2(copyData, state.fields);
      copyData.push(...addFields.map((e) => wrapElement(e, true, false, false, false)));
      // copyData.push(...addFields)
      fn && fn(copyData);
    }
  };
  const getLayoutDataByplatform = (platform) => {
    const isPc = platform === 'pc';
    if (_.isEmpty(isPc ? layout.pc : layout.mobile)) {
      if (platform === state.platform) {
        const original = _.cloneDeep(state.store);
        utils.disassemblyData2(original);
        return original;
      } else {
        const newData = _.cloneDeep(state.fields.filter((field) => !utils.checkIsInSubform(field)).map((e) => wrapElement(e, true, false, false, false)));
        utils.disassemblyData2(newData);
        return newData;
      }
    } else {
      if (platform === state.platform) {
        const original = _.cloneDeep(state.store);
        utils.disassemblyData2(original);
        layout[isPc ? 'pc' : 'mobile'] = original;
      }
      const layoutFields = utils.pickfields(isPc ? layout.pc : layout.mobile).map((e) => {
        return {
          id: e,
        };
      });
      const copyData = _.cloneDeep(isPc ? layout.pc : layout.mobile);
      const addFields = _.cloneDeep(
        _.differenceBy(
          state.fields.filter((field) => !utils.checkIsInSubform(field)),
          layoutFields,
          'id'
        ).map((e) => wrapElement(e, true, false, false, false))
      );
      const delFields = _.differenceBy(layoutFields, state.fields, 'id');
      utils.repairLayout(copyData, delFields);
      utils.disassemblyData2(addFields);
      copyData.push(...addFields);
      return copyData;
    }
  };
  const switchPlatform = (platform) => {
    if (state.platform === platform) {
      return false;
    }
    if (props.layoutType === 2) {
      syncLayout(platform, (newData) => {
        state.store = newData;
        state.store.forEach((e) => {
          utils.addContext(e, state.store);
        });
      });
    }
    state.platform = platform;
  };
  const canvesScrollRef = ref('');
  const fireEvent = (type, data) => {
    emit('listener', {
      type,
      data,
    });
  };
  const ns = hooks.useNamespace('Main', state.Namespace);
  const getData1 = () => {
    return utils.disassemblyData1(
      _.cloneDeep({
        list: state.store,
        config: state.config,
        data: state.data,
        logic: state.logic,
        dataSources: state.dataSources,
        jsEnhance: state.jsEnhance,
      })
    );
  };
  const getData2 = () => {
    const fields = utils.processField(_.cloneDeep(state.store));
    layout.pc = getLayoutDataByplatform('pc');
    layout.mobile = getLayoutDataByplatform('mobile');
    return _.cloneDeep({
      layout,
      data: state.data,
      config: state.config,
      fields,
      logic: state.logic,
      dataSources: state.dataSources,
      jsEnhance: state.jsEnhance,
    });
  };
  const setData1 = (data) => {
    if (_.isEmpty(data)) return false;
    // stop()
    const newData = utils.combinationData1(_.cloneDeep(data));
    isShow.value = false;
    state.store = newData.list || [];
    // state.store = data.list.slice(data.list.length - 1)
    state.config = newData.config || {};
    state.data = newData.data || {};
    state.fields = newData.fields;
    state.logic = newData.logic;
    state.dataSources = newData.dataSources || [];
    state.jsEnhance = newData.jsEnhance || { enabled: false, onFormLoad: '', onFieldChange: '', beforeSubmit: '' };
    setSelection(state.config);
    state.store.forEach((e) => {
      utils.addContext(e, state.store);
    });
    restartHistory();
    nextTick(() => {
      isShow.value = true;
      // setSelection(state.store[0])
      // restart()
    });
  };
  const setData2 = (data) => {
    if (_.isEmpty(data)) return false;
    // stop()
    const newData = _.cloneDeep(data);
    layout.pc = newData.layout.pc;
    layout.mobile = newData.layout.mobile;
    isShow.value = false;
    state.store = newData.list;
    state.fields = newData.fields;
    const curLayout = _.cloneDeep(newData.layout[state.platform]);
    utils.combinationData2(curLayout, state.fields);
    state.store = curLayout;
    state.config = newData.config;
    state.data = newData.data;
    state.logic = newData.logic;
    state.dataSources = newData.dataSources || [];
    state.jsEnhance = newData.jsEnhance || { enabled: false, onFormLoad: '', onFieldChange: '', beforeSubmit: '' };
    setSelection(state.config);
    state.store.forEach((e) => {
      utils.addContext(e, state.store);
    });
    restartHistory();
    nextTick(() => {
      isShow.value = true;
      // restart()
    });
  };
  const clearData = () => {
    // layout.pc = []
    // layout.mobile = []
    // state.fields.splice(0)
    // state.store.splice(0)
  };
  const getData = () => {
    if (!state.validateStates.every((e) => !e.isWarning)) {
      return {};
    } else {
      return (props.layoutType === 1 ? getData1 : getData2)();
    }
  };
  const setData = props.layoutType === 1 ? setData1 : setData2;
  const handleOperation = (type, val) => {
    switch (type) {
      case 1:
        break;
      case 2:
        // state.store = []
        layout.pc = [];
        layout.mobile = [];
        state.fields.splice(0);
        state.store.splice(0);
        state.data = {};
        setSelection('root');
        break;
      case 3:
        state.previewVisible = true;
        previewLoading.value = true;
        nextTick(() => {
          EReditorPreviewRef.value.switchPlatform?.(previewPlatform.value);
          EReditorPreviewRef.value.setData(getData());
          nextTick(() => {
            previewLoading.value = false;
          });
        });
        break;
      case 4:
        fireEvent('save', getData());
        break;
      case 5:
        isFoldFields.value = !isFoldFields.value;
        break;
      case 6:
        isFoldConfig.value = !isFoldConfig.value;
        break;
      case 7: // 切换设备 pc/mobile
        previewLoading.value = true;
        previewPlatform.value = val;
        EReditorPreviewRef.value.switchPlatform(val);
        EReditorPreviewRef.value.setData(getData());
        nextTick(() => {
          nextTick(() => {
            previewLoading.value = false;
          });
        });
        break;
    }
  };
  watch(
    () => state.selected,
    (newVal) => {
      fireEvent('changeParams', _.cloneDeep(newVal));
    },
    {
      deep: true,
      immediate: true,
    }
  );
  const onClickOutside = () => {};
  /** ====== 字段总览（Key 查重 + 引用统计）====== */
  const fieldOverviewVisible = ref(false);
  const fieldOverviewRows = ref([]);
  const duplicateKeySet = ref(new Set());
  const openFieldOverview = () => {
    const all = collectAllFields(state).filter((f) => /^subform$/.test(f.type) === false);
    const dup = findFieldKeyDuplicates(state);
    duplicateKeySet.value = new Set(dup.keys());
    fieldOverviewRows.value = all.map((f) => ({
      ...f,
      refCount: f.key ? getFieldReferences({ id: f.id, key: f.key }).length : 0,
      isDup: dup.has(String(f.key ?? '').trim()),
    }));
    fieldOverviewVisible.value = true;
  };
  const copyOverviewKey = async (key) => {
    try {
      await navigator.clipboard.writeText(String(key ?? ''));
      ElMessage.success(`已复制字段标识 ${key}`);
    } catch {
      ElMessage.warning(bt('bpm.k0592'));
    }
  };
  /** ====== /字段总览 ====== */
  /** ====== 结构树（树形总览 + 拖拽排序 + 点击定位）====== */
  const structTreeVisible = ref(false);
  /** ====== /结构树 ====== */
  const confirmClearAll = () => {
    if (!state.store?.length) {
      handleOperation(2);
      return;
    }
    ElMessageBox.confirm(bt('bpm.k1015'), bt('bpm.k0945'), { type: 'warning' })
      .then(() => handleOperation(2))
      .catch(() => {});
  };
  const isEditableTarget = (target) => {
    if (!target) return false;
    const tag = String(target.tagName || '').toLowerCase();
    return tag === 'input' || tag === 'textarea' || tag === 'select' || target.isContentEditable;
  };
  const handleHistoryKeydown = (e) => {
    if (!(e.ctrlKey || e.metaKey)) return;
    if (isEditableTarget(e.target)) return;
    const key = String(e.key || '').toLowerCase();
    if (key === 'z' && !e.shiftKey) {
      e.preventDefault();
      if (canUndo.value) undo();
    } else if (key === 'y' || (key === 'z' && e.shiftKey)) {
      e.preventDefault();
      if (canRedo.value) redo();
    }
  };
  onMounted(() => {
    window.addEventListener('keydown', handleHistoryKeydown);
  });
  onBeforeUnmount(() => {
    window.removeEventListener('keydown', handleHistoryKeydown);
  });
  provide('Everright', {
    state,
    setSelection,
    props,
    wrapElement,
    delField,
    addField,
    switchPlatform,
    addFieldData,
    canvesScrollRef,
    fireEvent,
    getData,
    dictParentList,
    getFieldReferences,
    renameFieldReferences,
    beforeDeleteField,
  });
  defineExpose({
    switchPlatform(platform) {
      switchPlatform(platform);
    },
    setData,
    getData,
    handleOperation,
  });
</script>
<template>
  <el-dialog v-model="state.previewVisible" destroy-on-close fullscreen :class="[ns.e('previewDialog')]" @closed="previewPlatform = 'pc'">
    <template #header>
      <div class="flex w-full items-center justify-between pr-6">
        <span class="text-sm font-semibold">表单效果预览</span>
        <el-radio-group
          :model-value="previewPlatform"
          size="small"
          @update:model-value="(val) => handleOperation(7, val)"
        >
          <el-radio-button value="pc">桌面端 (PC)</el-radio-button>
          <el-radio-button value="mobile">移动端 (手机)</el-radio-button>
        </el-radio-group>
        <el-button
          size="small"
          type="primary"
          plain
          @click="handlePreviewValidate"
        >
          校验测试
        </el-button>
      </div>
    </template>
    <el-scrollbar>
      <div v-loading="previewLoading" :class="[ns.e('previewDialogWrap'), previewPlatform === 'mobile' && ns.is('mobilePreview')]">
        <van-config-provider :theme="isDarkTheme ? 'dark' : 'light'">
          <er-form-preview v-bind="props" ref="EReditorPreviewRef" />
        </van-config-provider>
      </div>
    </el-scrollbar>
  </el-dialog>
  <el-container :class="[ns.b()]" direction="vertical">
    <el-container>
      <FieldsPanel v-show="isFoldFields" />
      <el-container :class="[ns.e('container')]">
        <el-header :class="[ns.e('operation')]">
          <div class="flex items-center gap-1">
            <el-tooltip :content="$t('bpm.k0140')" placement="bottom">
              <Icon :class="[ns.e('icon')]" icon="save" @click="handleOperation(4)"/>
            </el-tooltip>
            <el-tooltip v-if="isShowClear" :content="$t('bpm.k0944')" placement="bottom">
              <Icon :class="[ns.e('icon')]" icon="clear0" @click="confirmClearAll"/>
            </el-tooltip>
            <el-tooltip :content="$t('bpm.k0722')" placement="bottom">
              <el-button link class="history-btn" :disabled="!canUndo" @click="undo">
                <el-icon><RefreshLeft /></el-icon>
              </el-button>
            </el-tooltip>
            <el-tooltip :content="$t('bpm.k1425')" placement="bottom">
              <el-button link class="history-btn" :disabled="!canRedo" @click="redo">
                <el-icon><RefreshRight /></el-icon>
              </el-button>
            </el-tooltip>
            <el-tooltip :content="$t('bpm.k0432')" placement="bottom">
              <el-button link class="history-btn" @click="openFieldOverview">
                <el-icon><Tickets /></el-icon>
              </el-button>
            </el-tooltip>
            <el-tooltip :content="$t('bpm.k1058')" placement="bottom">
              <el-button link class="history-btn" @click="structTreeVisible = true">
                <el-icon><Menu /></el-icon>
              </el-button>
            </el-tooltip>
            <slot name="operation-left"></slot>
          </div>
          <div>
          </div>
          <div class="flex items-center gap-1">
            <slot name="operation-right"></slot>
            <el-dropdown v-if="isShowI18n" @command="(command) => fireEvent('lang', command)">
              <Icon :class="[ns.e('icon')]" icon="language"/>
              <template #dropdown>
                <el-dropdown-menu>
                  <el-dropdown-item command="zh-cn" :disabled="lang === 'zh-cn'">{{ $t('bpm.k0086') }}</el-dropdown-item>
                  <el-dropdown-item command="en" :disabled="lang === 'en'">English</el-dropdown-item>
                </el-dropdown-menu>
              </template>
            </el-dropdown>
            <el-tooltip :content="$t('bpm.k1453')" placement="bottom">
              <Icon :class="[ns.e('icon')]" icon="preview" @click="handleOperation(3)"/>
            </el-tooltip>
          </div>
        </el-header>
        <CanvesPanel v-if="isShow" v-click-outside="onClickOutside" :data="state.store"/>
        <Icon :class="[ns.e('arrowLeft'), !isFoldFields && ns.is('close')]" icon="arrowLeft" @click="handleOperation(5)"/>
        <Icon :class="[ns.e('arrowRight'), !isFoldConfig && ns.is('close')]" icon="arrowRight" @click="handleOperation(6)"/>
      </el-container>
      <ConfigPanel v-show="isFoldConfig" v-if="isShow && isShowConfig"/>
    </el-container>
  </el-container>
  <!-- 字段总览：标识查重 + 引用统计 -->
  <el-dialog v-model="fieldOverviewVisible" :title="$t('bpm.k0431')" width="680px" append-to-body>
    <div v-if="duplicateKeySet.size" class="mb-2 rounded border border-red-200 bg-red-50 px-3 py-2 text-xs text-red-600">
      检测到 {{ duplicateKeySet.size }} 个重复字段标识：{{ Array.from(duplicateKeySet).join('、') }}。重复标识会导致条件分支、审批人规则取值错乱，请立即修改。
    </div>
    <el-table :data="fieldOverviewRows" size="small" max-height="420">
      <el-table-column :label="$t('bpm.k0853')" prop="label" min-width="120" show-overflow-tooltip />
      <el-table-column :label="$t('bpm.k0433')" min-width="150">
        <template #default="{ row }">
          <span class="inline-flex items-center gap-1" :class="row.isDup ? 'text-red-500 font-semibold' : ''">
            {{ row.key || $t('bpm.k0003') }}
            <el-icon v-if="row.key" class="cursor-pointer text-slate-400 hover:text-indigo-500" @click="copyOverviewKey(row.key)"><CopyDocument /></el-icon>
          </span>
        </template>
      </el-table-column>
      <el-table-column :label="$t('bpm.k1033')" prop="type" width="110" />
      <el-table-column :label="$t('bpm.k1137')" width="80">
        <template #default="{ row }">
          <span :class="row.refCount ? 'text-orange-500' : 'text-slate-400'">{{ row.refCount }}</span>
        </template>
      </el-table-column>
    </el-table>
  </el-dialog>
  <!-- 结构树：树形总览 + 拖拽排序 + 点击定位 -->
  <StructTreePanel v-model="structTreeVisible" />
</template>
