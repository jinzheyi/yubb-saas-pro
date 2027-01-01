<script>
  import { defineProps, ref, reactive, computed, provide, getCurrentInstance, watch, nextTick, onMounted } from 'vue';
  import CanvesPanel from '@/components/flowComponents/packages/formEditor/components/Panels/Canves';
  import hooks from '@/components/flowComponents/packages/hooks';
  import { useFormEnhance } from '@/components/flowComponents/packages/hooks/use-form-enhance';
  import utils from '@/components/flowComponents/packages/utils';
  import _ from 'lodash-es';
  import defaultProps from './defaultProps';
  import { ElMessage } from 'element-plus';
  import { showNotify } from 'vant';
  export default {
    name: 'EverrightFormPreview',
  };
</script>
<script setup>
  const emit = defineEmits(['listener']);
  const props = defineProps(defaultProps);
  const layout = {
    pc: [],
    mobile: [],
  };

  const state = reactive({
    store: [],
    selection: {},
    // platform: utils.isPc() ? 'pc' : 'mobile',
    platform: 'pc',
    mode: 'preview',
    config: {},
    Namespace: 'formEditor',
    validateStates: [],
    data: {},
    fields: [],
    logic: {},
    fieldsLogicState: new Map(),
    logicValidationErrors: [],
    remoteValues: new Map(),
    dataSources: [],
    jsEnhance: { enabled: false, onFormLoad: '', onFieldChange: '', beforeSubmit: '' },
  });
  const CanvesPanelRef = ref();
  const ns = hooks.useNamespace('Main', state.Namespace);
  hooks.useLogic(state);
  const { runBeforeSubmit } = useFormEnhance(state);
  const getData = () => {
    const result = {};
    const labelSnapshots = {};
    state.fields.forEach((e) => {
      if (e.type === 'approvalOpinion' || e.type === 'staticText') {
        return;
      }
      if (e.type === 'subform') {
        result[e.key] = utils.getSubFormValues(e);
      } else {
        try {
          if (!utils.checkIsInSubform(e)) {
            const val = e.options.defaultValue;
            result[e.key] = val;
            if (val !== undefined && val !== null && val !== '') {
              if (e.options?.optionSource === 'datasource' && e.options?.dsCode && typeof window !== 'undefined' && window.__dsOptionsStore) {
                const dsEntry = Object.values(window.__dsOptionsStore).find((entry) =>
                  Array.isArray(entry?.list) && entry.list.some((opt) => String(opt.value) === String(val))
                );
                const matched = dsEntry?.list?.find((opt) => String(opt.value) === String(val));
                if (matched?.label) {
                  labelSnapshots[e.key] = matched.label;
                  e.options.__optionSnapshots = {
                    ...(e.options.__optionSnapshots || {}),
                    [String(val)]: matched.label,
                  };
                }
              }
            }
          }
        } catch (err) {}
      }
    });
    if (Object.keys(labelSnapshots).length > 0) {
      result.__labelSnapshots = labelSnapshots;
    }
    return _.cloneDeep(result);
  };
  const fireEvent = (type, data) => {
    emit('listener', {
      type,
      data,
    });
  };
  const setValue = (field, value) => {
    if (field.type === 'time' && !field.options.valueFormat) {
      field.options.valueFormat = 'HH:mm:ss';
    }
    field.options.defaultValue = value;
  };
  provide('Everright', {
    state,
    getData,
    props,
    fireEvent,
    setValue,
  });
  const setData2 = (data, value) => {
    const newData = _.cloneDeep(data);
    layout.pc = newData.layout.pc;
    layout.mobile = newData.layout.mobile;
    state.store = newData.list;
    state.fields = newData.fields;
    const curLayout = _.cloneDeep(newData.layout[state.platform]);
    utils.combinationData2(curLayout, state.fields);
    state.store = curLayout;
    state.config = newData.config;
    state.data = newData.data;
    state.remoteValues.clear();
    state.logic = newData.logic;
    state.dataSources = newData.dataSources || [];
    state.jsEnhance = newData.jsEnhance || { enabled: false, onFormLoad: '', onFieldChange: '', beforeSubmit: '' };
    state.store.forEach((e) => {
      utils.addContext(e, state.store, false);
    });
    if (!_.isEmpty(value)) {
      state.fields.forEach((e) => {
        if (e.type === 'time' && !e.options.valueFormat) {
          e.options.valueFormat = 'HH:mm:ss';
        }
        if (value[e.key] !== undefined) {
          e.options.defaultValue = value[e.key];
        }
      });
    }
  };
  const setData1 = async (data, value) => {
    if (_.isEmpty(data)) return false;
    const newData = utils.combinationData1(_.cloneDeep(data));
    state.store = newData.list;
    state.config = newData.config;
    state.data = newData.data;
    state.fields = newData.fields;
    state.remoteValues.clear();
    state.logic = newData.logic;
    state.dataSources = newData.dataSources || [];
    state.jsEnhance = newData.jsEnhance || { enabled: false, onFormLoad: '', onFieldChange: '', beforeSubmit: '' };
    state.store.forEach((e) => {
      utils.addContext(e, state.store);
    });
    state.remoteValues.clear();
    const subforms = _.cloneDeep(state.fields.filter((e) => e.type === 'subform'));
    if (!_.isEmpty(value)) {
      const labelSnapshots = value.__labelSnapshots && typeof value.__labelSnapshots === 'object' ? value.__labelSnapshots : {};
      for (const key in value) {
        state.remoteValues.set(key, value[key]);
      }
      state.fields.forEach((field) => {
        if (field.type !== 'subform') {
          try {
            if (!utils.checkIsInSubform(field) && value[field.key] !== undefined) {
              if (labelSnapshots[field.key] != null) {
                field.options = field.options || {};
                field.options.__optionSnapshots = {
                  ...(field.options.__optionSnapshots || {}),
                  [String(value[field.key])]: String(labelSnapshots[field.key]),
                };
              }
              setValue(field, value[field.key]);
            }
          } catch (e) {}
        }
      });
    }
  };
  const setData = (...args) => (props.layoutType === 1 ? setData1(...args) : setData2(...args));

  // 获取整个表单的校验方式
  const getSelfFormRef = () => {
    return CanvesPanelRef.value?.getFormValidateRef?.() ?? null;
  };

  const validateLogic = () => {
    const messages = Array.isArray(state.logicValidationErrors) ? [...state.logicValidationErrors] : [];
    return {
      valid: messages.length === 0,
      messages,
    };
  };

  defineExpose({
    switchPlatform(platform) {
      state.platform = platform;
    },
    setData,
    getData,
    getSelfFormRef,
    validateLogic,
    validateEnhance: runBeforeSubmit,
  });
</script>
<template>
  <CanvesPanel v-if="state.store.length" ref="CanvesPanelRef"/>
</template>
