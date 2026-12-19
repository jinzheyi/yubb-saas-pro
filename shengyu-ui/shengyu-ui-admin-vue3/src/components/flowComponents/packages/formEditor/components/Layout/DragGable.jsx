import { defineComponent, resolveComponent, watch, useAttrs, useSlots, defineAsyncComponent, unref, nextTick, ref, inject, reactive } from 'vue'
import { isHTMLTag } from '@vue/shared'
import DragGable from 'vuedraggable'
import utils from '@/components/flowComponents/packages/utils'
import hooks from '@/components/flowComponents/packages/hooks'
import _ from 'lodash-es'
import LayoutGridLayout from './GridLayout'
import LayoutTabsLayout from './TabsLayout'
import LayoutCollapseLayout from './CollapseLayout'
import LayoutTableLayout from './TableLayout'
import LayoutInlineLayout from './InlineLayout'
import LayoutSubformLayout from './SubformLayout'
import Selection from '@/components/flowComponents/packages/formEditor/components/Selection/selectElement.jsx'
import ControlInsertionPlugin from './ControlInsertionPlugin'
import FormLabelKey from '@/components/flowComponents/packages/formEditor/components/FormLabelKey'
const dragGableWrap = defineComponent({
	name: 'CustomDragGable',
	components: {
		DragGable
	},
	inheritAttrs: false,
	customOptions: {},
	setup(props) {
		const { isEditModel } = hooks.useTarget()
		return () => {
			const attrs = useAttrs()
			let node = ''
			if (unref(isEditModel)) {
				node = <dragGable {...attrs}>{useSlots()}</dragGable>
			} else {
				const tag = isHTMLTag(attrs.tag) ? attrs.tag : resolveComponent(attrs.tag)
				const { item } = useSlots()
				node = (
					<tag {...attrs.componentData}>
						{attrs.list.map(e => {
							return item({
								element: e
							})
						})}
					</tag>
				)
			}
			return node
		}
	}
})
export { dragGableWrap }
export default defineComponent({
	name: 'DragGableLayout',
	components: {
		// DragGable
	},
	props: {
		isRoot: {
			type: Boolean,
			default: false
		},
		data: Object,
		parent: Object,
		tag: {
			type: String,
			default: 'div'
		},
		type: {
			type: String
		}
	},
	setup(props) {
		const ER = inject('Everright')
		const isInline = props.type === 'inline'
		const ns = hooks.useNamespace('DragGableLayout')
		const { state, isEditModel, isPc, setSelection } = hooks.useTarget()
		const handleMove = e => {
			return true
		}
		const handleAdd = evt => {
			const idx = evt?.newIndex
			if (idx === undefined || idx === null || !Array.isArray(props.data)) return
			let added = props.data[idx]
			if (!added) return
			if (isInline && added.type === 'inline' && Array.isArray(added.columns) && added.columns.length) {
				added = added.columns[0]
				props.data.splice(idx, 1, added)
			}
			const parentTarget = props.parent || props.data
			utils.addContext(added, parentTarget)
			utils.deepTraversal(added, node => {
				if (utils.checkIsField(node)) {
					ER.addField(node)
				}
			})
			nextTick(() => {
				setSelection(added)
			})
		}
		const dragOptions = {
			swapThreshold: 1,
			group: {
				name: 'er-Canves'
			},
			parent: props.parent,
			plugins: [ControlInsertionPlugin(ER)],
			ControlInsertion: true
		}
		const loadComponent = () => {
			let componentMap = {}
			watch(
				() => state.platform,
				() => {
					componentMap = {}
				}
			)
			return {
				findComponent(type, element) {
					let info = componentMap[type + element]
					if (!info) {
						info = componentMap[type + element] = defineAsyncComponent(() => import(`../${type}/${_.upperFirst(element)}/${state.platform}.vue`))
					}
					return info
				}
			}
		}
		const load = loadComponent()
		const slots = {
			item: ({ element }) => {
				let node = ''
				switch (element.type) {
					case 'grid':
						node = <LayoutGridLayout key={element.id} data={element} parent={props.data}></LayoutGridLayout>
						break
					case 'table':
						node = <LayoutTableLayout key={element.id} data={element} parent={props.data}></LayoutTableLayout>
						break
					case 'tabs':
						node = <LayoutTabsLayout key={element.id} data={element} parent={props.data}></LayoutTabsLayout>
						break
					case 'collapse':
						node = <LayoutCollapseLayout key={element.id} data={element} parent={props.data}></LayoutCollapseLayout>
						break
					case 'inline':
						node = <LayoutInlineLayout key={element.id} data={element} parent={props.data}></LayoutInlineLayout>
						break
					case 'subform':
						if (unref(isEditModel) || _.get(state.fieldsLogicState.get(element), 'visible', undefined) !== 0) {
							node = <LayoutSubformLayout key={element.id} data={element} parent={props.data}></LayoutSubformLayout>
						}
						break
					default:
						let TypeComponent = ''
						if (unref(isEditModel) || _.get(state.fieldsLogicState.get(element), 'visible', undefined) !== 0) {
							const typeProps = hooks.useProps(state, element, unref(isPc))
							TypeComponent = load.findComponent('FormTypes', element.type)
							const params = {
								data: element,
								parent: props.data,
								key: element.id
							}
							if (process.env.NODE_ENV === 'test') {
								params['data-field-id'] = `${element.id}`
							}
							if (unref(isPc)) {
								node = (
									// <Selection hasWidthScale hasCopy hasDel hasDrag hasMask data={element} parent={props.data}>
									<Selection hasWidthScale hasCopy hasDel hasDrag hasMask {...params}>
										{element.type !== 'divider' ? (
											<el-form-item
												{...typeProps.value}
												v-slots={element?.options?.isShowLabel === false ? undefined : { label: () => <FormLabelKey node={element} /> }}
											>
												<TypeComponent data={element} params={typeProps.value}></TypeComponent>
											</el-form-item>
										) : (
											<TypeComponent data={element} params={typeProps.value}></TypeComponent>
										)}
									</Selection>
								)
							} else {
								node = (
									<Selection hasWidthScale hasCopy hasDel hasDrag hasMask {...params}>
										<TypeComponent data={element} params={typeProps.value}></TypeComponent>
									</Selection>
								)
							}
						}
						break
				}
				return node
			},
			footer() {
				let node = ''
				if (_.isEmpty(props.data)) {
					if (!props.isRoot) {
						node = <div class={ns.e('dropHere')}>Drop here</div>
					}
				}
				return node
			}
		}
		return () => {
			return (
				<dragGableWrap
					list={props.data}
					handle=".ER-handle"
					class={[ns.b(), unref(isEditModel) && ns.e('edit')]}
					tag={props.tag}
					item-key="id"
					move={handleMove}
					onAdd={handleAdd}
					{...dragOptions}
					v-slots={slots}
					componentData={useAttrs()}
				></dragGableWrap>
			)
		}
	}
})
