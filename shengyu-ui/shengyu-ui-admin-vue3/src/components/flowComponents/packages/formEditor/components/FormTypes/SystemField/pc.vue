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
  import { getBpmUserContextApi } from '@/api/bpm/signature';
  const props = defineProps(['data', 'params']);
  const ER = inject('Everright', null);

  const pad = (n) => String(n).padStart(2, '0');
  const formatNow = (withTime) => {
    const d = new Date();
    const dateStr = `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
    if (!withTime) return dateStr;
    return `${dateStr} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
  };

  onMounted(async () => {
    if (ER?.state?.mode === 'edit') return;
    if (props.data?.options?.defaultValue) return;
    const sysType = props.data?.options?.sysType || 'userName';
    const userStore = useUserStoreWithOut();
    const user = userStore.getUser || {};
    if (sysType === 'userName') {
      props.data.options.defaultValue = user.nickname || user.username || '';
    } else if (sysType === 'deptName') {
      let deptName = user.deptName || user.dept?.name || '';
      if (!deptName) {
        const ctx = await getBpmUserContextApi().catch(() => ({}));
        deptName = ctx.deptName || '';
      }
      props.data.options.defaultValue = deptName;
    } else if (sysType === 'postName') {
      const ctx = await getBpmUserContextApi().catch(() => ({}));
      props.data.options.defaultValue = ctx.postName || '';
    } else if (sysType === 'mobile') {
      const ctx = await getBpmUserContextApi().catch(() => ({}));
      props.data.options.defaultValue = ctx.mobile || user.mobile || '';
    } else if (sysType === 'currentDate') {
      props.data.options.defaultValue = formatNow(false);
    } else if (sysType === 'currentDateTime') {
      props.data.options.defaultValue = formatNow(true);
    }
  });
</script>
<template>
  <span
    v-if="data?.options?.renderMode === 'text'"
    class="inline-block w-full text-sm font-medium"
    :style="{ textAlign: data?.options?.align || 'center', color: 'var(--el-color-primary)' }"
  >
    {{ data.options.defaultValue || (ER?.state?.mode === 'edit' ? `[${data.label || data.options.sysType}]` : '') }}
  </span>
  <el-input
    v-else
    :model-value="data.options.defaultValue"
    readonly
    :placeholder="params?.placeholder || $t('bpm.k0695')"
  />
</template>
