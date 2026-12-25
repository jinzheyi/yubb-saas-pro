<template>
  <div class="flex w-full gap-2">
    <el-select
      v-model="beanNameModel"
      filterable
      :placeholder="placeholder || $t('bpm.k1385')"
      :size="size"
      :disabled="disabled"
      class="flex-1"
      @change="onBeanChange"
    >
      <el-option v-for="b in resolvedBeans" :key="b.beanName" :label="b.label || b.beanName" :value="b.beanName">
        <div class="flex items-center justify-between gap-3">
          <span>{{ b.label || b.beanName }}</span>
          <span class="text-xs text-slate-400">{{ b.beanName }}</span>
        </div>
      </el-option>
    </el-select>
    <el-select
      v-model="methodModel"
      :placeholder="methodPlaceholder || $t('bpm.k1390')"
      :size="size"
      :disabled="disabled"
      :style="{ width: methodWidth }"
    >
      <el-option v-for="m in methods" :key="m" :label="m" :value="m" />
    </el-select>
  </div>
</template>

<script setup>
  import { computed, ref, watch } from 'vue';
  import { defHttp } from '@/config/axios/defHttpCompat';

  const props = defineProps({
    beanName: { type: String, default: '' },
    methodName: { type: String, default: '' },
    /** 外部已加载的服务列表；未传时组件自行请求 /bpm/trigger/beans */
    beans: { type: Array, default: null },
    size: { type: String, default: 'default' },
    disabled: { type: Boolean, default: false },
    placeholder: { type: String, default: '' },
    methodPlaceholder: { type: String, default: '' },
    methodWidth: { type: String, default: '200px' },
  });
  const emit = defineEmits(['update:beanName', 'update:methodName', 'change']);

  const innerBeans = ref([]);
  const resolvedBeans = computed(() => (Array.isArray(props.beans) && props.beans.length ? props.beans : innerBeans.value));

  const beanNameModel = computed({
    get: () => props.beanName || '',
    set: (v) => emit('update:beanName', v || ''),
  });
  const methodModel = computed({
    get: () => props.methodName || '',
    set: (v) => emit('update:methodName', v || ''),
  });

  const methods = computed(() => {
    const found = resolvedBeans.value.find((b) => b && b.beanName === props.beanName);
    const list = found && Array.isArray(found.methods) ? found.methods : [];
    return list.length ? list : ['execute'];
  });

  const onBeanChange = (bean) => {
    const found = resolvedBeans.value.find((b) => b && b.beanName === bean);
    const list = found && Array.isArray(found.methods) && found.methods.length ? found.methods : ['execute'];
    emit('update:methodName', list[0]);
    emit('change', { beanName: bean, methodName: list[0] });
  };

  watch(
    () => props.beans,
    (v) => {
      if (Array.isArray(v) && v.length) return;
      defHttp.get({ url: '/bpm/trigger/beans' }).then((res) => {
        innerBeans.value = Array.isArray(res) ? res : [];
      }).catch(() => {});
    },
    { immediate: true }
  );
</script>
