import { bt } from '@/utils/bpmI18n'

// 审批类型
export const approveTypeOptions = [
	{
		label: 'bpm.k0095',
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
		label: 'bpm.k1163',
		value: '1'
	},
	{
		label: 'bpm.k1131',
		value: '2'
	},
	{
		label: 'bpm.k0728',
		value: '3'
	}
]
// 驳回策略tabs
export const rejectStrategy_options = [
	{
		label: 'bpm.k1457',
		value: 1
	},
	{
		label: 'bpm.k1456',
		value: 2
	},
	{
		label: 'bpm.k1458',
		value: 3
	},
	{
		label: 'bpm.k1052',
		value: 4
	},
	{
		label: 'bpm.k1460',
		value: 5
	}
]
// 驳回重新审批策略tabs
export const rejectStart_options = [
	{
		label: 'bpm.k0694',
		value: 1
	},
	{
		label: 'bpm.k1358',
		value: 2
	},
	{
		label: 'bpm.k0972',
		value: 3
	}
]
// 设置审批人 配置
export const setTypeOptions = [
	{
		label: 'bpm.k0670',
		value: 1
	},
	{
		label: 'bpm.k1421',
		value: 2
	},
	{
		label: 'bpm.k1141',
		value: 3
	},
	{
		label: 'bpm.k0278',
		value: 4
	},
	{
		label: 'bpm.k0277',
		value: 5
	},
	{
		label: 'bpm.k0210',
		value: 6
	},
	{
		label: 'bpm.k1418',
		value: 7
	},
	{
		label: 'bpm.k0473',
		value: 9
	},
	{
		label: 'bpm.k1121',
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
		label: 'bpm.k1103',
		value: 1 /*,
		limit: {
			minSelected: 1,
			maxSelected: 1
		}*/
	},
	{
		label: 'bpm.k1104',
		value: 2 /*,
		limit: {
			minSelected: 2
		}*/
	},
	{
		label: 'bpm.k1105',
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
		label: 'bpm.k0986',
		value: 0
	},
	{
		label: 'bpm.k1099',
		value: 1
	}
]

// 多人审批时审批方式
export const examineModeOptions = [
	{
		label: 'bpm.k0681',
		value: 1
	},
	{
		label: 'bpm.k0119',
		value: 2
	},
	{
		label: 'bpm.k0630',
		value: 3
	},
	{
		label: 'bpm.k1019',
		value: 4
	}
]

// 审批人与提交人为同一人时
export const approveSelfOptions = [
	{
		label: 'bpm.k0974',
		value: 0
	},
	{
		label: 'bpm.k1090',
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
		label: 'bpm.k0367',
		value: 1
	},
	{
		label: 'bpm.k1088',
		value: 2
	}
]

// 子流程
export const subProcessType = [
	{
		label: 'bpm.k1162',
		value: '1'
	},
	{
		label: 'bpm.k1131',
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
		label: 'bpm.k1027',
		value: '=='
	},
	{
		label: 'bpm.k0065',
		value: '!='
	},
	{
		label: 'bpm.k0398',
		value: '>'
	},
	{
		label: 'bpm.k0400',
		value: '>='
	},
	{
		label: 'bpm.k0492',
		value: '<'
	},
	{
		label: 'bpm.k0494',
		value: '<='
	},
	{
		label: 'bpm.k0252',
		value: 'include'
	},
	{
		label: 'bpm.k0062',
		value: 'notinclude'
	}
]

// 操作符文案（安全取文案，避免旧数据/异常值导致 find(...).label 崩溃）
export const getOperatorLabel = (value: any) => {
	const found = operatorType.find((i) => i.value === value);
	return found ? bt(found.label) : value ? String(value) : '';
};
