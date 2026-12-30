<script>
  import { computed, onMounted, ref } from 'vue';
  import dayjs from 'dayjs';
  import hooks from '@/components/flowComponents/packages/hooks';
  import { publicListWorkCalendarApi } from '@/api/bpm/workCalendar';

  const calendarCache = new Map();
  const calendarPending = new Map();

  function normalizeCalendarDate(raw) {
    if (!raw) return '';
    if (Array.isArray(raw) && raw.length >= 3) {
      const [y, m, d] = raw;
      return `${y}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
    }
    return String(raw).slice(0, 10);
  }

  async function ensureYearCalendar(year) {
    if (calendarCache.has(year)) return calendarCache.get(year);
    if (calendarPending.has(year)) return calendarPending.get(year);
    const p = publicListWorkCalendarApi(year)
      .then((list) => {
        const map = {};
        (list || []).forEach((item) => {
          const key = normalizeCalendarDate(item?.calendarDate);
          if (key) {
            map[key] = { dayType: Number(item.dayType), name: item.name || '' };
          }
        });
        calendarCache.set(year, map);
        calendarPending.delete(year);
        return map;
      })
      .catch(() => {
        calendarPending.delete(year);
        return {};
      });
    calendarPending.set(year, p);
    return p;
  }

  export default {
    name: 'er-date',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  const props = defineProps(['data', 'params']);
  const ns = hooks.useNamespace('FormTypesDate_pc');
  const linkCalendar = computed(() => Boolean(props.data?.options?.linkWorkCalendar));
  const calendarVersion = ref(0);

  onMounted(async () => {
    if (!linkCalendar.value) return;
    const nowYear = new Date().getFullYear();
    await Promise.all([
      ensureYearCalendar(nowYear - 1),
      ensureYearCalendar(nowYear),
      ensureYearCalendar(nowYear + 1),
    ]);
    calendarVersion.value++;
  });

  const getCellMeta = (cell) => {
    if (!linkCalendar.value || !cell) return null;
    // trigger reactivity when calendar loads
    void calendarVersion.value;
    const d = cell.dayjs ? cell.dayjs : dayjs(cell.date);
    if (!d || !d.isValid()) return null;
    const dateKey = d.format('YYYY-MM-DD');
    const yearMap = calendarCache.get(d.year()) || {};
    const cfg = yearMap[dateKey];
    if (cfg) {
      if (cfg.dayType === 1) return { tag: '休', cls: 'is-holiday', title: cfg.name || '法定节假日' };
      if (cfg.dayType === 2) return { tag: '班', cls: 'is-makeup', title: cfg.name || '调休补班' };
      return null;
    }
    const dow = d.day();
    if (dow === 0 || dow === 6) {
      return { tag: '休', cls: 'is-weekend', title: '周末' };
    }
    return null;
  };
</script>
<template>
  <el-date-picker :class="[ns.b()]" v-model="data.options.defaultValue" v-bind="params">
    <template v-if="linkCalendar" #default="cell">
      <div
        class="er-cal-cell"
        :class="[
          getCellMeta(cell)?.cls,
          {
            'is-today': cell?.type === 'today',
            'is-selected': cell?.isSelected,
          },
        ]"
        :title="getCellMeta(cell)?.title || (cell?.type === 'today' ? '今天' : '')"
      >
        <span class="er-cal-text">{{ cell.text }}</span>
        <span v-if="getCellMeta(cell)" class="er-cal-badge">{{ getCellMeta(cell).tag }}</span>
      </div>
    </template>
  </el-date-picker>
</template>

<style scoped>
.er-cal-cell {
  position: relative;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 28px;
  height: 28px;
  border-radius: 50%;
  box-sizing: border-box;
  transition: background-color 0.15s, border-color 0.15s;
}
.er-cal-cell.is-today {
  border: 1.5px solid var(--el-color-primary);
  background: color-mix(in srgb, var(--el-color-primary) 16%, transparent);
  color: var(--el-color-primary);
  font-weight: 700;
}
.er-cal-cell.is-selected {
  background: var(--el-color-primary);
  border-color: var(--el-color-primary);
  color: #ffffff !important;
  font-weight: 700;
}
.er-cal-cell.is-selected .er-cal-badge {
  background: rgba(255, 255, 255, 0.22);
  color: #ffffff;
}
.er-cal-badge {
  position: absolute;
  top: -2px;
  right: -4px;
  font-size: 9px;
  line-height: 12px;
  padding: 0 2px;
  border-radius: 3px;
  font-weight: 600;
}
.er-cal-cell.is-holiday .er-cal-badge {
  color: #dc2626;
  background: rgba(220, 38, 38, 0.12);
}
.er-cal-cell.is-makeup .er-cal-badge {
  color: #2563eb;
  background: rgba(37, 99, 235, 0.14);
}
.er-cal-cell.is-weekend .er-cal-badge {
  color: #94a3b8;
}
</style>
