<template>
  <div class="le-select-role">
    <el-input :model-value="modelValue" style="display: none" />
    <el-tooltip v-if="!disabled" :content="$t('bpm.k1406')" placement="left">
      <el-button style="width: 32px" @click="selectHandler">
        <svg-icon style="font-size: 18px" icon-class="flow-group-add" />
      </el-button>
    </el-tooltip>
    <FlowNodeAvatar v-for="(item, i) of modelValue" :key="i" :name="item.name">
      <template #avatar>
        <svg-icon icon-class="flow-group" color="#fff" />
      </template>
    </FlowNodeAvatar>
    <el-dialog v-model="dialogVisible" class="le-dialog" :title="$t('bpm.k1406')" :width="520" destroy-on-close append-to-body>
      <div class="sc-user-select sc-user-select-role">
        <div class="sc-user-select__left">
          <div class="sc-user-select__select">
            <div v-loading="dataInfo.loading" class="sc-user-select__tree">
              <el-scrollbar>
                <el-tree
                  ref="treeRef"
                  class="menu"
                  :data="dataInfo.list"
                  :node-key="roleProps.key"
                  :props="roleProps"
                  show-checkbox
                  check-strictly
                  check-on-click-node
                  :expand-on-click-node="false"
                  :default-checked-keys="selectedIds"
                  @check-change="checkChange"
                />
              </el-scrollbar>
            </div>
          </div>
        </div>
        <div class="sc-user-select__toicon">
          <el-icon><ArrowRight /></el-icon>
        </div>
        <div class="sc-user-select__selected">
          <header>{{ $t('bpm.selectedCount', { count: selected.length }) }}</header>
          <ul style="padding: 0; margin: 0">
            <el-scrollbar>
              <li v-for="(item, index) in selected" :key="item.id">
                <span class="name">
                  <span class="truncate">{{ item.name || '-' }}</span>
                </span>
                <span class="actions">
                  <el-button v-if="index !== 0" icon="ArrowUp" circle size="small" @click="sortItem(index, 'up')" />
                  <el-button v-if="index !== selected.length - 1" icon="ArrowDown" circle size="small" @click="sortItem(index, 'down')" />
                  <el-button type="danger" icon="Delete" circle size="small" @click="removeItem(index)" />
                </span>
              </li>
            </el-scrollbar>
          </ul>
        </div>
      </div>
      <template #footer>
        <el-button @click="dialogVisible = false">{{ $t('bpm.k0293') }}</el-button>
        <el-button type="primary" @click="submit">{{ $t('bpm.k1005') }}</el-button>
      </template>
    </el-dialog>
  </div>
</template>
<script lang="tsx" setup>
  import { watch, unref, ref, computed, PropType } from 'vue';
  import FlowNodeAvatar from '@/components/flowComponents/Flow/FlowNodeAvatar.vue';
  import role from '@/api/bpm/system/role.ts';
  import { ElMessage } from 'element-plus';
import { bt } from '@/utils/bpmI18n'

  defineOptions({ name: 'LeSelectRole' });
  const emit = defineEmits(['update:modelValue', 'change', 'input', 'update:visible', 'getCurRow']);
  type Item = { name: string; id: string; [key: string]: any };
  const props = defineProps({
    modelValue: {
      type: Array as PropType<Item[]>,
      default: () => [],
    },
    min: { type: Number, default: 0 },
    max: { type: Number, default: 999999 },
    disabled: {
      type: Boolean,
      default: false,
    },
    // params: {
    // 	type: Object
    // }
  });
  const treeRef = ref();
  const dialogVisible = ref(false);
  const dataInfo = ref({ list: [], loading: false });
  const roleProps = {
    key: 'id',
    label: 'name',
    children: 'children',
  };

  // 命中的数据
  const selected = ref<Item[]>([]);
  const selectedIds = computed(() => {
    return selected.value.map((v) => v.id);
  });
  watch(
    () => props.modelValue,
    (vals) => {
      selected.value = JSON.parse(JSON.stringify(vals || []));
    },
    {
      immediate: true,
      deep: true,
    }
  );
  const checkChange = (data, checked) => {
    if (checked) {
      selected.value.push({
        id: data.id,
        name: data.name,
      });
    } else {
      const idx = selected.value.findIndex((v) => v.id === data.id);
      if (idx >= 0) {
        selected.value.splice(idx, 1);
      }
    }
  };
  const removeItem = (index: number) => {
    selected.value.splice(index, 1);
    treeRef.value?.setCheckedKeys(selectedIds.value);
  };
  const sortItem = (index: number, type: 'down' | 'up') => {
    const _list = selected.value;
    const cur = _list[index];
    let nextIdx = index + 1;
    if (type === 'up') {
      nextIdx = index - 1;
    }
    _list[index] = _list[nextIdx];
    _list[nextIdx] = cur;
  };
  const selectHandler = () => {
    dialogVisible.value = true;
    selected.value = JSON.parse(JSON.stringify(props.modelValue || []));
    const _info = dataInfo.value;
    if (!_info.loading && !_info.list.length) {
      queryRoleData();
    }
  };
  const queryRoleData = () => {
    dataInfo.value.loading = true;
    role
      .rolePageApi({ page: 1, pageSize: 99999 })
      .then((res: any) => {
        dataInfo.value = {
          list: res.records || [],
          loading: false,
        };
      })
      .catch(() => {
        dataInfo.value.loading = false;
      });
  };
  const submit = () => {
    // props.modelValue
    const _selected = selected.value;
    if (!Array.isArray(_selected)) return ElMessage.warning(bt('bpm.k1274'));
    // 最小限制
    if (_selected.length < props.min) return ElMessage.warning(`选中的数据个数不能小于${props.min}条`);
    // 最大限制
    if (_selected.length > props.max) return ElMessage.warning(`选中的数据个数不能大于${props.max}条`);
    dialogVisible.value = false;
    emit('update:modelValue', _selected);
    // emit('change', _selected)
  };
  // const { prefixIcon, suffixIcon, prop, controlsPosition, t_placeholder, size, placeholder, max = 999999999999999, ...local_props } = ctx.attrs
</script>
<style scoped lang="scss">
  .le-select-role {
    display: flex;
    align-items: center;
    gap: 6px;
    flex-wrap: wrap;
    min-height: 32px;
  }
  .sc-user-select {
    display: flex;
    .sc-user-select__left {
      width: 200px;
    }
    .sc-user-select__tree {
      width: 200px;
      //height: 300px;
      //border: none;
      height: 343px;
    }

    .sc-user-select__toicon {
      display: flex;
      justify-content: center;
      align-items: center;
      margin: 0 10px;
    }
    .sc-user-select__toicon i {
      display: flex;
      justify-content: center;
      align-items: center;
      background: #ccc;
      width: 20px;
      height: 20px;
      text-align: center;
      line-height: 20px;
      border-radius: 50%;
      color: #fff;
    }
    .sc-user-select__select {
      display: flex;
      border: 1px solid var(--el-border-color-light);
      background: var(--el-bg-color);
    }
    .sc-user-select__selected {
      height: 345px;
      width: 240px;
      border: 1px solid var(--el-border-color-light);
      background: var(--el-bg-color);
      header {
        height: 43px;
        line-height: 43px;
        border-bottom: 1px solid var(--el-border-color-light);
        padding: 0 15px;
        font-size: 12px;
      }
      ul {
        list-style: none;
        margin: 0;
        padding: 0;
        height: 300px;
        overflow: auto;
      }
      li {
        display: flex;
        align-items: center;
        justify-content: space-between;
        padding: 5px 5px 5px 15px;
        height: 38px;
        .name {
          display: flex;
          align-items: center;
          .el-avatar {
            background: var(--el-color-primary);
            margin-right: 10px;
          }
          label {
          }
        }
        .actions {
          display: inline-flex;
          gap: 6px;
          .el-button + .el-button {
            margin-left: 0;
          }
        }
        &:hover {
          background: var(--el-color-primary-light-9);
        }
      }
    }
  }
</style>
