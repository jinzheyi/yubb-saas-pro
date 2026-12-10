import { defineComponent, resolveComponent, watch, useAttrs, defineAsyncComponent, unref, nextTick, inject } from 'vue'
import Selection from '@/components/flowComponents/packages/formEditor/components/Selection/selectElement.jsx'
import LayoutDragGable, { dragGableWrap } from './DragGable.jsx'
import hooks from '@/components/flowComponents/packages/hooks'
import utils from '@/components/flowComponents/packages/utils'
import _ from 'lodash-es'
import ControlInsertionPlugin from './ControlInsertionPlugin.js'
export default defineComponent({
  name: 'InlineLayout',
  props: {
    data: Object,
    parent: Array
  },
  setup (props) {
    const ER = inject('Everright')
    const ns = hooks.useNamespace('InlineLayout')
    // watch(() => props.data.columns, (newVal) => {
    //   if (!newVal.length) {
    //     props.data.context.delete()
    //   }
    // }, {
    //   deep: true
    // })
    watch(() => props.data.columns.length, (newVal, oldVal) => {
      if (!newVal) {
        props.data.context.delete()
      }
      if (newVal !== oldVal) {
        utils.syncWidthByPlatform(props.data.columns, ER.state.platform, ER.props.layoutType === 1)
      }
    })
    const dragOptions = {
      direction: 'horizontal'
    }
    return () => {
      const hiddenClass = _.get(props.data, 'columns[0].options.hidden', false) ? 'hidden' : ''
      return (
        <div
          class={[ns.b(), hiddenClass]}>
          <LayoutDragGable
            data-layout-type={'inline'}
            class={''}
            type={'inline'}
            {...dragOptions}
            data={props.data.columns}
            parent={props.parent}/>
            {/* parent={props.data}/> */}
        </div>
      )
    }
  }
})
