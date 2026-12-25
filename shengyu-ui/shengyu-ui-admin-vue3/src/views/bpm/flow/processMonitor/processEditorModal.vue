<!--
 * @Description: 
 * @Author: 
 * @Date: 2026-01-13 16:52:34
-->
<template>
  <BasicModal
    v-bind="$attrs"
    @register="registerModal"
    destroyOnClose
    :title="$t('bpm.k0881')"
    :width="1600"
    :maxHeight="'80vh'"
    :minHeight="500"
    @ok="handleSubmit"
    :maskClosable="false"
  >
    <ApprovedInfo ref="approvedInfoRef"/>
  </BasicModal>
</template>
<script lang="ts" setup>
  import { ref, nextTick } from 'vue'
import { BasicModal, useModal, useModalInner } from "@/components/Modal";
import ApprovedInfo from './approvedInfo.vue'
import { bt } from '@/utils/bpmI18n'

const approvedInfoRef = ref<any>(null)
const [registerModal, { setModalProps, closeModal }] = useModalInner(async (data) => {
  setModalProps({ confirmLoading: false, showOkBtn: false, okText: bt('bpm.k0692'), cancelText: bt('bpm.k0193')});
  await nextTick()
  if (approvedInfoRef.value) {
    approvedInfoRef.value.setData(data.record)
  } else {
    setTimeout(() => {
      approvedInfoRef.value?.setData(data.record)
    }, 50)
  }

});

const handleSubmit = () => {
};
</script>
