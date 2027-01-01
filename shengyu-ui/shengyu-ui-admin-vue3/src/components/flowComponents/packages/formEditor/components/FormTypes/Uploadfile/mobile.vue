<script>
  import { ref, nextTick, watch } from 'vue';
  import { showToast } from 'vant';
  import axios from 'axios';
  import _ from 'lodash-es';
  import hooks from '@/components/flowComponents/packages/hooks';
  import utils from '@/components/flowComponents/packages/utils';
  import { getUploadUrl, getUploadHeaders, parseUploadResponse } from '@/utils/upload';
  export default {
    name: 'er-uploadfile',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  const { t } = hooks.useI18n();
  const props = defineProps(['data', 'params']);
  const IMAGE_EXT_REG = /\.(png|jpe?g|gif|webp|bmp|svg)(\?.*)?$/i;
  const normalizeFileItems = (arr) =>
    arr.map((item) => {
      if (!item || typeof item !== 'object') return item;
      const url = String(item.url || '');
      const name = String(item.name || '');
      const isImg = item.isImage === true || IMAGE_EXT_REG.test(url) || IMAGE_EXT_REG.test(name);
      return isImg ? { ...item, isImage: true } : { ...item };
    });
  const fileList = ref(Array.isArray(props.data.options.defaultValue) ? normalizeFileItems(_.cloneDeep(props.data.options.defaultValue)) : []);
  watch(
    () => props.data.options.defaultValue,
    (arr) => {
      const normalized = Array.isArray(arr) ? arr : [];
      const cur = fileList.value.map((e) => ({ name: e.name, url: e.url }));
      const next = normalized.map((e) => ({ name: e.name, url: e.url }));
      if (!_.isEqual(cur, next)) {
        fileList.value = normalizeFileItems(_.cloneDeep(normalized));
      }
    },
    { deep: true }
  );
  const afterRead = async (file) => {
    const files = Array.isArray(file) ? file : [file];
    if (!Array.isArray(props.data.options.defaultValue)) {
      props.data.options.defaultValue = [];
    }
    for (const item of files) {
      item.status = 'uploading';
      item.message = t('er.form.uploading');
      const form = new FormData();
      form.append('file', item.file);
      try {
        const response = await axios.post(getUploadUrl(), form, {
          headers: {
            ...getUploadHeaders(),
            ...(props.data?.options?.headers || {}),
          },
        });
        const parsed = parseUploadResponse(response?.data, item.file?.name || item.name);
        if (!parsed) {
          throw new Error(response?.data?.msg || response?.data?.message || t('er.form.uploadFailed') || '上传失败');
        }
        item.status = '';
        item.message = '';
        item.url = parsed.url;
        item.response = {
          data: [parsed],
        };
        props.data.options.defaultValue.push(parsed);
      } catch (e) {
        item.status = 'failed';
        item.message = t('er.form.uploadFailed');
        showToast(e?.message || t('er.form.uploadFailed') || '上传失败');
      }
    }
  };
  const handleDel = (file) => {
    const url = file.response?.data?.[0]?.url || file.url;
    if (!Array.isArray(props.data.options.defaultValue)) return;
    const idx = props.data.options.defaultValue.findIndex((e) => e.url === url);
    if (idx >= 0) {
      props.data.options.defaultValue.splice(idx, 1);
    }
  };
</script>
<template>
  <van-field readonly v-bind="params">
    <template #input>
      <van-uploader v-bind="params" v-model="fileList" :after-read="afterRead" @delete="handleDel" />
    </template>
  </van-field>
</template>
