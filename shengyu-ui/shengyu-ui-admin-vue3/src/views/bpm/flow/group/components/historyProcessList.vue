<template>
	<el-dialog v-model="visibleDialog" class="le-dialog" :title="$t('bpm.k0262')" width="860" destroy-on-close :close-on-click-modal="false">
		<!--  LeTable 组件使用  -->
		<LeTable
			v-model:searchParams="tableOpts.searchParams"
			v-bind="tableOpts"
			v-model:curRow="tableOpts.curRow"
			class="local_table"
			:columns="activeColumns"
		>
			<template #processIconSlot="scope">
				<LeIcon class="group_itemIcon" :icon-class="`${flowIconPrefix}${scope.row.processIcon}`" />
			</template>

			<template #processVersionSlot="scope">
				<el-tag round>V{{ scope.row.processVersion }}</el-tag>
			</template>

			<template #actionSlot="scope">
				<el-tooltip :content="$t('bpm.k0349')" placement="bottom" effect="light">
					<span>
						<el-popconfirm :title="$t('bpm.k1002')" @confirm="checkoutHistoryEv(scope.row)">
							<template #reference>
								<el-icon class="ibt0"><Cherry /></el-icon>
							</template>
						</el-popconfirm>
					</span>
				</el-tooltip>
				<el-divider direction="vertical"/>
				<el-tooltip :content="$t('bpm.k1449')" placement="bottom" effect="light">
					<el-icon class="ibt0" @click="previewHistoryEv(scope.row)">
						<View />
					</el-icon>
				</el-tooltip>
				<el-divider direction="vertical"/>
				<el-tooltip :content="$t('bpm.k0075')" placement="bottom" effect="light">
					<el-icon class="ibt0" @click="compareWithCurrentEv(scope.row)">
						<DocumentCopy />
					</el-icon>
				</el-tooltip>
			</template>
		</LeTable>
		<el-dialog
			v-model="diffVisible"
			class="le-dialog"
			:title="$t('bpm.k0961')"
			width="920px"
			append-to-body
			destroy-on-close
		>
			<div v-loading="diffLoading" class="version-diff">
				<el-alert
					v-if="!diffLoading"
					:type="diffData.rows.length ? 'info' : 'success'"
					:closable="false"
					show-icon
					:title="diffTitle"
				/>
				<el-table v-if="diffData.rows.length" :data="diffData.rows" border size="small" class="mt-3">
					<el-table-column prop="nodeName" :label="$t('ui.node')" width="180" />
					<el-table-column :label="$t('bpm.k0301')" width="100" align="center">
						<template #default="{ row }">
							<el-tag
								size="small"
								:type="row.changeType === 'added' ? 'success' : row.changeType === 'removed' ? 'danger' : 'warning'"
							>
								{{ row.changeType === 'added' ? $t('bpm.k0756') : row.changeType === 'removed' ? $t('bpm.k0223') : $t('bpm.k0143') }}
							</el-tag>
						</template>
					</el-table-column>
					<el-table-column :label="$t('bpm.k0300')">
						<template #default="{ row }">
							<div v-for="(chg, idx) in row.changes" :key="idx" class="diff-line">
								<span class="diff-field">{{ chg.label }}：</span>
								<span class="diff-before">{{ chg.before }}</span>
								<span class="diff-arrow">→</span>
								<span class="diff-after">{{ chg.after }}</span>
							</div>
						</template>
					</el-table-column>
				</el-table>
			</div>
		</el-dialog>
	</el-dialog>
</template>

<script setup>
import { computed, ref, watch } from 'vue'
import process from '@/api/bpm/process'
import { useTablePage } from '@/hooks/useTablePage'
import { flowIconPrefix } from '@/utils/index'
import { ElMessage } from 'element-plus'
import { DocumentCopy } from '@element-plus/icons-vue'
import router from '@/router'
import { buildProcessDiff, formatProcessDiffText } from '@/views/bpm/flow/processMonitor/processDiff.js'
import { bt } from '@/utils/bpmI18n'
const props = defineProps({
	modelValue: {
		type: Boolean,
		default: false
	},
	item: {
		type: Object,
		default: () => ({
			processId: undefined,
			processType: undefined
		})
	}
})

// 同步值
const $myEmit = defineEmits(['update:modelValue', 'successFn'])

// 关闭弹窗
const closeDialog = () => {
	$myEmit('update:modelValue', false)
}

// 获取历史版本 table
const queryList = async () => {
	const { options, searchParams } = tableOpts
	options.loading = true
	try {
		const { records: list, total } = await process.pageHistoryListApi({ ...searchParams, data: { processId: props.item.processId } })
		tableOpts.total = total
		tableOpts.list = list
	} catch {
		tableOpts.total = 0
		tableOpts.list = []
		options.loading = false // 更改加载中的 loading值
	} finally {
		options.loading = false
	}
}

// table 参数
const columns = [
	{
		prop: 'processIcon',
		label: bt('bpm.k0368'),
		minWidth: 20,
		slots: {
			default: 'processIconSlot'
		}
	},
	{
		prop: 'processName',
		label: bt('bpm.k0887'),
		minWidth: 100
	},
	{
		prop: 'processVersion',
		label: bt('bpm.k0907'),
		minWidth: 30,
		slots: {
			default: 'processVersionSlot'
		}
	},
	{
		prop: 'remark',
		label: bt('bpm.k0383'),
		minWidth: 100
	},
	{
		prop: 'action',
		label: bt('bpm.k0723'),
		width: 100,
		fixed: 'right',
		slots: {
			default: 'actionSlot'
		}
	}
]

const { searchData, tableOpts, activeColumns, updateParams } = useTablePage(
	{
		options: {
			showIndex: false,
			multipleSelect: false
		},
		// 需要展示的列
		columns,
		// 控制列配置
		columnsConfig: {
			columns
		}
	},
	{
		queryList,
		fetchImmediate: false
	}
)

// 启用历史版本（回滚为当前生效版本）
const checkoutHistoryEv = async row => {
	try {
		await process.checkoutHistoryApi(row.id)
		ElMessage({ message: bt('bpm.k0515'), type: 'success' })
		closeDialog()
		$myEmit('successFn')
	} catch (e) {}
}
// 预览历史
const previewHistoryEv = async (row) => {
	const _path = { main: 'index', business: 'business', child: 'child' }[props.item.processType] || 'index'
	router.push(`/bpm/create?type=${_path}&view=1&id=${row.id}`)
}

// 与当前生效版本对比（节点级结构 diff）
const diffVisible = ref(false)
const diffLoading = ref(false)
const diffTitle = ref('')
const diffData = ref({ rows: [], summary: { added: 0, changed: 0, removed: 0 } })
const compareWithCurrentEv = async (row) => {
	diffVisible.value = true
	diffLoading.value = true
	diffData.value = { rows: [], summary: { added: 0, changed: 0, removed: 0 } }
	try {
		const [historyDetail, currentDetail] = await Promise.all([
			process.processDetailApi(row.id),
			process.processDetailApi(props.item.processId)
		])
		const historyModel = historyDetail?.modelContent || historyDetail?.data?.modelContent
		const currentModel = currentDetail?.modelContent || currentDetail?.data?.modelContent
		const diff = buildProcessDiff(historyModel, currentModel)
		diffData.value = diff
		diffTitle.value = `V${row.processVersion} → 当前生效版本：${formatProcessDiffText(diff)}`
	} catch (e) {
		diffTitle.value = '对比失败，请稍后重试'
	} finally {
		diffLoading.value = false
	}
}
// 弹窗显隐
const visibleDialog = computed({
	get() {
		return props.modelValue
	},
	set(val) {
		$myEmit('update:modelValue', val)
	}
})

watch(
	() => visibleDialog.value,
	val => {
		if (val) {
			queryList()
		}
	},
	{
		immediate: true
	}
)
</script>

<script>
export default {
  name: 'HistoryProcessList'
}
</script>

<style lang="scss" scoped>
.local_table {
	padding: 0;
	:deep(.tableBody) {
		.toolBarWrap {
			display: none;
		}
	}
}

.version-diff {
	.diff-line {
		line-height: 22px;
		font-size: 12.5px;
	}
	.diff-field {
		color: var(--el-text-color-secondary);
	}
	.diff-before {
		color: var(--el-color-danger);
		text-decoration: line-through;
	}
	.diff-arrow {
		margin: 0 6px;
		color: var(--el-text-color-secondary);
	}
	.diff-after {
		color: var(--el-color-success);
	}
}
</style>
