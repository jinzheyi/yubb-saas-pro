<template>
  <Dialog v-model="dialogVisible" :max-height="500" :scroll="true" :title="$t('ui.detail')" width="800">
    <el-descriptions :column="1" border>
      <el-descriptions-item :label="$t('ui.logKey')" min-width="120">
        {{ detailData.id }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.traceId')">
        {{ detailData.traceId }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.appName')">
        {{ detailData.applicationName }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0492')">
        {{ detailData.userId }}
        <dict-tag :type="DICT_TYPE.USER_TYPE" :value="detailData.userType" />
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.userIp')">
        {{ detailData.userIp }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0491')">
        {{ detailData.userAgent }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0608')">
        {{ detailData.requestMethod }} {{ detailData.requestUrl }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0609')">
        {{ detailData.requestParams }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('ui.requestTime')">
        {{ formatDate(detailData.beginTime) }} ~ {{ formatDate(detailData.endTime) }}
      </el-descriptions-item>
      <el-descriptions-item :label="$t('v.k0613')">{{ detailData.duration }} ms</el-descriptions-item>
      <el-descriptions-item :label="$t('ui.operateResult')">
        <div v-if="detailData.resultCode === 0">{{ $t('v.k0465') }}</div>
        <div v-else-if="detailData.resultCode > 0"
          >失败 | {{ detailData.resultCode }} | {{ detailData.resultMsg }}
        </div>
      </el-descriptions-item>
    </el-descriptions>
  </Dialog>
</template>

<script lang="ts" setup>
import { DICT_TYPE } from '@/utils/dict'
import { formatDate } from '@/utils/formatTime'
import * as ApiAccessLog from '@/api/infra/apiAccessLog'

defineOptions({ name: 'ApiAccessLogDetail' })

const dialogVisible = ref(false) // 弹窗的是否展示
const detailLoading = ref(false) // 表单地加载中
const detailData = ref() // 详情数据

/** 打开弹窗 */
const open = async (data: ApiAccessLog.ApiAccessLogVO) => {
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
