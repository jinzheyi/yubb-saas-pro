import { ref } from 'vue'
import BasicTable from './BasicTable.vue'
import TableAction from './TableAction.vue'

export { BasicTable, TableAction }

export type BasicTableProps = Record<string, any>
export type TableActionType = Record<string, any>

export function useTable(tableProps?: BasicTableProps) {
  const tableRef = ref<any>(null)

  function register(instance: any) {
    tableRef.value = instance
    if (tableProps) {
      instance.setProps(tableProps)
    }
  }

  const methods: TableActionType = {
    reload: (opt?: any) => tableRef.value?.reload(opt),
    setProps: (props: BasicTableProps) => tableRef.value?.setProps(props),
    getSelectRows: () => tableRef.value?.getSelectRows() || [],
    getSelectRowKeys: () => tableRef.value?.getSelectRowKeys() || [],
    clearSelectedRowKeys: () => tableRef.value?.clearSelectedRowKeys(),
    getDataSource: () => tableRef.value?.getDataSource() || [],
    getForm: () =>
      tableRef.value?.getForm?.() || {
        getFieldsValue: () => ({}),
        setFieldsValue: () => {},
        resetFields: () => {},
        validate: async () => ({})
      },
    setPagination: (info: any) => tableRef.value?.setPagination?.(info)
  }

  return [register, methods] as const
}
