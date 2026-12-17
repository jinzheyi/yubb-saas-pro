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
    title="流程修改"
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
import approvedContent from '@/views/bpm/approve/components/approvedContent.vue'
import ApprovedInfo from './approvedInfo.vue'

const approvedInfoRef = ref<any>(null)
const [registerModal, { setModalProps, closeModal }] = useModalInner(async (data) => {
  setModalProps({ confirmLoading: false, showOkBtn: false, okText: '提交', cancelText: '关闭'});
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
