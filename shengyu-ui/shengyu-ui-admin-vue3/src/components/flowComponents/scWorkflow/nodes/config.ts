// 审批类型
export const approveTypeOptions = [
	{
		label: '人工审批',
		value: 1
	} /*,
	{
		label: '自动通过',
		value: 30
	},
	{
		label: '自动拒绝',
		value: 31
	}*/
]
export const approveTypeOptions_config = approveTypeOptions.reduce((res: { [key: string]: any }, { label, value }) => {
	res[value] = label
	return res
}, {})
// 人工审批tabs
export const approveType_1_options = [
	{
		label: '设置审批人',
		value: '1'
	},
	{
		label: '表单权限',
		value: '2'
	},
	{
		label: '操作权限',
		value: '3'
	}
]
// 驳回策略tabs
export const rejectStrategy_options = [
	{
		label: '驳回到发起人',
		value: 1
	},
	{
		label: '驳回到上一节点',
		value: 2
	},
	{
		label: '驳回到指定节点',
		value: 3
	},
	{
		label: '终止流程',
		value: 4
	},
	{
		label: '驳回到模型父节点',
		value: 5
	}
]
// 驳回重新审批策略tabs
export const rejectStart_options = [
	{
		label: '提交后顺序执行',
		value: 1
	},
	{
		label: '返回本节点执行',
		value: 2
	},
	{
		label: '用户自定义（提交后顺序执行/返回本节点执行）',
		value: 3
	}
]
// 设置审批人 配置
export const setTypeOptions = [
	{
		label: '指定成员',
		value: 1
	},
	{
		label: '部门负责人',
		value: 2
	},
	{
		label: '角色',
		value: 3
	},
	{
		label: '发起人自选',
		value: 4
	},
	{
		label: '发起人自己',
		value: 5
	},
	{
		label: '分管领导',
		value: 6
	},
	{
		label: '部门',
		value: 7
	},
	{
		label: '审批矩阵',
		value: 9
	},
	{
		label: '表单人员字段',
		value: 10
	}
]
export const setTypeOptions_config = setTypeOptions.reduce((res: { [key: string]: any }, { label, value }) => {
	res[value] = label
	return res
}, {})
// 发起人自选 (人工审批 & setType: 4)
export const selectModeOptions = [
	{
		label: '自选一个人',
		value: 1 /*,
		limit: {
			minSelected: 1,
			maxSelected: 1
		}*/
	},
	{
		label: '自选多个人',
		value: 2 /*,
		limit: {
			minSelected: 2
		}*/
	},
	{
		label: '自选角色',
		value: 3 /*,
		limit: {
			minSelected: 2
		}*/
	}
]

export const selectModeOptions_config = selectModeOptions.reduce((res: { [key: string]: any }, obj) => {
	res[obj.value] = obj
	return res
}, {})

// 连续主管审批终点 (人工审批 & setType: 6)
export const directorModeOptions = [
	{
		label: '直到最上层主管',
		value: 0
	},
	{
		label: '自定义审批终点',
		value: 1
	}
]

// 多人审批时审批方式
export const examineModeOptions = [
	{
		label: '按顺序依次审批',
		value: 1
	},
	{
		label: '会签 (可同时审批，每个人必须审批通过)',
		value: 2
	},
	{
		label: '或签 (有一人审批通过即可)',
		value: 3
	},
	{
		label: '票签 (按权重投票，同意权重达到阈值即通过)',
		value: 4
	}
]

// 审批人与提交人为同一人时
export const approveSelfOptions = [
	{
		label: '由发起人对自己审批',
		value: 0
	},
	{
		label: '自动跳过',
		value: 1
	},
	// {
	// 	label: '转交给直接上级审批',
	// 	value: 2
	// },
	// {
	// 	label: '转交给部门负责人审批',
	// 	value: 3
	// }
]

// 延时处理
export const delayProcessSelfOptions = [
	{
		label: '固定时长',
		value: '1'
	},
	{
		label: '自动计算',
		value: '2'
	}
]

// 子流程
export const subProcessType = [
	{
		label: '设置子流程',
		value: '1'
	},
	{
		label: '表单权限',
		value: '2'
	}
]

// export const approveSelfOptions_config = approveSelfOptions.reduce((res: { [key: string]: any }, { label, value }) => {
// 	res[value] = label
// 	return res
// }, {})
// 操作符
export const operatorType = [
	{
		label: '等于',
		value: '=='
	},
	{
		label: '不等于',
		value: '!='
	},
	{
		label: '大于',
		value: '>'
	},
	{
		label: '大于等于',
		value: '>='
	},
	{
		label: '小于',
		value: '<'
	},
	{
		label: '小于等于',
		value: '<='
	},
	{
		label: '包含',
		value: 'include'
	},
	{
		label: '不包含',
		value: 'notinclude'
	}
]

// 操作符文案（安全取文案，避免旧数据/异常值导致 find(...).label 崩溃）
export const getOperatorLabel = (value: any) => {
	const found = operatorType.find((i) => i.value === value);
	return found ? found.label : value ? String(value) : '';
};
