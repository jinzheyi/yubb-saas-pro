<script>
  import { ref, nextTick, watch, onBeforeUnmount, unref } from 'vue';
  import axios from 'axios';
  import { ElMessage } from 'element-plus';
  import SignaturePad from 'signature_pad';
  import Icon from '@/components/flowComponents/packages/icon';
  import utils from '@/components/flowComponents/packages/utils';
  import hooks from '@/components/flowComponents/packages/hooks';
  import { getUploadUrl, getUploadHeaders, parseUploadResponse } from '@/utils/upload';
  export default {
    name: 'ErSignature',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  const { t } = hooks.useI18n();
  const props = defineProps(['data', 'params']);
  const ns = hooks.useNamespace('FormTypesSignature_pc');
  const element = ref();
  const dialogVisible = ref(false);
  const showClear = ref(true);
  const url = ref('');
  const changed = ref(false);
  const loading = ref(false);
  let signaturePad = '';
  const resizeCanvas = () => {
    const canvas = element.value;
    const data = signaturePad.toData();
    const ratio = Math.max(window.devicePixelRatio || 1, 1);
    canvas.width = canvas.offsetWidth * ratio;
    canvas.height = canvas.offsetHeight * ratio;
    canvas.getContext('2d').scale(ratio, ratio);
    signaturePad.clear();
    signaturePad.fromData(data);
  };
  watch(
    () => props.data.options.penColor,
    (newVal) => {
      signaturePad && (signaturePad.penColor = newVal);
    }
  );
  // onBeforeUnmount(() => {
  //   window.removeEventListener('resize', resizeCanvas, false)
  // })
  const handleClear = () => {
    signaturePad.clear();
    showClear.value = true;
  };
  const init = () => {
    signaturePad = new SignaturePad(element.value, {
      penColor: props.data.options.penColor,
    });
    signaturePad.addEventListener('beginStroke', () => {
      showClear.value = false;
      changed.value = true;
    });
    resizeCanvas();
  };
  const handleOpen = () => {
    dialogVisible.value = true;
    nextTick(() => {
      init();
    });
  };
  const handleReOpen = () => {
    if (props.params.disabled) return false;
    dialogVisible.value = true;
    showClear.value = false;
    changed.value = false;
    nextTick(() => {
      init();
      loading.value = true;
      utils.filetoDataURL(props.data.options.defaultValue.url).then((e) => {
        signaturePad.fromDataURL(e);
        loading.value = false;
      });
    });
  };
  const handleCommit = async () => {
    if (!unref(changed)) {
      dialogVisible.value = false;
      return false;
    }
    loading.value = true;
    const form = new FormData();
    form.append('file', utils.dataURLtoFile(signaturePad.toDataURL(), 'signature.png'));
    try {
      const response = await axios.post(getUploadUrl(), form, {
        headers: {
          ...getUploadHeaders(),
          ...(props.data?.options?.headers || {}),
        },
      });
      const parsed = parseUploadResponse(response?.data, 'signature.png');
      if (!parsed) {
        throw new Error(response?.data?.msg || response?.data?.message || t('er.form.uploadFailed') || '签名上传失败');
      }
      props.data.options.defaultValue = parsed;
      dialogVisible.value = false;
    } catch (e) {
      ElMessage.error(e?.message || '签名上传失败');
    } finally {
      loading.value = false;
    }
  };
</script>
<template>
  <div :class="[ns.b()]">
    <template v-if="data.options.defaultValue">
      <el-image :src="data.options.defaultValue.url" :fit="'contain'" style="width: 100%; height: 100%" @click="handleReOpen" />
      <Icon v-if="!params.disabled" :class="[ns.e('clear')]" icon="delete" @click="data.options.defaultValue = ''" />
    </template>
    <div v-else :class="[ns.e('noData')]">
      <el-button text circle type="primary" icon="Edit" :disabled="params.disabled" @click="handleOpen">
        {{ t('er.form.addSignature') }}
      </el-button>
    </div>
  </div>
  <el-dialog
    v-model="dialogVisible"
    :title="t('er.form.addSignature')"
    width="900px"
    destroy-on-close
    :close-on-press-escape="false"
    :close-on-click-modal="false"
  >
    <div v-loading="loading">
      <canvas ref="element" :class="[ns.e('canvas')]"></canvas>
    </div>
    <template #footer>
      <span class="dialog-footer">
        <el-button :disabled="showClear" @click="handleClear">{{ t('er.public.reset') }}</el-button>
        <el-button :disabled="showClear" type="primary" @click="handleCommit">
          {{ t('er.form.useSignature') }}
        </el-button>
      </span>
    </template>
  </el-dialog>
</template>

<style scoped></style>
