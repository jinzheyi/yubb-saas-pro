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
  const currentDate = ref('');
  const currentTime = ref('');
  const calendar = ref();
  const element = ref();
  const columnsType = ['hour', 'minute', 'second'];
  const linkCalendar = computed(() => Boolean(props.data?.options?.linkWorkCalendar));
  const workCalendarMap = ref({});
  const loadedYears = new Set();

  const ensureCalendarYear = async (year) => {
    if (!linkCalendar.value || !year || loadedYears.has(year)) return;
    loadedYears.add(year);
    try {
      const list = await publicListWorkCalendarApi(year);
      const next = { ...workCalendarMap.value };
      (Array.isArray(list) ? list : []).forEach((item) => {
        if (item?.calendarDate) {
          next[String(item.calendarDate).slice(0, 10)] = item;
        }
      });
      workCalendarMap.value = next;
    } catch {}
  };

  watch(
    () => [linkCalendar.value, props.data?.options?.defaultValue],
    () => {
      if (!linkCalendar.value) return;
      const curYear = props.data?.options?.defaultValue
        ? dayjs.unix(props.data.options.defaultValue).year()
        : dayjs().year();
      ensureCalendarYear(curYear);
    },
    { immediate: true }
  );

  const selectedDayBadge = computed(() => {
    if (!linkCalendar.value || !props.data?.options?.defaultValue) return null;
    const raw = Array.isArray(props.data.options.defaultValue)
      ? props.data.options.defaultValue[0]
      : props.data.options.defaultValue;
    if (!raw) return null;
    const d = dayjs.unix(raw);
    if (!d.isValid()) return null;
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
      if (newVal[0] === 'date') {
        currentDate.value = (newVal[1] ? dayjs.unix(newVal[1]) : dayjs()).format('YYYY/MM/DD').split('/');
      } else if (newVal[0] === 'datetime') {
        let date = '';
        if (newVal[1]) {
          date = dayjs.unix(newVal[1]);
        } else {
          date = dayjs();
        }
        currentDate.value = date.format('YYYY/MM/DD').split('/');
        currentTime.value = date.format('HH:mm:ss').split(':');
      }
    },
    {
      immediate: true,
    }
  );
  const currentValue = computed({
    get() {
      let result = '';
      if (props.data.options.defaultValue) {
        if (props.params.type === 'date') {
          result = dayjs.unix(props.data.options.defaultValue).format(props.data.options.format);
        } else if (props.params.type === 'dates') {
          result = props.data.options.defaultValue.map((e) => dayjs.unix(e).format(props.data.options.format)).join(',');
        } else if (props.params.type === 'daterange') {
          const [start, end] = props.data.options.defaultValue;
          result = `${dayjs.unix(start).format(props.data.options.format)} - ${dayjs.unix(end).format(props.data.options.format)}`;
        } else if (props.params.type === 'datetime') {
          result = dayjs.unix(props.data.options.defaultValue).format(props.data.options.format);
        }
      }
      return result;
    },
    set(value) {
      if (props.params.type === 'date') {
        props.data.options.defaultValue = String(dayjs(value).unix());
      } else if (props.params.type === 'dates') {
        props.data.options.defaultValue = value.map((e) => String(dayjs(e).unix()));
      } else if (props.params.type === 'daterange') {
        props.data.options.defaultValue = value.map((e) => String(dayjs(e).unix()));
      } else if (props.params.type === 'datetime') {
        props.data.options.defaultValue = String(dayjs(`${value[0].join('/')} ${value[1].join(':')}`, 'YYYY/MM/DD HH:mm:ss').unix());
      }
    },
  });
  const onConfirm = (value) => {
    showPicker.value = false;
    if (props.params.type === 'date') {
      currentValue.value = value instanceof Date ? dayjs(value).format('YYYY-MM-DD') : currentDate.value.join('-');
    } else if (props.params.type === 'dates') {
      currentValue.value = value;
    } else if (props.params.type === 'daterange') {
      currentValue.value = value;
    } else if (props.params.type === 'datetime') {
      currentValue.value = [value[0].selectedValues, value[1].selectedValues];
    }
  };
  const onCancel = () => {
    showPicker.value = false;
  };
  const onClear = () => {
    props.data.options.defaultValue = '';
    if (/^(dates|daterange)$/.test(props.params.type)) {
      calendar.value.reset();
    }
    element.value.validate();
  };
</script>
<template>
  <van-field ref="element" readonly v-model="currentValue" v-bind="params" @click="!params.disabled && (showPicker = true)">
    <template v-if="!params.disabled && currentValue && params.clearable" #button>
      <van-icon @click.stop="onClear" name="clear" />
    </template>
    <template #input>
      <input v-if="!data.options.defaultValue" :placeholder="params.placeholder" class="van-field__control" readonly type="text" />
      <template v-else>
        {{ currentValue }}
      </template>
    </template>
  </van-field>
  <div v-if="selectedDayBadge" class="px-4 pb-1 text-xs font-medium" :style="{ color: selectedDayBadge.color }">
    {{ selectedDayBadge.text }}
  </div>
  <van-calendar
    v-if="params.type === 'date' && linkCalendar"
    v-model:show="showPicker"
    :show-confirm="false"
    :default-date="props.data?.options?.defaultValue ? dayjs.unix(props.data.options.defaultValue).toDate() : new Date()"
    :min-date="new Date(2000, 0, 1)"
    :max-date="new Date(2100, 11, 31)"
    :formatter="calendarFormatter"
    @confirm="onConfirm"
  />
  <van-popup v-else-if="params.type === 'date'" v-model:show="showPicker" round position="bottom">
    <van-date-picker v-bind="params" @confirm="onConfirm" @cancel="onCancel" v-model="currentDate" />
  </van-popup>
  <van-popup v-if="params.type === 'datetime'" v-model:show="showPicker" round position="bottom">
    <van-picker-group v-if="params.type === 'datetime'" :tabs="[t('er.form.selectDate'), t('er.form.selectTime')]" @confirm="onConfirm" @cancel="onCancel">
      <van-date-picker v-model="currentDate" v-bind="params" />
      <van-time-picker :columns-type="columnsType" v-model="currentTime" />
    </van-picker-group>
  </van-popup>
  <van-calendar ref="calendar" v-if="params.type === 'dates'" v-bind="params" :formatter="calendarFormatter" v-model:show="showPicker" type="multiple" @confirm="onConfirm" />
  <van-calendar ref="calendar" v-if="params.type === 'daterange'" v-bind="params" :formatter="calendarFormatter" v-model:show="showPicker" type="range" @confirm="onConfirm" />
</template>

<style scoped>
:deep(.er-cal-today) {
  color: #2563eb;
  font-weight: 600;
}
:deep(.er-cal-today .van-calendar__top-info) {
  color: #2563eb;
  font-weight: 600;
}
</style>
