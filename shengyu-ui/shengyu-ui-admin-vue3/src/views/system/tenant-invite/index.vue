<template>
  <ContentWrap>
    <el-button v-hasPermi="['system:user:create']" type="primary" @click="dialogVisible = true"><Icon icon="ep:plus" class="mr-5px" />{{ $t('v.k0399') }}</el-button>
    <el-table :data="invites" class="mt-16px"><el-table-column prop="name" :label="$t('ui.name')" /><el-table-column prop="inviteCode" :label="$t('v.k0774')" /><el-table-column prop="usedCount" :label="$t('v.k0271')" /><el-table-column :label="$t('ui.status')"><template #default="{ row }"><el-tag :type="row.status === 0 ? 'success' : 'info'">{{ row.status === 0 ? '启用' : '已停用' }}</el-tag></template></el-table-column><el-table-column :label="$t('ui.actions')"><template #default="{ row }"><el-button v-if="row.status === 0" v-hasPermi="['system:user:create']" link type="danger" @click="disable(row.id)">{{ $t('v.k0114') }}</el-button></template></el-table-column></el-table>
  </ContentWrap>
  <ContentWrap class="mt-16px"><template #header><span>{{ $t('v.k0151') }}</span></template><el-table :data="applies"><el-table-column prop="saasUserId" :label="$t('v.k0503')" /><el-table-column prop="status" :label="$t('ui.status')"><template #default="{ row }">{{ ['待审批', '已通过', '已拒绝'][row.status] }}</template></el-table-column><el-table-column :label="$t('ui.actions')"><template #default="{ row }"><template v-if="row.status === 0"><el-button v-hasPermi="['system:user:update']" link type="primary" @click="audit(row.id, true)">{{ $t('v.k0773') }}</el-button><el-button v-hasPermi="['system:user:update']" link type="danger" @click="audit(row.id, false)">{{ $t('ui.reject') }}</el-button></template></template></el-table-column></el-table></ContentWrap>
  <el-dialog v-model="dialogVisible" :title="$t('v.k0399')" width="460px" append-to-body><el-form :model="form" label-width="100px"><el-form-item :label="$t('ui.name')"><el-input v-model="form.name" /></el-form-item><el-form-item :label="$t('v.k0093')"><el-input-number v-model="form.maxUseCount" :min="0" /><span class="ml-8px text-gray">{{ $t('v.k0004') }}</span></el-form-item><el-form-item :label="$t('v.k0570')"><el-switch v-model="form.autoApprove" /></el-form-item></el-form><template #footer><el-button @click="dialogVisible=false">{{ $t('ui.cancel') }}</el-button><el-button type="primary" @click="create">{{ $t('v.k0144') }}</el-button></template></el-dialog>
</template>
<script setup lang="ts">
import * as Api from '@/api/system/tenantInvite'
defineOptions({ name: 'TenantInvite' })
const message = useMessage(); const invites = ref<any[]>([]); const applies = ref<any[]>([]); const dialogVisible = ref(false); const form = reactive({ name: '企业邀请', maxUseCount: 0, autoApprove: true })
const load = async () => {
  const [invRes, appRes] = await Promise.allSettled([Api.getInviteList(), Api.getApplyList()])
  invites.value = invRes.status === 'fulfilled' ? invRes.value : []
  applies.value = appRes.status === 'fulfilled' ? appRes.value : []
}
const create = async () => { await Api.createInvite(form); message.success('邀请码已创建'); dialogVisible.value=false; load() }
const disable = async (id:number) => { await Api.disableInvite(id); message.success('已停用'); load() }
const audit = async (id:number, yes:boolean) => { await Api.approveApply(id, yes); message.success(yes ? '已通过' : '已拒绝'); load() }
onMounted(load)
</script>
