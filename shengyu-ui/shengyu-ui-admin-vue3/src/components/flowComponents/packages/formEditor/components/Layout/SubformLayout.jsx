import {
  defineComponent,
  useAttrs,
  unref,
  inject,
  onBeforeUnmount
} from 'vue'
import Selection from '@/components/flowComponents/packages/formEditor/components/Selection/selectElement.jsx'
import LayoutDragGable from './DragGable.jsx'
import hooks from '@/components/flowComponents/packages/hooks'
import _ from 'lodash-es'
import utils from '@/components/flowComponents/packages/utils'
import Icon from '@/components/flowComponents/packages/icon'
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
                      <div style="margin-top: 8px; padding: 6px 12px; background: #f8fafc; border-radius: 6px; font-size: 12px; color: #475569; display: flex; flex-wrap: wrap; gap: 16px;">
                        <span style="font-weight: 600; color: #334155;">列合计：</span>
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
                    !unref(isEditModel)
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
