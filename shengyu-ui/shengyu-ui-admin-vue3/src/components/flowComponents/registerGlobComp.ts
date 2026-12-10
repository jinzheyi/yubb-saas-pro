import { App } from 'vue';
import SvgIcon from '@/components/flowComponents/SvgIcon/index.vue';
//全局引用icon图标
import * as ElementPlusIconsVue from '@element-plus/icons-vue';
import DialogForm from './FormConfigDialog.vue';
import InputNumber from './InputNumber.vue';
import InputNumberRange from './InputNumberRange.vue';
import FormConfig from './FormConfig/index.vue';
import SearchForm from './SearchForm.vue';
import LeTableColumnsPopover from '@/components/flowComponents/Table/components/TableColumnsPopover.vue';
import DraggableNest from '@/components/flowComponents/DraggableNest.vue';
import LeTable from '@/components/flowComponents/Table/index.vue';
import NoData from '@/components/flowComponents/NoData.vue';
import Icon from '@/components/flowComponents/Icon.vue';
import Select from '@/components/flowComponents/Select/index.vue';
import Chart from '@/components/flowComponents/Chart.vue';
import LeText from '@/components/flowComponents/Text.vue';

import ScWorkflow from '@/components/flowComponents/scWorkflow/index.vue';
// import draggable from 'vuedraggable/src/vuedraggable'

// you want register components
const compList = [
  SvgIcon,
  InputNumber,
  InputNumberRange,
  DialogForm,
  FormConfig,
  SearchForm,
  LeTableColumnsPopover,
  DraggableNest,
  LeTable,
  NoData,
  Icon,
  Select,
  Chart,
  ScWorkflow,
  LeText,
];

export function registerGlobComp(app: App) {
  Object.entries(ElementPlusIconsVue).map(([key, component]) => {
    app.component(key, component);
  });
  compList.forEach((comp) => {
    // eslint-disable-next-line
    // @ts-ignore
    app.component(comp.name || comp.displayName, comp);
  });
}
