<template>
  <el-dialog
    v-model="visible"
    :title="modalTitle"
    :width="width"
    :close-on-click-modal="false"
    @close="handleCancel"
  >
    <slot ></slot>
    <template v-if="showFooter" #footer>
      <slot name="footer">
        <el-button @click="handleCancel">取消</el-button>
        <el-button type="primary" :loading="confirmLoading" @click="handleOk">确定</el-button>
      </slot>
    </template>
  </el-dialog>
</template>

<script lang="ts" setup>
import { computed, onMounted, ref } from 'vue'

const props = withDefaults(
  defineProps<{
    title?: string
    width?: string | number
    showFooter?: boolean
  }>(),
  {
    title: '',
    width: '60%',
    showFooter: true
  }
)

const emit = defineEmits(['register', 'ok', 'cancel'])

const visible = ref(false)
const confirmLoading = ref(false)
const overrideTitle = ref('')

const modalTitle = computed(() => overrideTitle.value || props.title)
const openCallbackRef = ref<((data?: any) => void) | null>(null)

const methods = {
  setModalProps(modalProps: Record<string, any>) {
    if (modalProps.visible !== undefined) visible.value = !!modalProps.visible
    if (modalProps.open !== undefined) visible.value = !!modalProps.open
    if (modalProps.confirmLoading !== undefined) confirmLoading.value = !!modalProps.confirmLoading
    if (modalProps.title !== undefined) overrideTitle.value = modalProps.title
  },
  setOpenCallback(cb: (data?: any) => void) {
    openCallbackRef.value = cb
  },
  triggerOpenCallback(data?: any) {
    openCallbackRef.value?.(data)
  }
}

onMounted(() => {
  emit('register', methods, Date.now().toString())
})

const handleOk = () => emit('ok')
const handleCancel = () => {
  visible.value = false
  emit('cancel')
}
</script>
