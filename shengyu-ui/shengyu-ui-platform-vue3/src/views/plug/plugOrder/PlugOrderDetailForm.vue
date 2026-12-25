<template>
  <Dialog v-model="dialogVisible" :title="$t('v.k0366')" width="50%">
    <el-form :model="plugOrder">
      <el-form-item :label="$t('ui.orderNo')">
        <span>{{ plugOrder.orderNo }}</span>
      </el-form-item>
      <el-form-item :label="$t('ui.tenantId')">
        <span>{{ plugOrder.tenantId }}</span>
      </el-form-item>
      <el-form-item :label="$t('v.k0248')">
        <span>{{ plugOrder.userIp }}</span>
      </el-form-item>
      <el-form-item :label="$t('v.k0253')">
        <span>{{ plugOrder.userId }}</span>
      </el-form-item>
      <el-form-item :label="$t('v.k0592')">
        <span>{{ formatDate(plugOrder.createTime) }}</span>
      </el-form-item>
      <el-form-item :label="$t('v.k0244')">
        <span>{{ formatDate(plugOrder.successTime) }}</span>
      </el-form-item>
      <el-form-item :label="$t('ui.orderStatus')">
        <dict-tag :type="DICT_TYPE.PLUG_ORDER_STATUS" :value="plugOrder.orderStatus" />
      </el-form-item>
      <el-form-item :label="$t('v.k0593')">
        <span v-if="plugOrder.totalPrice != null" class="order-price">¥{{ (plugOrder.totalPrice / 100).toFixed(2) }}</span>
        <span v-else>—</span>
      </el-form-item>
      <el-form-item :label="$t('v.k0243')">
        <span>{{ plugOrder.auditNote }}</span>
      </el-form-item>
      <el-form-item :label="$t('v.k0591')">
        <span>{{ plugOrder.note }}</span>
      </el-form-item>
      <el-table :data="plugOrder.itemRespVOS" style="width: 100%">
        <el-table-column prop="id" :label="$t('v.k0594')" />
        <el-table-column prop="appPic" :label="$t('v.k0296')">
          <!-- 图片的显示 -->
          <template #default="scope">
            <img :src="scope.row.appPic" min-width="70" height="70" />
          </template>
        </el-table-column>
        <el-table-column prop="appName" :label="$t('ui.appName')" />
        <el-table-column prop="appSn" :label="$t('v.k0298')" />
        <el-table-column :label="$t('v.k0597')">
          <template #default="scope">
            {{ { 0: '半年', 1: '一年', 2: '长期' }[scope.row.durationType] ?? '—' }}
          </template>
        </el-table-column>
        <el-table-column :label="$t('v.k0085')">
          <template #default="scope">
            <span v-if="scope.row.price != null">{{ (scope.row.price / 100).toFixed(2) }}</span>
            <span v-else>—</span>
          </template>
        </el-table-column>
      </el-table>
    </el-form>
    <template #footer>
      <el-button @click="dialogVisible = false">{{ $t('v.k0173') }}</el-button>
    </template>
  </Dialog>
</template>
<style scoped>
.order-price {
  color: var(--el-color-danger);
  font-weight: 600;
}
</style>
<script lang="ts" setup>
import { DICT_TYPE } from '@/utils/dict'
import * as PlugOrderApi from '@/api/plug/plugOrder'
import { formatDate } from '@/utils/formatTime'

defineOptions({ name: 'PlugOrderDetailForm' })

const { t } = useI18n() // 国际化
const message = useMessage() // 消息弹窗
const dialogVisible = ref(false) // 弹窗的是否展示
const dialogTitle = ref('') // 弹窗的标题
const formLoading = ref(false) // 表单的加载中：1）修改时的数据加载；2）提交的按钮禁用

// 详情
const plugOrder = ref({
  id: undefined,
  orderNo: '',
  tenantId: '',
  orderStatus: undefined,
  auditNote: '',
  userIp: '',
  userId: undefined,
  successTime: undefined,
  note: '',
  createTime: undefined,
  itemRespVOS: []
})

const getPlugOrder = async (id: number) => {
  dialogVisible.value = true
  formLoading.value = true
  try {
    const data = await PlugOrderApi.getPlugOrder(id)
    plugOrder.value = data
  } finally {
    formLoading.value = false
  }
}
defineExpose({ getPlugOrder }) // 提供 getPlugOrder 方法，用于打开弹窗
</script>
