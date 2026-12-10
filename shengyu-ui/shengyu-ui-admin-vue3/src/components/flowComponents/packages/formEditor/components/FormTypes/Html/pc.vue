<script>
  import hooks from '@/components/flowComponents/packages/hooks';
  // import * as dd from '/external/ckeditor5/build/ckeditor.js'
  // import CKEDITOR from '/external/ckeditor5/build/ckeditor.js'
  // import { component } from '@ckeditor/ckeditor5-vue'
  import CKEditor from '@/components/flowComponents/packages/ckeditor';
  export default {
    name: 'er-html',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  const props = defineProps(['data', 'params']);
  const han = () => {
    // console.log(123123123123)
  };
</script>
<template>
  <CKEditor v-model="data.options.defaultValue" style="width: 100px" @ready="han" v-bind="params"/>
</template>

<style scoped></style>
