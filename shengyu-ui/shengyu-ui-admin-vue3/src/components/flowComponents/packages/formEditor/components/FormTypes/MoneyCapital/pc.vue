<script>
  export default {
    name: 'ErMoneyCapital',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { inject, watch } from 'vue';
import { bt } from '@/utils/bpmI18n'
  const props = defineProps(['data', 'params']);
  const ER = inject('Everright', null);

  const toChineseMoney = (n) => {
    const num = Number(n);
    if (!Number.isFinite(num)) return '';
    const totalCents = Math.round(Math.abs(num) * 100);
    if (totalCents === 0) return bt('bpm.k1447');
    const digit = ['零', '壹', '贰', '叁', '肆', '伍', '陆', '柒', '捌', '玖'];
    const unit = [['元', '万', '亿'], ['', '拾', '佰', '仟']];
    const head = num < 0 ? '负' : '';
    const jiao = Math.floor((totalCents % 100) / 10);
    const fen = totalCents % 10;
    let s = '';
    if (jiao > 0) s += digit[jiao] + '角';
    if (fen > 0) s += digit[fen] + '分';
    s = s || '整';
    let yuan = Math.floor(totalCents / 100);
    if (yuan === 0) {
      return head + s;
    }
    for (let i = 0; i < unit[0].length && yuan > 0; i++) {
      let p = '';
      for (let j = 0; j < unit[1].length && yuan > 0; j++) {
        p = digit[yuan % 10] + unit[1][j] + p;
        yuan = Math.floor(yuan / 10);
      }
      s = p.replace(/(零.)*零$/, '').replace(/^$/, '零') + unit[0][i] + s;
    }
    return head + s.replace(/(零.)*零元/, '元').replace(/(零.)+/g, '零').replace(/^整$/, '零元整');
  };

  watch(
    () => {
      const targetKey = props.data?.options?.sourceField;
      const fields = ER?.state?.fields || [];
      const found = fields.find((f) => f.key === targetKey || f.id === targetKey);
      return found?.options?.defaultValue;
    },
    (val) => {
      if (props.params?.disabled || ER?.state?.mode === 'edit') return;
      if (val !== undefined && val !== null && val !== '') {
        props.data.options.defaultValue = toChineseMoney(val);
      } else {
        props.data.options.defaultValue = '';
      }
    },
    { immediate: true }
  );
</script>
<template>
  <el-input
    :model-value="data.options.defaultValue"
    readonly
    :placeholder="params?.placeholder || $t('bpm.k1092')"
  />
</template>
