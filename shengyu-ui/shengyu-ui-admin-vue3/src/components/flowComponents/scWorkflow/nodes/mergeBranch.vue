<!--包容分支-->
<template>
	<!--  `branch-wrap--${nodeConfig.local_status}`-->
	<div class="branch-wrap" :class="[disabled ? 'branch-wrap--disabled' : '']">
		<div class="branch-box-wrap">
			<div class="branch-box" style="margin-bottom: 15px">
				<el-button class="add-branch" color="#345da2" plain round @click="addTerm"> {{ $t('bpm.k0935') }} </el-button>
				<div v-for="(item, index) in nodeConfig.inclusiveNodes" :key="index" class="col-box">
					<div class="condition-node">
						<div class="condition-node-box">
							<div :class="['auto-judge', `auto-judge--${item.local_status}`]" @click="show(index)">
								<!-- 不是第一个 也不是 最后一个-->
								<div v-if="index != 0 && index != nodeConfig.inclusiveNodes.length - 1" class="sort-left" @click.stop="arrTransfer(index, -1)">
									<el-icon><ArrowLeft /></el-icon>
								</div>
								<div class="title">
									<span style="display: inline-block; width: 115px"
										><le-text class="flex-1" tag="b" :value="index === nodeConfig.inclusiveNodes.length - 1 ? $t('bpm.k1469') : item.nodeName"
									/></span>
									<div v-if="index != nodeConfig.inclusiveNodes.length - 1" class="close">
										<el-icon class="mx-1" @click.stop="copyTerm(index)">
											<CopyDocument />
										</el-icon>
										<el-icon @click.stop="delTerm(index)">
											<Close />
										</el-icon>
									</div>
								</div>
								<div class="content" :class="[index === nodeConfig.inclusiveNodes.length - 1 ? 'last-child-title' : '']" style="width: 200px">
									<el-tooltip v-if="toText(nodeConfig, index)" effect="dark" placement="top">
										<div class="text-overflow_ellipsis_line_2" v-html="toText(nodeConfig, index)" ></div>
										<template #content>
											<div v-html="toText(nodeConfig, index)" ></div>
										</template>
									</el-tooltip>
									<span v-else class="placeholder"> {{ $t('bpm.k1225') }} </span>
								</div>
								<!-- 最后一个没有，长度大于2倒数第二个没有 -->
								<div
									v-if="
										!(nodeConfig.inclusiveNodes.length == 2 && (index === nodeConfig.inclusiveNodes.length - 1 || index === 0)) &&
										!(
											(nodeConfig.inclusiveNodes.length > 2 && index === nodeConfig.inclusiveNodes.length - 1) ||
											index === nodeConfig.inclusiveNodes.length - 2
										)
									"
									class="sort-right"
									@click.stop="arrTransfer(index)"
								>
									<el-icon><ArrowRight /></el-icon>
								</div>
							</div>
							<add-node v-model="item.childNode" :disabled="disabled"/>
						</div>
					</div>
					<slot v-if="item.childNode" :node="item"></slot>
					<div v-if="index == 0" class="top-left-cover-line"></div>
					<div v-if="index == 0" class="bottom-left-cover-line"></div>
					<div v-if="index == nodeConfig.inclusiveNodes.length - 1" class="top-right-cover-line"></div>
					<div v-if="index == nodeConfig.inclusiveNodes.length - 1" class="bottom-right-cover-line"></div>
				</div>
				<div class="svg-icon-box">
					<svg-icon style="font-size: 18px" color="#345da2" icon-class="flow-merge" />
				</div>
			</div>
			<add-node v-model="nodeConfig.childNode" :disabled="disabled"/>
		</div>
		<el-drawer v-model="drawer" :title="$t('bpm.k0839')" destroy-on-close append-to-body :size="isFullscreen ? '100%' : 760">
			<template #header>
				<div class="node-wrap-drawer__title flex items-center">
					<label v-if="!isEditTitle" @click="editTitle">
						{{ form.nodeName }}<el-icon class="node-wrap-drawer__title-edit"><Edit /></el-icon>
					</label>
					<el-input
						v-if="isEditTitle"
						ref="nodeTitle"
						v-model="form.nodeName"
						clearable
						class="w-40"
						@blur="saveTitle"
						@keyup.enter="saveTitle"
					/>
					<div class="ml-auto">
						<WindowZoomToggle v-model="isFullscreen" />
					</div>
				</div>
			</template>
			<el-container>
				<el-main style="padding: 0 0 20px 0">
					<ConditionBuilder
						v-model="form.conditionList"
						mode="groups"
						:form-structure="local_formStructure"
						:options-provider="fieldValueOptions"
					/>
				</el-main>
				<el-footer>
					<el-button type="primary" @click="save"> {{ $t('bpm.k0131') }} </el-button>
					<el-button @click="drawer = false">{{ $t('bpm.k0293') }}</el-button>
				</el-footer>
			</el-container>
		</el-drawer>
	</div>
</template>

<script>
import addNode from './addNode.vue'
import ConditionBuilder from '../components/ConditionBuilder.vue'
import WindowZoomToggle from '../components/WindowZoomToggle.vue'
import { getOperatorLabel } from './config'
import { extractFieldLabelMap } from '../utils/formFields'
import { resolveFieldValueOptions, formatFieldValue } from '../utils/fieldValueOptions'
import { Delete, Plus, ArrowLeft, Close, ArrowRight, Edit } from '@element-plus/icons-vue'
import { mapState } from 'pinia'
import { getNodeKey } from '@/utils/workflow'
import { ElMessage } from 'element-plus'
import { generateNodeKey } from '../utils/extendConfig.js'
import { $log } from '@/utils'
import { bt } from '@/utils/bpmI18n'

const escapeHtml = (val) =>
	String(val ?? '')
		.replace(/&/g, '&amp;')
		.replace(/</g, '&lt;')
		.replace(/>/g, '&gt;')
		.replace(/"/g, '&quot;')
		.replace(/'/g, '&#39;')

const regenerateSubtreeNodeKeys = (node) => {
	if (!node || typeof node !== 'object') return
	node.nodeKey = getNodeKey()
	if (node.childNode) regenerateSubtreeNodeKeys(node.childNode)
	;['conditionNodes', 'parallelNodes', 'inclusiveNodes'].forEach((key) => {
		if (Array.isArray(node[key])) {
			node[key].forEach((branch) => regenerateSubtreeNodeKeys(branch))
		}
	})
	if (Array.isArray(node.routeNodes)) {
		node.routeNodes.forEach((route) => {
			if (route && route.childNode) regenerateSubtreeNodeKeys(route.childNode)
		})
	}
}

export default {
	components: {
		addNode,
		ConditionBuilder,
		WindowZoomToggle
	},
	inject: ['getProcessForm'],
	props: {
		modelValue: { type: Object, default: () => {} },
		disabled: {
			type: Boolean,
			default: false
		}
	},
	data() {
		return {
			nodeConfig: {},
			drawer: false,
			isEditTitle: false,
			index: 0,
			form: {},
			expressionFormList: [],
			fieldLabelMap: {},
			local_formStructure: {},
			isFullscreen: false
		}
	},
	watch: {
		modelValue() {
			this.nodeConfig = this.modelValue
			this.getExpressionFormList()
		}
	},
	mounted() {
		this.nodeConfig = this.modelValue
		this.getExpressionFormList()
	},
	methods: {
		fieldValueOptions(fieldKey) {
			return resolveFieldValueOptions(this.local_formStructure, fieldKey);
		},
		getExpressionFormList() {
			// const { formStructure } = JSON.parse(processForm) // 表单设计字段
			const { formStructure } = this.getProcessForm() // 表单设计字段
			this.local_formStructure = formStructure
			// 使用 filter 方法找到 required 属性为 true 的对象
			this.expressionFormList = (formStructure?.fields || []).filter(item => item.options && item.options.required === true)
			this.fieldLabelMap = extractFieldLabelMap(formStructure || {})
			// console.error(formStructure, 'formStructure')
			// $log(this.expressionFormList, '这里打印出符合条件的表单对象')
		},
		show(index) {
			if (this.disabled) return
			if (index === this.nodeConfig.inclusiveNodes.length - 1) {
				// 最后一个节点不能编辑
				return
			}
			this.index = index
			this.form = JSON.parse(JSON.stringify(this.nodeConfig.inclusiveNodes[index]))
			this.getExpressionFormList()
			this.drawer = true
		},
		editTitle() {
			this.isEditTitle = true
			this.$nextTick(() => {
				this.$refs.nodeTitle.focus()
			})
		},
		saveTitle() {
			if (!this.form.nodeName) {
				return ElMessage.warning(bt('bpm.k0854'))
			}
			this.isEditTitle = false
		},
		save() {
			if (!this.form.nodeKey) {
          this.form.nodeKey = generateNodeKey(this.form.type);
        }
			this.nodeConfig.inclusiveNodes[this.index] = this.form
			this.$emit('update:modelValue', this.nodeConfig)
			this.drawer = false
		},
		addTerm() {
			if (this.disabled) return
			const nodes = this.nodeConfig.inclusiveNodes
			const insertIdx = Math.max(0, nodes.length - 1)
			nodes.splice(insertIdx, 0, {
				nodeName: '包容条件' + (insertIdx + 1),
				nodeKey: getNodeKey(),
				type: 3,
				priorityLevel: insertIdx + 1,
				conditionMode: 1,
				conditionList: []
			})
			nodes.forEach((item, idx) => {
				item.priorityLevel = idx + 1
			})
		},
		delTerm(index) {
			if (this.disabled) return
			this.nodeConfig.inclusiveNodes.splice(index, 1)
			this.nodeConfig.inclusiveNodes.forEach((item, idx) => {
				item.priorityLevel = idx + 1
			})
			if (this.nodeConfig.inclusiveNodes.length == 1) {
				if (this.nodeConfig.childNode) {
					if (this.nodeConfig.inclusiveNodes[0].childNode) {
						this.reData(this.nodeConfig.inclusiveNodes[0].childNode, this.nodeConfig.childNode)
					} else {
						this.nodeConfig.inclusiveNodes[0].childNode = this.nodeConfig.childNode
					}
				}
				this.$emit('update:modelValue', this.nodeConfig.inclusiveNodes[0].childNode)
			}
		},
		copyTerm(index) {
			if (this.disabled) return
			const nodes = this.nodeConfig.inclusiveNodes
			const insertIdx = Math.max(0, nodes.length - 1)
			const currentNode = JSON.parse(JSON.stringify(nodes[index]))
			regenerateSubtreeNodeKeys(currentNode)
			currentNode.nodeName = currentNode.nodeName + '-Copy'
			nodes.splice(insertIdx, 0, currentNode)
			nodes.forEach((item, idx) => {
				item.priorityLevel = idx + 1
			})
			this.$emit('update:modelValue', this.nodeConfig)
		},
		reData(data, addData) {
			if (!data.childNode) {
				data.childNode = addData
			} else {
				this.reData(data.childNode, addData)
			}
		},
		arrTransfer(index, type = 1) {
			if (this.disabled) return
			this.nodeConfig.inclusiveNodes[index] = this.nodeConfig.inclusiveNodes.splice(index + type, 1, this.nodeConfig.inclusiveNodes[index])[0]
			this.nodeConfig.inclusiveNodes.map((item, index) => {
				item.priorityLevel = index + 1
			})
			this.$emit('update:modelValue', this.nodeConfig)
		},
		toText(nodeConfig, index) {
			var { conditionList } = nodeConfig.inclusiveNodes[index]
			if (conditionList && conditionList.length) {
				const text = conditionList
					.map(conditionGroup =>
						conditionGroup
							.map(item => {
								const showOperator = getOperatorLabel(item.operator)
								// 值枚举翻译：选项/字典/数据源值 → 选项文案（无选项时原样展示）
								const showValue = formatFieldValue(this.local_formStructure, item.field, item.value)
								if (item.type === 'form') {
									let showLabel = item.showLabel
									if (!showLabel) {
										showLabel = this.fieldLabelMap[item.field] || this.expressionFormList.find(i => i.key === item.field)?.label
									}
									return `${escapeHtml(showLabel || item.label || item.field || '')}${escapeHtml(showOperator)}${escapeHtml(showValue)}`
								} else {
									return `${escapeHtml(item.label || item.field || '')}${escapeHtml(showOperator)}${escapeHtml(showValue)}`
								}
							})
							.join(' <span style="color: var(--el-color-warning)">且</span> ')
					)
					.join('<br/> <span style="color: var(--el-color-success)">或</span> <br/>')
				return text
			} else {
				if (index === nodeConfig.inclusiveNodes.length - 1) {
					return bt('bpm.k0827')
				} else {
					return ''
				}
			}
		},
		getCurrentItemLabel(conditionIdx, idx) {
			const currentCondition = this.form.conditionList[conditionIdx]
			const field = currentCondition[idx].field
			const labelObj = this.expressionFormList.find(i => i.key === field)
			currentCondition[idx].showLabel = labelObj?.label || this.fieldLabelMap[field] || field
			currentCondition[idx].label = field
		},
		getCurrentItemField(conditionIdx, idx) {
			const currentCondition = this.form.conditionList[conditionIdx]
			currentCondition[idx].field = currentCondition[idx].label
		}
	}
}
</script>

<style scoped lang="scss">
.top-tips {
	display: flex;
	justify-content: space-between;
	align-items: center;
	margin-bottom: 12px;
	color: #646a73;
}

.or-branch-link-tip {
	margin: 10px 0;
	color: #646a73;
}

.condition-group-editor {
	user-select: none;
	border-radius: 4px;
	border: 1px solid #e4e5e7;
	position: relative;
	margin-bottom: 16px;

	.branch-delete-icon {
		font-size: 18px;
	}

	.header {
		background-color: #f4f6f8;
		padding: 0 12px;
		font-size: 14px;
		color: #171e31;
		height: 36px;
		display: flex;
		align-items: center;

		span {
			flex: 1;
		}
	}

	.main-content {
		padding: 0 12px;

		.condition-relation {
			color: #9ca2a9;
			display: flex;
			align-items: center;
			height: 36px;
			display: flex;
			justify-content: space-between;
			padding: 0 2px;
		}

		.condition-content-box {
			display: flex;
			justify-content: space-between;
			align-items: center;

			div {
				width: 100%;
				min-width: 120px;
			}

			div:not(:first-child) {
				margin-left: 16px;
			}
		}

		.cell-box {
			div {
				padding: 16px 0;
				width: 100%;
				min-width: 120px;
				color: #909399;
				font-size: 14px;
				font-weight: 600;
				text-align: center;
			}
		}

		.condition-content {
			display: flex;
			flex-direction: column;

			:deep(.el-input__wrapper) {
				border-top-left-radius: 0;
				border-bottom-left-radius: 0;
			}

			.content {
				flex: 1;
				padding: 0 0 4px 0;
				display: flex;
				align-items: center;
				min-height: 31.6px;
				flex-wrap: wrap;
			}
		}
	}

	.sub-content {
		padding: 12px;
	}
}
</style>
