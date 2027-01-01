import {
  defineComponent,
  useAttrs,
  unref,
  inject,
  provide,
  ref,
  computed,
  onBeforeUnmount
} from 'vue'
import Selection from '@/components/flowComponents/packages/formEditor/components/Selection/selectElement.jsx'
import LayoutDragGable from './DragGable.jsx'
import hooks from '@/components/flowComponents/packages/hooks'
import _ from 'lodash-es'
import utils from '@/components/flowComponents/packages/utils'
import Icon from '@/components/flowComponents/packages/icon'

const SubformRowProvider = defineComponent({
  name: 'SubformRowProvider',
  props: {
    subformKey: String,
    rowIndex: Number
  },
  setup (props, { slots }) {
    provide('subformRowContext', {
      subformKey: () => props.subformKey,
      rowIndex: () => props.rowIndex
    })
    return () => slots.default?.()
  }
})
export default defineComponent({
  name: 'SubformLayout',
  inheritAttrs: false,
  customOptions: {},
  props: {
    data: Object,
    parent: Array
  },
  setup (props) {
    const ER = inject('Everright')
    const ExtraParams = inject('EverrightExtraParams', {})
    const ns = hooks.useNamespace('SubformLayout')
    const {
      state,
      isEditModel,
      isPc,
      setSelection
    } = hooks.useTarget()
    const typeProps = hooks.useProps(state, props.data, unref(isPc))
    const addData = unref(isEditModel) ? [] : _.cloneDeep(props.data.list[0])
    const handleAdd = () => {
      props.data.list.splice(props.data.list.length, 0, _.cloneDeep(addData))
      props.data.list[props.data.list.length - 1].forEach(e => {
        utils.addContext(e, props.data)
      })
    }
    const clearList = () => {
      props.data.list.splice(0, props.data.list.length)
    }
    const setList = (length, values) => {
      clearList()
      for (let i = 0; i < length; i++) {
        handleAdd()
      }
      props.data.list.forEach((e, index) => {
        e.forEach(e => {
          e.columns.forEach(e => {
            if (values && values[index] && e.key in values[index]) {
              try {
                ER.setValue(e, values[index][e.key])
              } catch (e) {
              }
            }
          })
        })
      })
    }
    if (!unref(isEditModel)) {
      onBeforeUnmount(() => {
        props.data.list[0] = addData
      })
      clearList()
      if (ER.state.remoteValues.has(props.data.key)) {
        const values = ER.state.remoteValues.get(props.data.key)
        if (Array.isArray(values)) {
          setList(values.length, values)
        }
      } else {
        if (props.data.options.defaultValue.length) {
          setList(props.data.options.defaultValue.length, props.data.options.defaultValue)
        }
      }
    }
    if (ExtraParams.inSubformDefaultValueComponent) {
      ExtraParams.handle.handleAdd = handleAdd
    }
    const fileInputRef = ref(null)
    const extractSubformColumns = () => {
      const templateRow = props.data.list?.[0] || addData || []
      const cols = []
      templateRow.forEach(rowBlock => {
        if (Array.isArray(rowBlock?.columns)) {
          rowBlock.columns.forEach(col => {
            if (col?.key) cols.push(col)
          })
        } else if (rowBlock?.key) {
          cols.push(rowBlock)
        }
      })
      return cols
    }
    const computeSummary = () => {
      if (unref(isEditModel) || !Array.isArray(props.data.list) || !props.data.list.length) {
        return []
      }
      const cols = extractSubformColumns().filter(c => c.type === 'number' || c.type === 'formula')
      if (!cols.length) return []
      return cols.map(col => {
        let sum = 0
        props.data.list.forEach(row => {
          row.forEach(block => {
            const targets = Array.isArray(block?.columns) ? block.columns : [block]
            targets.forEach(cell => {
              if (cell?.key === col.key) {
                const n = Number(cell?.options?.defaultValue)
                if (!Number.isNaN(n)) sum += n
              }
            })
          })
        })
        return { key: col.key, label: col.label || col.key, sum: Number(sum.toFixed(2)) }
      })
    }
    const handleExportCsv = () => {
      const cols = extractSubformColumns()
      if (!cols.length) return
      const header = cols.map(c => `"${String(c.label || c.key).replace(/"/g, '""')}"`).join(',')
      const rows = (props.data.list || []).map(row => {
        const valMap = {}
        row.forEach(block => {
          const targets = Array.isArray(block?.columns) ? block.columns : [block]
          targets.forEach(cell => {
            if (cell?.key) valMap[cell.key] = cell?.options?.defaultValue ?? ''
          })
        })
        return cols.map(c => `"${String(valMap[c.key] ?? '').replace(/"/g, '""')}"`).join(',')
      })
      const csv = '\uFEFF' + [header, ...rows].join('\n')
      const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' })
      const url = URL.createObjectURL(blob)
      const a = document.createElement('a')
      a.href = url
      a.download = `${props.data.label || '明细表'}.csv`
      a.click()
      URL.revokeObjectURL(url)
    }
    const handleImportCsv = (evt) => {
      const file = evt.target?.files?.[0]
      if (!file) return
      const reader = new FileReader()
      reader.onload = () => {
        const text = String(reader.result || '').replace(/^\uFEFF/, '')
        const lines = text.split(/\r?\n/).filter(l => l.trim())
        if (lines.length < 2) return
        const cols = extractSubformColumns()
        const dataLines = lines.slice(1)
        const parsedRows = dataLines.map(line => {
          const cells = line.split(',').map(s => s.replace(/^"|"$/g, '').replace(/""/g, '"'))
          const obj = {}
          cols.forEach((c, idx) => {
            if (cells[idx] !== undefined) {
              obj[c.key] = c.type === 'number' ? Number(cells[idx]) || 0 : cells[idx]
            }
          })
          return obj
        })
        setList(parsedRows.length, parsedRows)
      }
      reader.readAsText(file, 'utf-8')
      evt.target.value = ''
    }
    const selectedRowIndexes = ref([])
    const currentPage = ref(1)
    const pageSize = ref(10)

    const isTableMode = computed(() => {
      return unref(isPc) && props.data?.options?.displayMode === 'table'
    })

    const toggleRowSelected = (idx, checked) => {
      if (checked) {
        if (!selectedRowIndexes.value.includes(idx)) selectedRowIndexes.value.push(idx)
      } else {
        selectedRowIndexes.value = selectedRowIndexes.value.filter(i => i !== idx)
      }
    }

    const toggleAllSelected = (checked) => {
      if (checked) {
        selectedRowIndexes.value = props.data.list.map((_, i) => i)
      } else {
        selectedRowIndexes.value = []
      }
    }

    const handleDeleteSelectedRows = () => {
      if (!selectedRowIndexes.value.length) return
      const removeSet = new Set(selectedRowIndexes.value)
      for (let i = props.data.list.length - 1; i >= 0; i--) {
        if (removeSet.has(i)) {
          props.data.list.splice(i, 1)
        }
      }
      selectedRowIndexes.value = []
    }

    const handleCopySelectedRows = () => {
      if (!selectedRowIndexes.value.length) return
      selectedRowIndexes.value.forEach(idx => {
        const source = props.data.list[idx]
        if (source) {
          const cloned = _.cloneDeep(source)
          props.data.list.push(cloned)
          cloned.forEach(e => utils.addContext(e, props.data))
        }
      })
      selectedRowIndexes.value = []
    }

    const getRowCellList = (row) => {
      const cells = []
      ;(row || []).forEach(block => {
        if (Array.isArray(block?.columns)) {
          block.columns.forEach(col => { if (col) cells.push(col) })
        } else if (block) {
          cells.push(block)
        }
      })
      return cells
    }

    const computeColumnSum = (colOrKey) => {
      const colKey = typeof colOrKey === 'string' ? colOrKey : colOrKey?.key
      const groupField = typeof colOrKey === 'object' ? colOrKey?.options?.summaryGroupField : null
      const unitMap = typeof colOrKey === 'object' ? colOrKey?.options?.summaryUnitMap : null
      if (groupField && unitMap && typeof unitMap === 'object') {
        const unitSums = new Map()
        ;(props.data.list || []).forEach(row => {
          const cells = getRowCellList(row)
          const targetCell = cells.find(c => c?.key === colKey)
          const groupCell = cells.find(c => c?.key === groupField)
          const n = Number(targetCell?.options?.defaultValue)
          if (!Number.isNaN(n) && n !== 0) {
            const gVal = groupCell?.options?.defaultValue
            const unit = (gVal !== undefined && gVal !== null && unitMap[gVal]) ? unitMap[gVal] : ''
            unitSums.set(unit, (unitSums.get(unit) || 0) + n)
          }
        })
        if (unitSums.size === 0) return 0
        return Array.from(unitSums.entries())
          .map(([unit, val]) => `${Number(val.toFixed(1))}${unit ? ' ' + unit : ''}`)
          .join(' + ')
      }
      let sum = 0
      ;(props.data.list || []).forEach(row => {
        getRowCellList(row).forEach(cell => {
          if (cell?.key === colKey) {
            const n = Number(cell?.options?.defaultValue)
            if (!Number.isNaN(n)) sum += n
          }
        })
      })
      return Number(sum.toFixed(1))
    }

    const params = {
      hasCopy: true,
      hasDel: true,
      hasDrag: true,
      hasWidthScale: true,
      data: props.data,
      parent: props.parent
    }
    if (process.env.NODE_ENV === 'test') {
      params['data-field-id'] = `${props.data.id}`
    }
    return () => {
      if (unref(isTableMode)) {
        const cols = extractSubformColumns()
        const showSelection = props.data.options?.showSelection !== false
        const showIndex = props.data.options?.showIndex !== false
        const allowCopyRow = props.data.options?.allowCopyRow !== false
        const showPagination = Boolean(props.data.options?.showPagination)
        const totalRows = props.data.list.length
        const startIdx = showPagination ? (currentPage.value - 1) * pageSize.value : 0
        const endIdx = showPagination ? startIdx + pageSize.value : totalRows
        const visibleRows = props.data.list.slice(startIdx, endIdx)
        const summaryColKeys = new Set(
          cols.filter(c => c.options?.enableSummary || c.type === 'number' || c.type === 'formula').map(c => c.key)
        )
        const firstSummaryIdx = cols.findIndex(c => summaryColKeys.has(c.key))

        return (
          <Selection {...useAttrs()} {...params}>
            <div class={[ns.b(), 'er-subform-table-wrap']}>
              {!typeProps.value.disabled && (addData.length || unref(isEditModel)) ? (
                <div class="er-subform-toolbar">
                  <el-button size="small" type="primary" plain onClick={() => !unref(isEditModel) && handleAdd()}>+ 新增</el-button>
                  <el-button size="small" type="danger" plain disabled={unref(isEditModel) || !selectedRowIndexes.value.length} onClick={handleDeleteSelectedRows}>- 删除</el-button>
                  {allowCopyRow ? (
                    <el-button size="small" plain disabled={unref(isEditModel) || !selectedRowIndexes.value.length} onClick={handleCopySelectedRows}>复制</el-button>
                  ) : null}
                </div>
              ) : null}
              <table class="er-subform-grid">
                <thead>
                  <tr>
                    {showSelection ? (
                      <th style="width: 36px; text-align: center;">
                        <el-checkbox
                          modelValue={totalRows > 0 && selectedRowIndexes.value.length === totalRows}
                          onChange={(val) => toggleAllSelected(val)}
                        />
                      </th>
                    ) : null}
                    {showIndex ? <th style="width: 46px; text-align: center;">序号</th> : null}
                    {cols.map(col => {
                      const defaultMinWidth =
                        col.options?.colWidth ||
                        (col.type === 'textarea'
                          ? '220px'
                          : col.type === 'selectDict' || col.type === 'select'
                          ? '168px'
                          : col.type === 'date'
                          ? '150px'
                          : col.type === 'time'
                          ? '108px'
                          : col.type === 'number'
                          ? '104px'
                          : '132px')
                      return (
                        <th key={col.key} style={{ width: col.options?.colWidth || undefined, minWidth: defaultMinWidth, textAlign: 'center' }}>
                          {col.label}
                          {col.options?.required ? <span style="color: #dc2626; margin-left: 2px;">*</span> : null}
                        </th>
                      )
                    })}
                  </tr>
                </thead>
                <tbody>
                  {visibleRows.map((row, localIdx) => {
                    const realIdx = startIdx + localIdx
                    const rowCells = getRowCellList(row)
                    return (
                      <tr key={realIdx}>
                        {showSelection ? (
                          <td style="text-align: center;">
                            <el-checkbox
                              modelValue={selectedRowIndexes.value.includes(realIdx)}
                              onChange={(val) => toggleRowSelected(realIdx, val)}
                            />
                          </td>
                        ) : null}
                        {showIndex ? <td style="text-align: center;">{realIdx + 1}</td> : null}
                        {cols.map((col, cIdx) => {
                          const cellField = rowCells.find(c => c.key === col.key) || rowCells[cIdx]
                          if (cellField && cellField.options) {
                            cellField.options.isShowLabel = false
                          }
                          return (
                            <td key={col.key} style={{ textAlign: col.options?.align || 'center' }}>
                              {cellField ? (
                                <SubformRowProvider subformKey={props.data.key || props.data.id} rowIndex={realIdx}>
                                  <LayoutDragGable data-layout-type={'subform-cell'} data={[cellField]} parent={props.data} />
                                </SubformRowProvider>
                              ) : null}
                            </td>
                          )
                        })}
                      </tr>
                    )
                  })}
                </tbody>
                {summaryColKeys.size > 0 && totalRows > 0 ? (
                  <tfoot>
                    <tr>
                      {showSelection ? <td></td> : null}
                      {showIndex ? <td></td> : null}
                      {cols.map((col, cIdx) => {
                        if (summaryColKeys.has(col.key)) {
                          return (
                            <td key={col.key} style="text-align: center; color: #dc2626; font-weight: 600;">
                              {computeColumnSum(col)}
                            </td>
                          )
                        }
                        if (cIdx === firstSummaryIdx - 1) {
                          return <td key={col.key} style="text-align: right; color: #dc2626; font-weight: 600;">合计</td>
                        }
                        return <td key={col.key}></td>
                      })}
                    </tr>
                  </tfoot>
                ) : null}
              </table>
              {showPagination ? (
                <div class="er-subform-pagination">
                  <el-pagination
                    v-model:current-page={currentPage.value}
                    v-model:page-size={pageSize.value}
                    total={totalRows}
                    page-sizes={[10, 20, 50]}
                    size="small"
                    layout="total, prev, pager, next, sizes, jumper"
                  />
                </div>
              ) : null}
            </div>
          </Selection>
        )
      }

      return (
        <Selection
          {...useAttrs()}
          {
            ...params
          }
        >
          <div class={ns.b()}>
            <el-form-item
              {...typeProps.value}
            >
              <div
                class={[ns.e('content')]}
              >
                {
                  props.data.list.map((node, index) =>
                    (
                      <div
                        class={[
                          ns.e('item'),
                          !unref(isEditModel) && !typeProps.value.disabled && ns.e('edit')
                        ]}
                        {...utils.addTestId('SubformLayout:item')}
                      >
                        <div
                          class={[ns.e('button')]}>
                          <el-button
                            size="large"
                            circle
                          >
                            {index + 1}
                          </el-button>
                          {!typeProps.value.disabled && (
                            <el-button
                              size="large"
                              circle
                              type="danger"
                              onClick={() => props.data.list.splice(index, 1)}
                              icon={<Icon class={[ns.e('icon')]} icon="delete"></Icon>}
                            >
                            </el-button>
                          )}
                        </div>
                        {
                          (() => {
                            // 移动端卡片式渲染无 PC 表头：强制显示子表字段 label，避免出现无标题空白输入框
                            if (!unref(isPc)) {
                              const showLabelsRecursive = (items) => {
                                if (!Array.isArray(items)) return
                                items.forEach((item) => {
                                  if (!item || typeof item !== 'object') return
                                  if (item.label && item.options && item.options.isShowLabel === false) {
                                    item.options.isShowLabel = true
                                  }
                                  if (Array.isArray(item.columns)) showLabelsRecursive(item.columns)
                                  if (Array.isArray(item.list)) showLabelsRecursive(item.list)
                                })
                              }
                              showLabelsRecursive(node)
                            }
                            return null
                          })()
                        }
                        <LayoutDragGable
                          data-layout-type={'subform'}
                          data={node}
                          ControlInsertion={true}
                          parent={props.data}/>
                      </div>
                    ))
                }
                {
                  (!unref(isEditModel) && computeSummary().length > 0)
                    ? (
                      <div style="margin-top: 8px; padding: 6px 12px; background: var(--el-fill-color-light); border: 1px solid var(--el-border-color-lighter); border-radius: 6px; font-size: 12px; color: var(--el-text-color-regular); display: flex; flex-wrap: wrap; gap: 16px;">
                        <span style="font-weight: 600; color: var(--el-text-color-primary);">列合计：</span>
                        {computeSummary().map(item => (
                          <span>{item.label}: <strong style="color: #4f46e5;">{item.sum}</strong></span>
                        ))}
                      </div>
                    )
                    : ''
                }
                {
                  (!typeProps.value.disabled && !ExtraParams.inSubformDefaultValueComponent && addData.length)
                    ? (<div
                  class={[ns.e('addButton')]}
                  style="display: flex; align-items: center; gap: 12px; margin-top: 6px;"
                  {...utils.addTestId('SubformLayout:addButton')}
                >
                  <el-button
                    link
                    type="primary"
                    onClick={!unref(isEditModel) && handleAdd}
                  >
                    + 添加明细行
                  </el-button>
                  {
                    !unref(isEditModel) && unref(isPc) && props.data?.options?.enableCsv === true
                      ? (
                        <>
                          <el-button link type="info" onClick={handleExportCsv}>导出 CSV</el-button>
                          <el-button link type="info" onClick={() => fileInputRef.value?.click()}>导入 CSV</el-button>
                          <input ref={fileInputRef} type="file" accept=".csv" style="display: none" onChange={handleImportCsv} />
                        </>
                      )
                      : ''
                  }
                </div>)
                    : ''
                }
              </div>
            </el-form-item>
          </div>
        </Selection>
      )
    }
  }
})
