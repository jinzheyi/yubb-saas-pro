<script>
  export default {
    name: 'ErSystemField',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { inject, onMounted } from 'vue';
  import { useUserStoreWithOut } from '@/store/modules/user';
  const props = defineProps(['data', 'params']);
  const ER = inject('Everright', null);

  const pad = (n) => String(n).padStart(2, '0');
  const formatNow = (withTime) => {
    const d = new Date();
    const dateStr = `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
    if (!withTime) return dateStr;
    return `${dateStr} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
  };

  onMounted(() => {
    if (ER?.state?.mode === 'edit' || props.params?.disabled) return;
    if (props.data?.options?.defaultValue) return;
    const sysType = props.data?.options?.sysType || 'userName';
    const userStore = useUserStoreWithOut();
    const user = userStore.getUser || {};
    if (sysType === 'userName') {
      props.data.options.defaultValue = user.nickname || user.username || '';
    } else if (sysType === 'deptName') {
      props.data.options.defaultValue = user.deptName || user.dept?.name || '';
    } else if (sysType === 'currentDate') {
      props.data.options.defaultValue = formatNow(false);
    } else if (sysType === 'currentDateTime') {
      props.data.options.defaultValue = formatNow(true);
    }
  });
</script>
<template>
  <el-input
    :model-value="data.options.defaultValue"
    readonly
    :placeholder="params?.placeholder || $t('bpm.k0695')"
  />
</template>
