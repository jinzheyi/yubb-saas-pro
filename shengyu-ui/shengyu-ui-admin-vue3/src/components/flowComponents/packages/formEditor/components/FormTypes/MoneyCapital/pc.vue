<script>
  export default {
    name: 'ErMoneyCapital',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { inject, watch } from 'vue';
  const props = defineProps(['data', 'params']);
  const ER = inject('Everright', null);

  const toChineseMoney = (n) => {
    const num = Number(n);
    if (!Number.isFinite(num)) return '';
    if (num === 0) return '零元整';
    const fraction = ['角', '分'];
    const digit = ['零', '壹', '贰', '叁', '肆', '伍', '陆', '柒', '捌', '玖'];
    const unit = [['元', '万', '亿'], ['', '拾', '佰', '仟']];
    const head = num < 0 ? '负' : '';
    let absNum = Math.abs(num);
    let s = '';
    for (let i = 0; i < fraction.length; i++) {
      s += (digit[Math.floor(absNum * 10 * Math.pow(10, i)) % 10] + fraction[i]).replace(/零./, '');
    }
    s = s || '整';
    absNum = Math.floor(absNum);
    for (let i = 0; i < unit[0].length && absNum > 0; i++) {
      let p = '';
      for (let j = 0; j < unit[1].length && absNum > 0; j++) {
        p = digit[absNum % 10] + unit[1][j] + p;
        absNum = Math.floor(absNum / 10);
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
      if (val !== undefined && val !== null && val !== '') {
        props.data.options.defaultValue = toChineseMoney(val);
      }
    },
    { immediate: true }
  );
</script>
<template>
  <el-input
    :model-value="data.options.defaultValue"
    readonly
    :placeholder="params?.placeholder || '自动转换大写金额'"
  />
</template>
