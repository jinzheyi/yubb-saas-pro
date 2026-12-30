<template>
  <el-dialog
    v-model="visible"
    title="我的电子签章"
    width="720px"
    append-to-body
    destroy-on-close
  >
    <div class="mb-4 flex items-center justify-between rounded-lg bg-[var(--el-fill-color-light)] px-3 py-2 text-xs text-[var(--el-text-color-secondary)]">
      <span>配置个人手写签名后，在需要签章的审批节点可自动带出默认签名或临时手写。</span>
      <el-button type="primary" size="small" @click="openPad">+ 新增手写签名</el-button>
    </div>

    <div v-loading="loading" class="grid grid-cols-1 gap-3 sm:grid-cols-2">
      <div
        v-for="item in list"
        :key="item.id"
        class="flex flex-col justify-between rounded-lg border p-3 transition"
        :class="item.isDefault ? 'border-[var(--el-color-primary)] bg-[var(--el-color-primary-light-9)]' : 'border-[var(--el-border-color)] bg-[var(--el-bg-color-overlay)]'"
      >
        <div class="mb-2 flex items-center justify-between">
          <span class="text-sm font-medium text-[var(--el-text-color-primary)]">{{ item.name }}</span>
          <el-tag v-if="item.isDefault" size="small" type="primary">默认签章</el-tag>
        </div>
        <div class="flex h-24 items-center justify-center rounded border border-dashed border-[var(--el-border-color)] bg-slate-100 p-2">
          <img :src="item.imageUrl" :alt="item.name" class="max-h-20 max-w-full object-contain" />
        </div>
        <div class="mt-2.5 flex justify-end gap-2">
          <el-button v-if="!item.isDefault" link type="primary" size="small" @click="handleSetDefault(item.id!)">
            设为默认
          </el-button>
          <el-popconfirm title="确认删除该签章？" @confirm="handleDelete(item.id!)">
            <template #reference>
              <el-button link type="danger" size="small">删除</el-button>
            </template>
          </el-popconfirm>
        </div>
      </div>
    </div>
    <el-empty v-if="!loading && !list.length" description="暂无个人电子签章，点击右上角新增" :image-size="72" />

    <!-- 手写签章画板子弹窗 -->
    <el-dialog
      v-model="padVisible"
      title="新增手写电子签章"
      width="560px"
      append-to-body
      destroy-on-close
    >
      <el-form label-position="top">
        <el-form-item label="签章名称">
          <el-input v-model="newName" placeholder="例如：默认手写签名" maxlength="30" />
        </el-form-item>
        <el-form-item label="手写签名（透明底 PNG，直接手绘）">
          <div class="w-full rounded-lg border border-slate-300 bg-white">
            <canvas ref="canvasRef" class="h-[200px] w-full cursor-crosshair"></canvas>
          </div>
          <div class="mt-2 flex w-full items-center justify-between">
            <el-checkbox v-model="setAsDefault">设为默认签章</el-checkbox>
            <el-button size="small" @click="clearCanvas">重写</el-button>
          </div>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="padVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="savePad">保存签章</el-button>
      </template>
    </el-dialog>
  </el-dialog>
</template>

<script setup lang="ts">
import { ref, nextTick } from 'vue';
import axios from 'axios';
import SignaturePad from 'signature_pad';
import { ElMessage } from 'element-plus';
import { getUploadUrl, getUploadHeaders, parseUploadResponse } from '@/utils/upload';
import {
  getMySignaturesApi,
  saveMySignatureApi,
  deleteMySignatureApi,
  setDefaultSignatureApi,
  type BpmUserSignatureVO,
} from '@/api/bpm/signature';

const visible = ref(false);
const loading = ref(false);
const list = ref<BpmUserSignatureVO[]>([]);

const padVisible = ref(false);
const saving = ref(false);
const newName = ref('默认手写签名');
const setAsDefault = ref(true);
const canvasRef = ref<HTMLCanvasElement>();
let signaturePad: SignaturePad | null = null;

const loadList = async () => {
  loading.value = true;
  try {
    list.value = (await getMySignaturesApi()) || [];
  } finally {
    loading.value = false;
  }
};

const open = () => {
  visible.value = true;
  loadList();
};

const openPad = () => {
  newName.value = '默认手写签名';
  setAsDefault.value = list.value.length === 0;
  padVisible.value = true;
  nextTick(() => {
    const canvas = canvasRef.value;
    if (!canvas) return;
    const ratio = Math.max(window.devicePixelRatio || 1, 1);
    canvas.width = canvas.offsetWidth * ratio;
    canvas.height = canvas.offsetHeight * ratio;
    canvas.getContext('2d')?.scale(ratio, ratio);
    signaturePad = new SignaturePad(canvas, { penColor: '#111827' });
  });
};

const clearCanvas = () => {
  signaturePad?.clear();
};

const dataURLtoFile = (dataurl: string, filename: string) => {
  const arr = dataurl.split(',');
  const mimeMatch = arr[0].match(/:(.*?);/);
  const mime = mimeMatch ? mimeMatch[1] : 'image/png';
  const bstr = atob(arr[1]);
  let n = bstr.length;
  const u8arr = new Uint8Array(n);
  while (n--) u8arr[n] = bstr.charCodeAt(n);
  return new File([u8arr], filename, { type: mime });
};

const savePad = async () => {
  if (!signaturePad || signaturePad.isEmpty()) {
    ElMessage.warning('请先手写签名');
    return;
  }
  saving.value = true;
  try {
    const formData = new FormData();
    formData.append('file', dataURLtoFile(signaturePad.toDataURL('image/png'), 'signature.png'));
    const res = await axios.post(getUploadUrl(), formData, { headers: getUploadHeaders() });
    const parsed = parseUploadResponse(res?.data, 'signature.png');
    if (!parsed?.url) {
      throw new Error('签名图片上传失败');
    }
    await saveMySignatureApi({
      name: newName.value.trim() || '我的手写签名',
      signType: 1,
      imageUrl: parsed.url,
      isDefault: setAsDefault.value,
    });
    ElMessage.success('签章保存成功');
    padVisible.value = false;
    await loadList();
  } catch (e: any) {
    ElMessage.error(e?.message || '保存失败');
  } finally {
    saving.value = false;
  }
};

const handleSetDefault = async (id: number) => {
  await setDefaultSignatureApi(id);
  ElMessage.success('已设为默认签章');
  loadList();
};

const handleDelete = async (id: number) => {
  await deleteMySignatureApi(id);
  ElMessage.success('已删除');
  loadList();
};

defineExpose({ open });
</script>
