<template>
  <Dialog v-model="dialogVisible" :title="$t('ui.jobDetail')" width="700px">
    <el-descriptions :column="1" border>
      <el-descriptions-item :label="$t('ui.logId')" min-width="60">
        {{ detailData.id }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.jobId')">
        {{ detailData.jobId }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.jobHandlerName')">
        {{ detailData.handlerName }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.jobHandlerParam')">
        {{ detailData.handlerParam }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0544')">
        {{ detailData.executeIndex }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0330')">
        {{ formatDate(detailData.beginTime) + ' ~ ' + formatDate(detailData.endTime) }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.duration')">
        {{ detailData.duration + ' 毫秒' }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.jobStatus')">
        <dict-tag :type="DICT_TYPE.INFRA_JOB_LOG_STATUS" :value="detailData.status" />
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0331')">
        {{ detailData.duration + ' result' }}
      </el-descriptions-item>
    </el-descriptions>
  </Dialog>
</template>
<script lang="ts" setup>
import { DICT_TYPE } from '@/utils/dict'
import { formatDate } from '@/utils/formatTime'
import * as JobLogApi from '@/api/infra/jobLog'

defineOptions({ name: 'JobLogDetail' })

const dialogVisible = ref(false) // 弹窗的是否展示
const detailLoading = ref(false) // 表单的加载中
const detailData = ref({}) // 详情数据

/** 打开弹窗 */
const open = async (id: number) => {
  dialogVisible.value = true
  // 查看，设置数据
  if (id) {
    detailLoading.value = true
    try {
      detailData.value = await JobLogApi.getJobLog(id)
    } finally {
      detailLoading.value = false
    }
  }
}
defineExpose({ open }) // 提供 open 方法，用于打开弹窗
</script>
