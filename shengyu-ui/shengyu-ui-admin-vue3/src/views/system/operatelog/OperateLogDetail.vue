<template>
  <Dialog v-model="dialogVisible" :max-height="500" :scroll="true" :title="$t('ui.detail')" width="800">
    <el-descriptions :column="1" border>
      <el-descriptions-item :label="$t('ui.logKey')" min-width="120">
        {{ detailData.id }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.traceId')">
        {{ detailData.traceId }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0372')">
        {{ detailData.userId }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0370')">
        {{ detailData.userNickname }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0368')">
        {{ detailData.userIp }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0369')">
        {{ detailData.userAgent }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.operateModule')">
        {{ detailData.module }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.operateName')">
        {{ detailData.name }}
      </el-descriptions-item>
      <el-descriptions-item v-if="detailData.content" :label="$t('v.k0373')">
        {{ detailData.content }}
      </el-descriptions-item>
      <el-descriptions-item v-if="detailData.exts" :label="$t('v.k0374')">
        {{ detailData.exts }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0607')">
        {{ detailData.requestMethod }} {{ detailData.requestUrl }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0026')">
        {{ detailData.javaMethod }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0025')">
        {{ detailData.javaMethodArgs }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.operateTime')">
        {{ formatDate(detailData.startTime) }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.duration')">{{ detailData.duration }} ms</el-descriptions-item>
      <el-descriptions-item :label="$t('ui.operateResult')">
        <div v-if="detailData.resultCode === 0">{{ $t('v.k0465') }}</div>
        <div v-else>失败({{ detailData.resultCode }})</div>
      </el-descriptions-item>
      <el-descriptions-item v-if="detailData.resultCode === 0" :label="$t('ui.operateResult')">
        {{ detailData.resultData }}
      </el-descriptions-item>
      <el-descriptions-item v-if="detailData.resultCode > 0" :label="$t('v.k0221')">
        {{ detailData.resultMsg }}
      </el-descriptions-item>
    </el-descriptions>
  </Dialog>
</template>
<script lang="ts" setup>
import { formatDate } from '@/utils/formatTime'
import * as OperateLogApi from '@/api/system/operatelog'

defineOptions({ name: 'SystemOperateLogDetail' })

const dialogVisible = ref(false) // 弹窗的是否展示
const detailLoading = ref(false) // 表单的加载中
const detailData = ref({} as OperateLogApi.OperateLogVO) // 详情数据

/** 打开弹窗 */
const open = async (data: OperateLogApi.OperateLogVO) => {
  dialogVisible.value = true
  // 设置数据
  detailLoading.value = true
  try {
    detailData.value = data
  } finally {
    detailLoading.value = false
  }
}
defineExpose({ open }) // 提供 open 方法，用于打开弹窗
</script>
