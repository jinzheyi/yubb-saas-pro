import hooks from '@/components/flowComponents/packages/hooks'
import utils from '@/components/flowComponents/packages/utils'
import { dragGableWrap } from '@/components/flowComponents/packages/formEditor/components/Layout/DragGable'
import { inject, ref, reactive, nextTick, computed } from 'vue'
import _ from 'lodash-es'
import Icon from '@/components/flowComponents/packages/icon'
import ControlInsertionPlugin from '../../Layout/ControlInsertionPlugin.js'
import { nanoid } from 'nanoid'
export default {
  name: 'Fields',
  inheritAttrs: false,
  customOptions: {},
  props: {
    type: {
      type: Number,
      default: 1
    },
    visible: {}
  },
  setup (props) {
    const ER = inject('Everright')
    const ns = hooks.useNamespace('Fields')
    const {
      t,
      lang
    } = hooks.useI18n()
    const {
      state,
      setSelection
    } = hooks.useTarget()
    const keyword = ref('')
    const normalizedKeyword = computed(() => String(keyword.value || '').trim().toLowerCase())
    const matchElement = (element) => {
      if (!normalizedKeyword.value) return true
      const label = String(utils.fieldLabel(t, element) || '').toLowerCase()
      const type = String(element?.type || '').toLowerCase()
      const id = String(element?.id || '').toLowerCase()
      return label.includes(normalizedKeyword.value) || type.includes(normalizedKeyword.value) || id.includes(normalizedKeyword.value)
    }
    const filteredFieldsConfig = computed(() => {
      const groups = Array.isArray(ER.props.fieldsConfig) ? ER.props.fieldsConfig : []
      return groups
        .map((group) => ({
          ...group,
          list: (group.list || []).filter(matchElement)
        }))
        .filter((group) => group.list.length > 0)
    })
    const openedGroups = computed(() => {
      if (normalizedKeyword.value) {
        return filteredFieldsConfig.value.map((group) => group.id)
      }
      return ER.props.fieldsPanelDefaultOpeneds
    })
    const addStore = (element) => {
      const newElement = reactive(ER.wrapElement(_.cloneDeep(element)))
      state.store.push(newElement)
      utils.addContext(newElement, state.store)
      nextTick(() => {
        setSelection(newElement)
        setTimeout(() => {
          ER.canvesScrollRef.value.setScrollTop(ER.canvesScrollRef.value.wrapRef.scrollHeight)
        }, 100)
      })
    }
    const slots = {
      item: ({ element }) => {
        return (
          <li class={[ER.props.checkFieldsForNewBadge(element) ? ns.is('new') : '']} onClick={() => addStore(element)}>
            <Icon class={[ns.e('icon')]} icon={element.icon}></Icon>
            <span>{utils.fieldLabel(t, element)}</span>
          </li>
        )
      }
    }
    const handleClone = (element) => {
      return reactive(ER.wrapElement(_.cloneDeep(element)))
    }
    const handleMove = (evt, originalEvent) => {
      return true
    }
    const dragOptions = {
      ControlInsertion: true,
      dataSource: 'block',
      direction: 'horizontal',
      scroll: false,
      plugins: [ControlInsertionPlugin(ER)]
    }
    return () => {
      return (
        <ElAside class={[ns.b()]} width={ER.props.fieldsPanelWidth}>
          <div class={[ns.e('search')]}>
            <el-input
              vModel={keyword.value}
              clearable
              size="small"
              placeholder={lang.value === 'en' ? 'Search fields (name/type)' : '搜索字段（名称/类型）'}
            />
          </div>
          <el-scrollbar>
            {filteredFieldsConfig.value.length === 0 ? (
              <el-empty description={lang.value === 'en' ? 'No matching fields' : '未找到匹配字段'} image-size={60} />
            ) : (
              <el-menu
                key={normalizedKeyword.value ? `search-${normalizedKeyword.value}` : 'default'}
                default-openeds={openedGroups.value}>
                {filteredFieldsConfig.value.map((element) => {
                  return (
                    <el-sub-menu
                      index={element.id}
                      v-slots={{
                        title () {
                          return t(`er.fields.${element.id}`)
                        },
                        default () {
                          return (
                            <dragGableWrap
                              class={[ns.e('dragContent')]}
                              list={element.list}
                              clone={handleClone}
                              tag="ul"
                              sort={false}
                              move={handleMove}
                              {...dragOptions}
                              group={
                                { name: 'er-Canves', pull: 'clone', put: false }
                              }
                              item-key="null"
                              v-slots={slots}
                            >
                            </dragGableWrap>
                          )
                        }
                      }}
                    >
                    </el-sub-menu>
                  )
                })}
              </el-menu>
            )}
          </el-scrollbar>
          {/* <DeviceSwitch justifyContent={'flex-end'}></DeviceSwitch> */}
        </ElAside>
      )
    }
  }
}
