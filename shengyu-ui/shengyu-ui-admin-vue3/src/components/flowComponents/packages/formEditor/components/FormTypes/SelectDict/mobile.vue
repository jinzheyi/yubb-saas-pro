<script>
  import hooks from '@/components/flowComponents/packages/hooks';
  export default {
    name: 'ErSelectDict',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { watch, ref } from 'vue';
  import dict from '@/api/bpm/system/dict';
  const props = defineProps(['data', 'params']);
  const ns = hooks.useNamespace('FormTypesSelectDict_mobile');
  // type Option = { title: string; content: string }
  const optionKey = { label: 'title', value: 'content' };
  const loadOptions = ref({ list: [], loading: false });
  const queryDictOptions = (dictCode) => {
    // {title, content}[]
    if (!dictCode) {
      loadOptions.value = {
        loading: false,
        list: [],
      };
      return;
    }
    loadOptions.value.loading = true;
    dict.dictListSelectOptionApi(dictCode).then((list) => {
      loadOptions.value = {
        loading: false,
        list,
      };
    });
  };

  watch(
    () => props.params?.dictCode,
    (dictCode) => {
      queryDictOptions(dictCode);
    },
    {
      immediate: true,
    }
  );
</script>
<template>
  <el-select v-model="data.options.defaultValue" :loading="loadOptions.loading" :class="[ns.b()]" v-bind="params">
    <el-option v-for="item in loadOptions.list" :key="item[optionKey.value]" :label="item[optionKey.label]" :value="item[optionKey.value]" />
  </el-select>
</template>

<style scoped></style>
