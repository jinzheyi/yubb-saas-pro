
import { bt } from '@/utils/bpmI18n'
export const typeOptions = [
	{
		label: bt('bpm.k1166'),
		value: 0
	},
	{
		label: bt('bpm.k1046'),
		value: 1
	}
]
export const typeOptions_config = typeOptions.reduce((res, v) => {
	res[v.value] = v.label
	return res
}, {} as { [key: string]: string })

export const statusOptions = [
	{
		label: bt('bpm.k1022'),
		value: 0
	},
	{
		label: bt('bpm.k0871'),
		value: 1
	},
	{
		label: bt('bpm.k0529'),
		value: 3
	}
]
export const statusOptions_config = statusOptions.reduce((res, v) => {
	res[v.value] = v.label
	return res
}, {} as { [key: string]: string })

// 新增编辑表单模板
export const templateForms = [
	{
		prop: 'formCategoryId',
		label: bt('bpm.k0634'),
		itemType: 'cascader',
		props: {
			value: 'id',
			label: 'name',
			emitPath: false,
			checkStrictly: true
		},
		filterable: true,
		options: [],
		rules: [{ required: true, message: bt('bpm.k1272'), trigger: 'blur' }]
	},
	{
		prop: 'name',
		label: bt('bpm.k0864'),
		itemType: 'input',
		rules: [{ required: true, message: bt('bpm.k1241'), trigger: 'blur' }]
	},
	{
		prop: 'code',
		label: bt('bpm.k0866'),
		itemType: 'input',
		rules: [{ required: true, message: bt('bpm.k1242'), trigger: 'blur' }]
	},
	{
		prop: 'type',
		label: bt('bpm.k1033'),
		itemType: 'radio',
		options: typeOptions
	},
	{
		prop: '_box',
		props: ['pcUrl', 'appUrl'],
		itemType: 'render',
		labelWidth: '0px',
		style: 'margin-bottom: 0',
		render: (extendsParams: any) => {
			const { form, params } = extendsParams
			// 系统表单
			if (params.type === 1) {
				const rules_1 = [{ required: true, message: bt('bpm.k1228'), trigger: 'blur' }]
				return [
					<el-form-item prop="pcUrl" label="PC端地址" rules={rules_1} style="width:100%">
						<el-input v-model={params.pcUrl} />
					</el-form-item>,
					<el-form-item prop="appUrl" label="APP端地址" style="width:100%;">
						<el-input v-model={params.appUrl} />
					</el-form-item>
				]
			}
			return ''
		}
	},
	{
		prop: 'status',
		label: bt('bpm.k0963'),
		itemType: 'switch',
		activeText: '正常',
		inactiveText: '禁用'
	},
	{
		prop: 'sort',
		label: bt('bpm.k0682'),
		itemType: 'inputNumber',
		rules: [{ required: true, message: bt('bpm.k1239'), trigger: 'blur' }]
	},
	{
		prop: 'remark',
		label: bt('bpm.k0383'),
		itemType: 'input'
	}
]
