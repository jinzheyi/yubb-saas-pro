<template>
	<div class="add-node-btn-box">
		<div class="add-node-btn">
			<el-popover v-model:visible="popoverVisible" placement="right-start" :width="300" trigger="click" :hide-after="0" :show-after="0">
				<template #reference>
					<el-button v-show="!disabled" type="primary" icon="plus" circle/>
				</template>
				<div class="add-node-popover-body">
					<el-input v-model="keyword" :placeholder="$t('bpm.k0714')" clearable size="small" class="mb-2" />
					<div v-for="group in filteredGroups" :key="group.labelKey" class="add-node-group">
						<div class="add-node-group-label">{{ $t(group.labelKey) }}</div>
						<ul>
							<li v-for="item in group.items" :key="item.type" @click="addType(item.type)">
								<el-icon :style="{ color: item.color }">
									<SvgIcon v-if="item.icon === 'SvgIcon'" :icon-class="item.iconClass" />
									<component v-else :is="item.icon" />
								</el-icon>
								<p>{{ $t(item.nameKey) }}</p>
							</li>
						</ul>
					</div>
					<div v-if="filteredGroups.length === 0" class="add-node-empty">{{ $t('bpm.k0825') }}</div>
				</div>
			</el-popover>
		</div>
	</div>
</template>

<script>
import {
	UserFilled,
	Promotion,
	Share,
	Money,
	Clock,
	SetUp,
	Operation,
	CopyDocument,
	CircleCheckFilled,
	CircleCloseFilled
} from '@element-plus/icons-vue'
import { getNodeKey } from '@/utils/workflow'
import SvgIcon from '@/components/flowComponents/SvgIcon/index.vue'
import { bt } from '@/utils/bpmI18n'

export default {
	components: { SvgIcon },
	props: {
		modelValue: { type: Object, default: () => {} },
		disabled: {
			type: Boolean,
			default: false
		}
	},
	data() {
		return {
			popoverVisible: false,
			keyword: '',
			nodeGroups: [
				{
					labelKey: 'bpm.k0444',
					items: [
						{ nameKey: 'bpm.nodeApproval', type: 1, icon: UserFilled, color: 'var(--el-color-warning)' },
						{ nameKey: 'bpm.nodeCc', type: 2, icon: Promotion, color: 'var(--el-color-primary)' }
					]
				},
				{
					labelKey: 'bpm.k0207',
					items: [
						{ nameKey: 'bpm.nodeConditionBranch', type: 4, icon: Share, color: 'var(--el-color-success)' },
						{ nameKey: 'bpm.nodeParallelBranch', type: 8, icon: Operation, color: '#626aef' },
						{ nameKey: 'bpm.nodeInclusiveBranch', type: 9, icon: CopyDocument, color: '#345da2' },
						{ nameKey: 'bpm.nodeRouteBranch', type: 23, icon: 'SvgIcon', iconClass: 'route', color: '#dc2626' }
					]
				},
				{
					labelKey: 'bpm.k1083',
					items: [
						{ nameKey: 'bpm.nodeSubProcess', type: 5, icon: Money, color: '#9260fa' },
						{ nameKey: 'bpm.nodeDelay', type: 6, icon: Clock, color: 'var(--el-color-danger)' },
						{ nameKey: 'bpm.nodeTrigger', type: 7, icon: SetUp, color: '#2bb58b' },
						{ nameKey: 'bpm.nodeAutoPass', type: 30, icon: CircleCheckFilled, color: 'var(--el-color-success)' },
						{ nameKey: 'bpm.nodeAutoReject', type: 31, icon: CircleCloseFilled, color: 'var(--el-color-error)' }
					]
				}
			]
		}
	},
	computed: {
		filteredGroups() {
			const kw = (this.keyword || '').trim().toLowerCase()
			if (!kw) return this.nodeGroups
			return this.nodeGroups
				.map((group) => ({
					...group,
					items: group.items.filter((item) => this.$t(item.nameKey).toLowerCase().includes(kw) || String(item.type).includes(kw))
				}))
				.filter((group) => group.items.length > 0)
		}
	},
	methods: {
		addType(type) {
			let node = {}
			const nodeKey = getNodeKey()
			switch (type) {
				case 1:
					node = {
						nodeName: '审核人',
						nodeKey,
						type: 1, //节点类型
						setType: 1, //审核人类型
						nodeAssigneeList: [], //审核人成员 & 角色
						// {type: (0用户,1角色), assignees: 同nodeAssigneeList}
						nodeCandidate: { type: 0, assignees: [] }, //审核人-发起人自选-候选人 & 候选角色
						examineLevel: 1, //指定主管层级
						directorLevel: 1, //自定义连续主管审批层级
						selectMode: 1, //发起人自选类型
						termAuto: false, //审批期限超时自动审批
						remind: false, // 审批提醒
						term: 0, //审批期限
						termMode: 1, //审批期限超时后执行类型
						examineMode: 1, //多人审批时审批方式
						approveSelf: 0, //审批人与提交人为同一人时
						directorMode: 0, //连续主管审批方式
						childNode: this.modelValue,
						typeOfApprove: 1, // 审批类型 1:人工审批(2:自动通过 3:自动拒绝)
						actionUrl: undefined, // 子表单, 到时候缓存后台需要的 'id:name'格式
						rejectStrategy: 2, // 驳回策略
						rejectStart: 1 // 驳回重新审批策略
					}
					break
				case 2:
					node = {
						nodeName: '抄送人',
						nodeKey,
						type: 2,
						allowSelection: true,
						nodeAssigneeList: [],
						childNode: this.modelValue
					}
					break
				case 4:
					node = {
						nodeName: '条件路由',
						nodeKey,
						type: 4,
						conditionNodes: [
							{
								nodeName: '条件1',
								nodeKey: nodeKey + 1,
								type: 3,
								priorityLevel: 1,
								conditionMode: 1,
								conditionList: []
							},
							{
								nodeName: '条件2',
								nodeKey: nodeKey + 2,
								type: 3,
								priorityLevel: 2,
								conditionMode: 1,
								conditionList: []
							}
						],
						childNode: this.modelValue
					}
					break
				case 5:
					node = {
						nodeName: '子流程',
						nodeKey,
						type: 5,
						callProcess: undefined, // 设置 id:name  格式
						childNode: this.modelValue
					}
					break
				case 6:
					node = {
						nodeName: '延时处理',
						nodeKey,
						type: 6,
						delayType: 1, // 延时类型
						// 一小时后触发 {"time": "1:h"} 单位【 d 天 h 时 m 分 】 发起后一小时三十分后触发 {"time": "01:30:00"}
						extendConfig: {
							time: '1:m'
						},
						childNode: this.modelValue
					}
					break
				case 7:
					node = {
						nodeName: '触发器',
						nodeKey,
						type: 7,
						delayType: 1, // 延时类型
						triggerType: 1, // 触发器类型： 立即执行(1) 延时执行(2)
						// 一小时后触发 {"time": "1:h"} 单位【 d 天 h 时 m 分 】 发起后一小时三十分后触发 {"time": "01:30:00"}
						extendConfig: {
							time: '', // 立即执行 time不用设置
							args: '',
							trigger: ''
						},
						childNode: this.modelValue
					}
					break
				case 8:
					node = {
						nodeName: '并行路由',
						nodeKey,
						type: 8,
						parallelNodes: [
							{
								nodeName: '分支1',
								nodeKey: nodeKey + 1,
								type: 3,
								priorityLevel: 1,
								conditionMode: 1,
								conditionList: []
							},
							{
								nodeName: '分支2',
								nodeKey: nodeKey + 2,
								type: 3,
								priorityLevel: 2,
								conditionMode: 1,
								conditionList: []
							}
						],
						childNode: this.modelValue
					}
					break
				case 9:
					node = {
						nodeName: '包容路由',
						nodeKey,
						type: 9,
						inclusiveNodes: [
							{
								nodeName: '包容条件1',
								nodeKey: nodeKey + 1,
								type: 3,
								priorityLevel: 1,
								conditionMode: 1,
								conditionList: []
							},
							{
								nodeName: '包容条件2',
								nodeKey: nodeKey + 2,
								type: 3,
								priorityLevel: 2,
								conditionMode: 1,
								conditionList: []
							}
						],
						childNode: this.modelValue
					}
					break
				case 23:
					node = {
						nodeName: '路由分支',
						nodeKey,
						type: 23,
						routeNodes: [],
						childNode: this.modelValue
					}
					break
				case 30:
					node = {
						nodeName: '自动通过',
						nodeKey,
						type,
						childNode: this.modelValue
					}
					break
				case 31:
					node = {
						nodeName: '自动拒绝',
						nodeKey,
						type,
						childNode: this.modelValue
					}
					break
			}
			this.popoverVisible = false
			this.keyword = ''
			this.$emit('update:modelValue', node)
		}
	}
}
</script>

<style scoped>
.add-node-popover-body .add-node-group {
	margin-bottom: 8px;
}
.add-node-popover-body .add-node-group-label {
	font-size: 12px;
	color: #909399;
	margin-bottom: 4px;
}
.add-node-popover-body ul {
	display: flex;
	flex-wrap: wrap;
	gap: 6px;
}
</style>

