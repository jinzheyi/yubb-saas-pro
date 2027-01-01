<script>
  import dayjs from 'dayjs';
  import arraySupport from 'dayjs/plugin/arraySupport.js';
  import hooks from '@/components/flowComponents/packages/hooks';
  import { ref, computed, watch } from 'vue';
  import { publicListWorkCalendarApi } from '@/api/bpm/workCalendar';
  import _ from 'lodash-es';
  dayjs.extend(arraySupport);
  export default {
    name: 'er-date',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  const { t } = hooks.useI18n();
  const props = defineProps(['data', 'params']);
  const showPicker = ref(false);
  const currentDate = ref([]);
  const currentTime = ref([]);
  const calendar = ref();
  const element = ref();
  const columnsType = ['hour', 'minute', 'second'];
  const minPickerDate = new Date(2000, 0, 1);
  const maxPickerDate = new Date(2100, 11, 31);
  const linkCalendar = computed(() => Boolean(props.data?.options?.linkWorkCalendar));
  const workCalendarMap = ref({});
  const loadedYears = new Set();

  const parseToDayjs = (raw) => {
    if (raw === undefined || raw === null || raw === '') return null;
    if (typeof raw === 'number' || /^\d+(\.\d+)?$/.test(String(raw).trim())) {
      const num = Number(raw);
      if (!Number.isFinite(num)) return null;
      return num > 1e12 ? dayjs(num) : dayjs.unix(num);
    }
    const d = dayjs(raw);
    return d.isValid() ? d : null;
  };

  const displayFormat = computed(() => {
    if (props.data?.options?.format) return props.data.options.format;
    return props.params?.type === 'datetime' ? 'YYYY-MM-DD HH:mm:ss' : 'YYYY-MM-DD';
  });

  const normalizeCalendarDate = (raw) => {
    if (!raw) return '';
    if (Array.isArray(raw) && raw.length >= 3) {
      const [y, m, d] = raw;
      return `${y}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
    }
    return String(raw).slice(0, 10);
  };

  const ensureCalendarYear = async (year) => {
    if (!linkCalendar.value || !year || loadedYears.has(year)) return;
    loadedYears.add(year);
    try {
      const list = await publicListWorkCalendarApi(year);
      const next = { ...workCalendarMap.value };
      (Array.isArray(list) ? list : []).forEach((item) => {
        const key = normalizeCalendarDate(item?.calendarDate);
        if (key) {
          next[key] = item;
        }
      });
      workCalendarMap.value = next;
    } catch {}
  };

  watch(
    () => [linkCalendar.value, props.data?.options?.defaultValue],
    () => {
      if (!linkCalendar.value) return;
      const d = parseToDayjs(props.data?.options?.defaultValue) || dayjs();
      ensureCalendarYear(d.year());
    },
    { immediate: true }
  );

  const selectedDayBadge = computed(() => {
    if (!linkCalendar.value || !props.data?.options?.defaultValue) return null;
    const raw = Array.isArray(props.data.options.defaultValue)
      ? props.data.options.defaultValue[0]
      : props.data.options.defaultValue;
    const d = parseToDayjs(raw);
    if (!d) return null;
    const dateStr = d.format('YYYY-MM-DD');
    const cfg = workCalendarMap.value[dateStr];
    if (cfg?.dayType === 1) {
      return { text: `${cfg.name || '法定节假日'} (休)`, color: '#e5484d' };
    }
    if (cfg?.dayType === 2) {
      return { text: `${cfg.name || '调休补班'} (班)`, color: '#246bfd' };
    }
    const wd = d.day();
    if (wd === 0 || wd === 6) {
      return { text: '周末 (休)', color: '#64748b' };
    }
    return null;
  });

  const calendarFormatter = (day) => {
    if (!day?.date) return day;
    const d = dayjs(day.date);
    if (d.isSame(dayjs(), 'day')) {
      day.topInfo = '今天';
      day.className = 'er-cal-today';
    }
    if (!linkCalendar.value) return day;
    ensureCalendarYear(d.year());
    const cfg = workCalendarMap.value[d.format('YYYY-MM-DD')];
    if (cfg?.dayType === 1) {
      day.bottomInfo = cfg.name ? `${cfg.name}(休)` : '休';
    } else if (cfg?.dayType === 2) {
      day.bottomInfo = '班';
    } else if (d.day() === 0 || d.day() === 6) {
      day.bottomInfo = '休';
    }
    return day;
  };

  watch(
    [() => props.params.type, () => props.data.options.defaultValue],
    (newVal) => {
      const parsed = parseToDayjs(Array.isArray(newVal[1]) ? newVal[1][0] : newVal[1]) || dayjs();
      currentDate.value = parsed.format('YYYY/MM/DD').split('/');
      currentTime.value = parsed.format('HH:mm:ss').split(':');
    },
    { immediate: true }
  );

  const currentValue = computed({
    get() {
      const raw = props.data?.options?.defaultValue;
      if (!raw || (Array.isArray(raw) && raw.length === 0)) return '';
      const fmt = displayFormat.value;
      if (props.params.type === 'dates' && Array.isArray(raw)) {
        return raw.map((e) => parseToDayjs(e)?.format(fmt) || '').filter(Boolean).join(', ');
      }
      if (props.params.type === 'daterange' && Array.isArray(raw)) {
        const start = parseToDayjs(raw[0])?.format(fmt) || '';
        const end = parseToDayjs(raw[1])?.format(fmt) || '';
        return start && end ? `${start} - ${end}` : '';
      }
      const d = parseToDayjs(raw);
      return d ? d.format(fmt) : '';
    },
    set(value) {
      if (props.params.type === 'date') {
        const d = parseToDayjs(value);
        props.data.options.defaultValue = d ? String(d.unix()) : '';
      } else if (props.params.type === 'dates') {
        props.data.options.defaultValue = value.map((e) => String(dayjs(e).unix()));
      } else if (props.params.type === 'daterange') {
        props.data.options.defaultValue = value.map((e) => String(dayjs(e).unix()));
      } else if (props.params.type === 'datetime') {
        const dateArr = Array.isArray(value?.[0]) ? value[0] : currentDate.value;
        const timeArr = Array.isArray(value?.[1]) ? value[1] : currentTime.value;
        const d = dayjs(`${dateArr.join('-')} ${timeArr.join(':')}`, 'YYYY-MM-DD HH:mm:ss');
        props.data.options.defaultValue = d.isValid() ? String(d.unix()) : '';
      }
    },
  });

  const onConfirm = (value) => {
    showPicker.value = false;
    if (props.params.type === 'date') {
      const picked = value?.selectedValues ? value.selectedValues.join('-') : (value instanceof Date ? dayjs(value).format('YYYY-MM-DD') : currentDate.value.join('-'));
      currentValue.value = picked;
    } else if (props.params.type === 'dates' || props.params.type === 'daterange') {
      currentValue.value = value;
    } else if (props.params.type === 'datetime') {
      const dateVals = Array.isArray(value) ? (value[0]?.selectedValues || value[0] || currentDate.value) : currentDate.value;
      const timeVals = Array.isArray(value) ? (value[1]?.selectedValues || value[1] || currentTime.value) : currentTime.value;
      currentValue.value = [dateVals, timeVals];
    }
  };

  const onCancel = () => {
    showPicker.value = false;
  };

  const onClear = () => {
    props.data.options.defaultValue = '';
    if (/^(dates|daterange)$/.test(props.params.type) && calendar.value?.reset) {
      calendar.value.reset();
    }
    element.value?.validate?.();
  };
  const openPicker = async () => {
    if (props.params?.disabled) return;
    const nativePick = typeof window !== 'undefined' ? window.__BPM_PICK_DATETIME__ : null;
    if (typeof nativePick === 'function') {
      const picked = await nativePick({
        mode: props.params?.type || 'date',
        value: props.data?.options?.defaultValue,
        linkWorkCalendar: props.data?.options?.linkWorkCalendar !== false,
        title: props.params?.label || props.params?.placeholder || '',
      });
      if (picked !== null && picked !== undefined) {
        props.data.options.defaultValue = picked;
        element.value?.$el?.dispatchEvent(new Event('change', { bubbles: true }));
        element.value?.validate?.();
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
    <template #input>
      <input v-if="!currentValue" :placeholder="params.placeholder" class="van-field__control" readonly type="text" />
      <span v-else class="van-field__control er-date-display">{{ currentValue }}</span>
    </template>
  </van-field>
  <div v-if="selectedDayBadge" class="px-4 pb-1 text-xs font-medium" :style="{ color: selectedDayBadge.color }">
    {{ selectedDayBadge.text }}
  </div>
  <van-popup v-if="params.type === 'date'" v-model:show="showPicker" teleport="body" round position="bottom" class="er-compact-picker-popup">
    <van-date-picker
      v-model="currentDate"
      :min-date="minPickerDate"
      :max-date="maxPickerDate"
      :title="t('er.form.selectDate')"
      @confirm="onConfirm"
      @cancel="onCancel"
    />
  </van-popup>
  <van-popup v-else-if="params.type === 'datetime'" v-model:show="showPicker" teleport="body" round position="bottom" class="er-compact-picker-popup">
    <van-picker-group :tabs="[t('er.form.selectDate'), t('er.form.selectTime')]" @confirm="onConfirm" @cancel="onCancel">
      <van-date-picker v-model="currentDate" :min-date="minPickerDate" :max-date="maxPickerDate" />
      <van-time-picker :columns-type="columnsType" v-model="currentTime" />
    </van-picker-group>
  </van-popup>
  <van-calendar
    ref="calendar"
    v-if="params.type === 'dates'"
    teleport="body"
    :style="{ height: '420px' }"
    v-bind="params"
    :formatter="calendarFormatter"
    v-model:show="showPicker"
    type="multiple"
    @confirm="onConfirm"
  />
  <van-calendar
    ref="calendar"
    v-if="params.type === 'daterange'"
    teleport="body"
    :style="{ height: '420px' }"
    v-bind="params"
    :formatter="calendarFormatter"
    v-model:show="showPicker"
    type="range"
    @confirm="onConfirm"
  />
</template>

<style scoped>
.er-date-display {
  color: var(--van-field-input-text-color, #1e293b);
}
:deep(.er-cal-today) {
  color: #2563eb;
  font-weight: 600;
}
:deep(.er-cal-today .van-calendar__top-info) {
  color: #2563eb;
  font-weight: 600;
}
</style>
<style>
.er-compact-picker-popup {
  max-height: 360px !important;
  overflow: hidden;
}
</style>
