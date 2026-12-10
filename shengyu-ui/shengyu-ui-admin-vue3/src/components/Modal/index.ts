import { ref } from 'vue'
import BasicModal from './BasicModal.vue'

export { BasicModal }

export function useModal() {
  const modalRef = ref<any>(null)
  const openCallback = ref<((data?: any) => void) | null>(null)

  function register(instance: any, _uuid?: string, callback?: (data?: any) => void) {
    modalRef.value = instance
    if (callback) openCallback.value = callback
  }

  const methods = {
    openModal(visible = true, data?: any) {
      modalRef.value?.setModalProps({ visible })
      if (visible) {
        modalRef.value?.triggerOpenCallback?.(data)
        openCallback.value?.(data)
      }
    },
    closeModal() {
      modalRef.value?.setModalProps({ visible: false })
    },
    setModalProps(props: Record<string, any>) {
      modalRef.value?.setModalProps(props)
    }
  }

  return [register, methods] as const
}

export function useModalInner(callbackFn?: (data?: any) => void) {
  const modalRef = ref<any>(null)

  function register(instance: any) {
    modalRef.value = instance
    if (callbackFn) {
      instance?.setOpenCallback?.(callbackFn)
    }
  }

  const methods = {
    closeModal() {
      modalRef.value?.setModalProps({ visible: false })
    },
    setModalProps(props: Record<string, any>) {
      modalRef.value?.setModalProps(props)
    },
    triggerInner(data?: any) {
      callbackFn?.(data)
    }
  }

  return [register, methods] as const
}
