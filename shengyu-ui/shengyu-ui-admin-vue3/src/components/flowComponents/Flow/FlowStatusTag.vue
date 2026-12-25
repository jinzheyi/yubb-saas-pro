<template>
	<div class="status">
		<el-tag v-if="status == FlowStatusEnum.COMPLETE" type="success">{{ $t('bpm.k0533') }}</el-tag>
		<el-tag v-else-if="status == FlowStatusEnum.REJECT" type="danger">{{ $t('bpm.k0070') }}</el-tag>
		<el-tag v-else-if="status == FlowStatusEnum.ACTIVE">{{ $t('bpm.k0445') }}</el-tag>
		<el-tag v-else-if="status == FlowStatusEnum.REVOKE" type="warning">{{ $t('bpm.k0523') }}</el-tag>
		<el-tag v-else-if="status == FlowStatusEnum.TIMEOUT" type="danger">{{ $t('bpm.k1317') }}</el-tag>
		<el-tag v-else-if="status == FlowStatusEnum.TERMINATE" type="danger">{{ $t('bpm.k0571') }}</el-tag>
		<el-tag v-else-if="status == FlowStatusEnum.AUTO_PASS" type="success">{{ $t('bpm.k1093') }}</el-tag>
		<el-tag v-else-if="status == FlowStatusEnum.AUTO_REJECT" type="danger">{{ $t('bpm.k1085') }}</el-tag>
		<el-tag v-else-if="status == FlowStatusEnum.SAVE_AS_DRAFT" type="warning">{{ $t('bpm.k0781') }}</el-tag>
	</div>
</template>

<script setup lang="ts">
import { FlowStatusEnum } from './enums'

defineProps({
	status: { type: Number, default: 0 }
})
</script>

<style lang="scss" scoped>
.status {
	margin-left: 16px;
}
</style>
