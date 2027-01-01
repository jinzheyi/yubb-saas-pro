<script>
  import hooks from '@/components/flowComponents/packages/hooks';
  import { ref, computed, watch } from 'vue';
  import dayjs from 'dayjs';
  import customParseFormat from 'dayjs/plugin/customParseFormat.js';
  dayjs.extend(customParseFormat);
  export default {
    name: 'er-time',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  const props = defineProps(['data', 'params']);
  const showPicker = ref(false);
  const currentTime = ref([]);
  const element = ref();
  const columnsType = ['hour', 'minute', 'second'];

  const parseTimeVal = (val) => {
    if (!val) return null;
    const str = String(val).trim();
    if (!str) return null;
    const candidates = [props.data?.options?.valueFormat, 'HH:mm:ss', 'HH:mm'].filter(Boolean);
    for (const fmt of candidates) {
      const d = dayjs(str, fmt, true);
      if (d.isValid()) return d;
    }
    const loose = dayjs(str);
    return loose.isValid() ? loose : null;
  };

  watch(
    () => props.data.options.defaultValue,
    (newVal) => {
      const date = parseTimeVal(newVal) || dayjs();
      currentTime.value = date.format('HH:mm:ss').split(':');
    },
    {
      immediate: true,
    }
  );
  const currentValue = computed({
    get() {
      const d = parseTimeVal(props.data?.options?.defaultValue);
      if (!d) return '';
      const fmt = props.data?.options?.format || props.data?.options?.valueFormat || 'HH:mm';
      return d.format(fmt);
    },
    set(value) {
      const raw = Array.isArray(value) ? value.join(':') : String(value || '');
      const parsed = parseTimeVal(raw);
      const fmt = props.data?.options?.valueFormat || 'HH:mm:ss';
      props.data.options.defaultValue = parsed ? parsed.format(fmt) : raw;
    },
  });
  const onConfirm = (value) => {
    showPicker.value = false;
    currentValue.value = value.selectedValues;
  };
  const onCancel = () => {
    showPicker.value = false;
  };
  const onClear = () => {
    props.data.options.defaultValue = '';
  };
  const openPicker = async () => {
    if (props.params?.disabled) return;
    const nativePick = typeof window !== 'undefined' ? window.__BPM_PICK_DATETIME__ : null;
    if (typeof nativePick === 'function') {
      const picked = await nativePick({
        mode: 'time',
        value: props.data?.options?.defaultValue,
        linkWorkCalendar: false,
        title: props.params?.label || props.params?.placeholder || '',
      });
      if (typeof picked === 'string' && picked) {
        const parsed = parseTimeVal(picked);
        const fmt = props.data?.options?.valueFormat || 'HH:mm:ss';
        props.data.options.defaultValue = parsed ? parsed.format(fmt) : picked;
        element.value?.$el?.dispatchEvent(new Event('change', { bubbles: true }));
      }
      return;
    }
    showPicker.value = true;
  };
</script>
<template>
  <van-field ref="element" readonly v-model="currentValue" v-bind="params" @click="openPicker">
    <template v-if="!params.disabled && currentValue && params.clearable" #button>
      <van-icon @click.stop="onClear" name="clear" />
    </template>
  </van-field>
  <van-popup v-model:show="showPicker" teleport="body" round position="bottom" class="er-compact-picker-popup">
    <van-time-picker v-bind="params" @confirm="onConfirm" @cancel="onCancel" :columns-type="columnsType" v-model="currentTime" />
  </van-popup>
</template>

<style scoped></style>
