<script>
  import hooks from '@/components/flowComponents/packages/hooks';
  export default {
    name: 'ErSelectDepart',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { watch, ref } from 'vue';
  import department from '@/api/bpm/system/department';
  const props = defineProps(['data', 'params']);
  const ns = hooks.useNamespace('FormTypesSelectDepart_pc');
  const loadOptions = ref({ list: [], loading: false });
  const queryDepartOptions = () => {
    // {title, content}[]
    /*if (!dictCode) {
		loadOptions.value = {
			loading: false,
			list: []
		}
		return
	}*/
    loadOptions.value.loading = true;
    department.departmentPageApi({ page: 1, pageSize: 99999 }).then((list) => {
      loadOptions.value = {
        loading: false,
        list,
      };
    });
  };
  queryDepartOptions();
  /*watch(
	() => props.params?.dictCode,
	dictCode => {
		queryDepartOptions(dictCode)
		// console.error(dictCode, 'SelectDepart params')
	},
	{
		immediate: true
	}
)*/
</script>
<template>
  <el-cascader v-model="data.options.defaultValue" :loading="loadOptions.loading" :class="[ns.b()]" v-bind="params" :options="loadOptions.list" />
</template>

<style scoped></style>
