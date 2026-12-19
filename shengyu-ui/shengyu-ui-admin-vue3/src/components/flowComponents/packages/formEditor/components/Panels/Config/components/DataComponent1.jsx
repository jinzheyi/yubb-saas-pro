import {
  computed,
  defineComponent,
  resolveComponent,
  unref,
  ref,
  watch,
  reactive,
  defineExpose,
  nextTick,
  inject
} from 'vue'
import utils from '@/components/flowComponents/packages/utils'
import hooks from '@/components/flowComponents/packages/hooks'
import Icon from '@/components/flowComponents/packages/icon'
import { dragGableWrap } from '@/components/flowComponents/packages/formEditor/components/Layout/DragGable.jsx'
import _ from 'lodash-es'
import bpmDataSourceApi from '@/api/bpm/datasource'
import { testDynamicOptions, fetchDsColumns } from '@/components/flowComponents/packages/hooks/use-options-source'
import { ElRadioGroup, ElRadioButton, ElAlert, ElTooltip, ElIcon } from 'element-plus'
import { QuestionFilled } from '@element-plus/icons-vue'
export default defineComponent({
  name: 'ConfigData1',
  inheritAttrs: false,
  customOptions: {},
  data () {
    return {
      checkList: [],
      data: [],
      // ============ 动态选项数据源（借鉴 @form-create/designer FetchConfig 思想） ============
      dsList: [],
      dsLoading: false,
      dsTesting: false,
      dsTestRows: null, // 测试取数成功后的映射结果 [{label, value}]
      dsTestError: '',
      dsColumns: [], // 数据源返回的候选列 [{key, sample}]，供「选项文字/选项值」下拉选择
      dsColumnsLoading: false,
      dsColumnsError: ''
    }
  },
  computed: {
    isMultiple () {
      let result = false
      const {
        state,
        target,
        type
      } = hooks.useTarget()
      switch (type.value) {
        case 'checkbox':
          result = true
          break
        case 'select':
        case 'cascader':
          result = target.value.options.multiple
          break
        case 'tabs':
        case 'radio':
          result = false
          break
      }
      return result
    }
  },
  created () {
    const {
      state,
      target,
      type
    } = hooks.useTarget()
    // 缓存 useTarget 引用：inject 仅能在组件上下文内调用，事件回调（methods）里不能再调
    this._ctxState = state
    this._ctxTarget = target
    this._ctxType = type
    // 初始化选项来源（老表单缺省为固定选项，完全向后兼容）+ 预加载数据源列表（设计器为 edit 模式）
    if (target.value && target.value.options) {
      if (!target.value.options.optionSource) {
        target.value.options.optionSource = 'static'
      }
      this.loadDsList()
      if (target.value.options.optionSource === 'datasource' && target.value.options.dsCode) {
        this.loadDsColumns()
      }
    }
    if (state.mode === 'config') {
      this.data = target.value.options.data = target.value.options.data || [...utils.generateOptions(3)]
    } else {
      this.data = _.cloneDeep(state.data?.[target.value.options.dataKey]?.list || [])
    }
    if (this.isMultiple) {
      this.checkList = _.cloneDeep(target.value.options.defaultValue)
    } else {
      this.checkList = [target.value.options.defaultValue]
    }
  },
  methods: {
    async loadDsList () {
      this.dsLoading = true
      try {
        const res = await bpmDataSourceApi.simpleList()
        this.dsList = res || []
      } catch (e) {
        this.dsList = []
      } finally {
        this.dsLoading = false
      }
    },
    // 选数据源后自动拉一次数据，解析出候选列（label/value 选择从手输升级为下拉）
    async loadDsColumns () {
      const opts = this._ctxTarget.value.options
      if (!opts.dsCode) {
        this.dsColumns = []
        this.dsColumnsError = ''
        return
      }
      this.dsColumnsLoading = true
      this.dsColumnsError = ''
      try {
        this.dsColumns = await fetchDsColumns(opts.dsCode)
        if (!this.dsColumns.length) this.dsColumnsError = '数据源暂无数据，请手动填写列名或先在数据源管理中试跑'
      } catch (e) {
        this.dsColumns = []
        this.dsColumnsError = (e && e.message) || '自动获取列失败，可手动填写列名'
      } finally {
        this.dsColumnsLoading = false
      }
    },
    // 测试取数：立即调用数据源并预览映射后的选项（form-create FetchConfig 的"配置即可试跑"体验）
    async handleTestDs () {
      const opts = this._ctxTarget.value.options
      if (!opts.dsCode) {
        this.dsTestError = '请先选择数据源'
        this.dsTestRows = null
        return
      }
      this.dsTesting = true
      this.dsTestError = ''
      try {
        this.loadDsColumns()
        const rows = await testDynamicOptions(opts.dsCode, opts.dsLabelField, opts.dsValueField)
        this.dsTestRows = rows
        if (!rows.length) {
          this.dsTestError = '数据源返回为空，请检查数据源配置'
        }
      } catch (e) {
        this.dsTestRows = null
        this.dsTestError = (e && e.message) || '测试取数失败'
      } finally {
        this.dsTesting = false
      }
    },
    getData () {
      return new Promise((resolve, reject) => {
        const target = this._ctxTarget
        // 数据源动态模式：静态列表保持原样，运行时由 use-options-source 实时拉取
        if (target.value.options.optionSource === 'datasource') {
          resolve({ data: _.cloneDeep(this.data) })
          return
        }
        this.$refs.form.validate((valid) => {
          if (valid) {
            const result = {
              data: _.cloneDeep(this.data),
              defaultValue: ''
            }
            if (this.isMultiple) {
              result.defaultValue = _.intersection(result.data.map(e => e.value), unref(this.checkList))
            } else {
              if (_.find(result.data, { value: unref(this.checkList)[0] }) !== -1) {
                result.defaultValue = unref(this.checkList)[0]
              }
            }
            resolve(result)
          } else {
            reject()
          }
        })
      })
    }
  },
  render (props) {
    const {
      t
    } = hooks.useI18n()
    const ns = hooks.useNamespace('ConfigData1')
    const state = this._ctxState
    const target = this._ctxTarget
    const type = this._ctxType
    const opts = target.value.options || {}
    const typeValue = type.value
    // 仅 select(静态类型)/radio/checkbox 支持切换数据源；cascader 走 DataComponent2、tabs 等布局组件不适用
    const dsEligible = ['radio', 'checkbox'].indexOf(typeValue) > -1 || (typeValue === 'select' && opts.renderType === 1)
    const dsMode = dsEligible && opts.optionSource === 'datasource'
    const validator = ({ field }, value, callback) => {
      const newValue = value.trim()
      if (newValue === '' || newValue === null || newValue === undefined) {
        callback(new Error(t('er.validateMsg.required')))
        return false
      }
      if (field.includes('value')) {
        if (this.data.filter((e) => e.value === newValue).length > 1) {
          callback(new Error(t('er.validateMsg.idUnique')))
          return false
        } else {
          callback()
        }
      } else {
        callback()
      }
    }
    const slots = {
      item: ({ element, index }) => {
        return (
          <tr>
            <td>
              <el-checkbox onChange={(e) => handleChange(e, element)} label={element.value}/>
            </td>
            <td>
              <el-form-item prop={`${index}.value`} rules={{ validator }}>
                <el-input clearable vModel={element.value}></el-input>
              </el-form-item>
            </td>
            <td>
              <el-form-item prop={`${index}.label`} rules={{ validator }}>
                <el-input clearable vModel={element.label}></el-input>
              </el-form-item>
            </td>
            <td>
              <div class={ns.e('operate')}>
                <Icon class={[ns.e('icon')]} onClick={() => this.data.splice(index, 1)} icon="delete"></Icon>
                <Icon class={[ns.e('icon'), 'handle']} icon="move1"></Icon>
              </div>
            </td>
          </tr>
        )
      }
    }
    const handleAction = (type) => {
      switch (type) {
        case 1:
          this.data.push(...utils.generateOptions(1))
          nextTick(() => {
            this.$refs.scrollbar.setScrollTop(this.$refs.scrollbar.wrapRef.scrollHeight)
          })
          break
        case 2:
          // target.value.options.defaultValue = isMultiple.value ? [] : ''
          break
      }
    }
    const handleChange = (value, item) => {
      if (!this.isMultiple) {
        if (!value) {
          return false
        }
        unref(this.checkList).filter(e => e !== item.value).forEach((e) => {
          unref(this.checkList).splice(unref(this.checkList).indexOf(e), 1)
        })
      }
    }
    // ============ 数据源模式区块（来源切换 + 数据源选择 + 字段映射 + 测试取数预览） ============
    const dsSection = () => {
      if (!dsEligible) return null
      return (
        <div style={{ marginBottom: '12px', padding: '10px 12px', borderRadius: '8px', border: '1px solid var(--el-border-color-lighter)', background: 'var(--el-fill-color-lighter)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: dsMode ? '10px' : '0' }}>
            <span style={{ fontSize: '13px', fontWeight: 600, color: 'var(--el-text-color-primary)' }}>选项来源</span>
            <ElRadioGroup
              size="small"
              modelValue={opts.optionSource}
              onUpdate:modelValue={(v) => {
                opts.optionSource = v
                this.dsTestRows = null
                this.dsTestError = ''
              }}
            >
              <ElRadioButton label="static">固定选项</ElRadioButton>
              <ElRadioButton label="datasource">数据源（API）</ElRadioButton>
            </ElRadioGroup>
          </div>
          {dsMode && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: '8px' }}>
              <el-form-item label="数据源" label-width="88px" style={{ marginBottom: 0 }}>
                <el-select
                  size="small"
                  filterable
                  loading={this.dsLoading}
                  modelValue={opts.dsCode}
                  onUpdate:modelValue={(v) => {
                    opts.dsCode = v
                    this.dsTestRows = null
                    this.dsTestError = ''
                    this.dsColumns = []
                    this.dsColumnsError = ''
                    this.loadDsColumns()
                  }}
                  placeholder="选择数据源注册中心中的数据源"
                  style={{ width: '100%' }}
                >
                  {this.dsList.map((ds) => (
                    <el-option key={ds.dsCode} label={`${ds.dsName} (${ds.dsCode})`} value={ds.dsCode} />
                  ))}
                </el-select>
              </el-form-item>
              <el-form-item
                label-width="88px"
                style={{ marginBottom: 0 }}
                v-slots={{ label: () => (
                  <span>
                    选项文字
                    <el-tooltip placement="top" content="下拉里展示给填写人看的文字。选数据源后自动列出返回数据中的候选列（带首行示例值）供选择，也可手输列名；留空则自动识别 label / name / title / text 等常见列。">
                      <el-icon style={{ marginLeft: '2px', cursor: 'help', color: 'var(--el-text-color-secondary)' }}><QuestionFilled /></el-icon>
                    </el-tooltip>
                  </span>
                ) }}
              >
                {this.dsColumns.length ? (
                  <el-select
                    size="small"
                    filterable
                    allow-create
                    default-first-option
                    loading={this.dsColumnsLoading}
                    modelValue={opts.dsLabelField}
                    onUpdate:modelValue={(v) => { opts.dsLabelField = v }}
                    placeholder="自动识别（label / name / title…）"
                    style={{ width: '100%' }}
                  >
                    {this.dsColumns.map((c) => (
                      <el-option key={c.key} label={c.sample ? `${c.key}（示例：${c.sample.slice(0, 16)}）` : c.key} value={c.key} />
                    ))}
                  </el-select>
                ) : (
                  <el-input
                    size="small"
                    clearable
                    loading={this.dsColumnsLoading}
                    modelValue={opts.dsLabelField}
                    onUpdate:modelValue={(v) => { opts.dsLabelField = v }}
                    placeholder="留空自动识别（label / name / title…）"
                  />
                )}
              </el-form-item>
              <el-form-item
                label-width="88px"
                style={{ marginBottom: 0 }}
                v-slots={{ label: () => (
                  <span>
                    选项值
                    <el-tooltip placement="top" content="提交后保存到表单数据里的值（也是条件分支、触发器比较时用的值）。通常选 id / code 类主键列；留空自动识别 value / id / code / key。可在下方映射预览核对「看到的是文字、保存的是值」。">
                      <el-icon style={{ marginLeft: '2px', cursor: 'help', color: 'var(--el-text-color-secondary)' }}><QuestionFilled /></el-icon>
                    </el-tooltip>
                  </span>
                ) }}
              >
                {this.dsColumns.length ? (
                  <el-select
                    size="small"
                    filterable
                    allow-create
                    default-first-option
                    loading={this.dsColumnsLoading}
                    modelValue={opts.dsValueField}
                    onUpdate:modelValue={(v) => { opts.dsValueField = v }}
                    placeholder="自动识别（value / id / code…）"
                    style={{ width: '100%' }}
                  >
                    {this.dsColumns.map((c) => (
                      <el-option key={c.key} label={c.sample ? `${c.key}（示例：${c.sample.slice(0, 16)}）` : c.key} value={c.key} />
                    ))}
                  </el-select>
                ) : (
                  <el-input
                    size="small"
                    clearable
                    loading={this.dsColumnsLoading}
                    modelValue={opts.dsValueField}
                    onUpdate:modelValue={(v) => { opts.dsValueField = v }}
                    placeholder="留空自动识别（value / id / code…）"
                  />
                )}
              </el-form-item>
              {(this.dsColumnsError || this.dsColumnsLoading) && (
                <div style={{ fontSize: '12px', color: 'var(--el-text-color-secondary)' }}>
                  {this.dsColumnsLoading ? '正在读取数据源列…' : this.dsColumnsError}
                </div>
              )}
              <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                <el-button size="small" type="primary" plain loading={this.dsTesting} onClick={() => this.handleTestDs()}>
                  测试取数
                </el-button>
                <span style={{ fontSize: '12px', color: 'var(--el-text-color-secondary)' }}>
                  运行时实时拉取，外部 API 由后端统一代理
                </span>
              </div>
              {this.dsTestError && (
                <ElAlert title={this.dsTestError} type="error" showIcon closable={false} />
              )}
              {this.dsTestRows && this.dsTestRows.length > 0 && (
                <div style={{ fontSize: '12px', color: 'var(--el-text-color-regular)', maxHeight: '160px', overflow: 'auto' }}>
                  <div style={{ fontWeight: 600, marginBottom: '4px' }}>映射预览（前 {Math.min(10, this.dsTestRows.length)} 条 / 共 {this.dsTestRows.length} 条）：</div>
                  {this.dsTestRows.slice(0, 10).map((row, i) => (
                    <div key={i} style={{ padding: '2px 0' }}>
                      看到「{row.label}」，提交保存「{String(row.value)}」
                    </div>
                  ))}
                </div>
              )}
              <ElAlert
                title="动态模式下选项不再手维护；已选值若不在新数据中会原样保留，请谨慎调整选项值列。"
                type="info"
                showIcon
                closable={false}
              />
            </div>
          )}
        </div>
      )
    }
    const staticSection = () => {
      return (
        <div>
          <table class={[ns.e('tableThead')]}>
          <thead>
          <tr>
            <th width="42">{t('er.config.dataComponent1.defaultLabel')}</th>
            <th>{t('er.config.dataComponent1.unique')}</th>
            <th>{t('er.config.dataComponent1.name')}</th>
            <th width="80">{t('er.config.dataComponent1.operate')}</th>
          </tr>
          </thead>
        </table>
        <el-scrollbar ref="scrollbar" height="400px">
          <el-form ref="form" model={this.data}>
            <el-checkbox-group
              vModel={this.checkList}
            >
              <table className={[ns.e('table')]}>
                <thead>
                <tr>
                  <th width="42"></th>
                  <th></th>
                  <th></th>
                  <th width="80"></th>
                </tr>
                </thead>
                <dragGableWrap
                  tag="tbody"
                  list={this.data}
                  handle=".handle"
                  item-key="null"
                  v-slots={slots}
                >
                </dragGableWrap>
              </table>
            </el-checkbox-group>
          </el-form>
        </el-scrollbar>
        <div class={ns.e('button')}>
          <el-button onClick={() => handleAction(1)}>{t('er.config.dataComponent1.add')}</el-button>
        </div>
        </div>
      )
    }
    return (
      <div>
        {dsSection()}
        {!dsMode && staticSection()}
      </div>
    )
  }
})
