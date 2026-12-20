<template>
  <!-- 地区树（数据由平台统一维护：platform_area 表，DB 化；支持新增/修改/删除） -->
  <ContentWrap>
    <div class="mb-10px flex items-center">
      <el-button
        type="primary"
        plain
        @click="openCreate()"
        v-hasPermi="['system:area:create']"
      >
        <Icon icon="ep:plus" class="mr-5px" />新增一级地区
      </el-button>
      <span class="ml-10px text-gray-400">编号 90000000+ 为平台维护新增的节点；存在子节点的地区不可删除</span>
    </div>
    <div style="width: 100%; height: 640px">
      <!-- AutoResizer 自动调节大小 -->
      <el-auto-resizer>
        <template #default="{ height, width }">
          <!-- Virtualized Table 虚拟化表格：高性能，解决表格在大数据量下的卡顿问题 -->
          <el-table-v2
            :columns="columns"
            :data="list"
            :width="width"
            :height="height"
            expand-column-key="id"
          />
        </template>
      </el-auto-resizer>
    </div>
  </ContentWrap>

  <!-- 表单弹窗：新增 / 修改 -->
  <AreaForm ref="formRef" @success="getList" />
</template>
<script setup lang="tsx">
import { h } from 'vue'
import type { Column } from 'element-plus'
import { ElButton } from 'element-plus'
import * as AreaApi from '@/api/system/area'
import { checkPermi } from '@/utils/permission'
import AreaForm from './AreaForm.vue'

defineOptions({ name: 'SystemArea' })

const message = useMessage() // 消息弹窗

const TYPE_LABELS: Record<number, string> = {
  1: '国家',
  2: '省份',
  3: '城市',
  4: '区县',
  5: '街道'
}

// 表单弹窗
const formRef = ref()

// 表格的 column 字段
const columns: Column[] = [
  {
    dataKey: 'id',
    title: '编号',
    width: 200,
    fixed: true,
    key: 'id' // 树形展开对应的 key
  },
  {
    dataKey: 'name',
    title: '地名',
    width: 260,
    key: 'name'
  },
  {
    key: 'type',
    dataKey: 'type',
    title: '类型',
    width: 120,
    cellRenderer: ({ rowData }: { rowData: AreaApi.AreaSaveVO & { type?: number } }) =>
      rowData.type ? TYPE_LABELS[rowData.type] || rowData.type : ''
  },
  {
    width: 220,
    key: 'actions',
    title: '操作',
    cellRenderer: ({ rowData }: { rowData: any }) => {
      return h('div', { class: 'flex gap-5px' }, [
        checkPermi(['system:area:create'])
          ? h(
              ElButton,
              {
                link: true,
                type: 'primary',
                onClick: () => openCreate(rowData.id)
              },
              () => '新增下级'
            )
          : null,
        checkPermi(['system:area:update'])
          ? h(
              ElButton,
              {
                link: true,
                type: 'primary',
                onClick: () => openUpdate(rowData)
              },
              () => '修改'
            )
          : null,
        checkPermi(['system:area:delete'])
          ? h(
              ElButton,
              {
                link: true,
                type: 'danger',
                onClick: () => handleDelete(rowData)
              },
              () => '删除'
            )
          : null
      ])
    }
  }
]

// 表格的数据
const list = ref([])

/** 获得数据列表 */
const getList = async () => {
  list.value = await AreaApi.getAreaTree()
}

/** 新增（parentId 为空 = 新增一级，挂在"中国"下） */
const openCreate = (parentId?: number) => {
  formRef.value.open('create', list.value, { parentId })
}

/** 修改 */
const openUpdate = (row: { id: number; name: string }) => {
  formRef.value.open('update', list.value, { id: row.id, name: row.name })
}

/** 删除 */
const handleDelete = async (row: { id: number; name: string }) => {
  try {
    await message.delConfirm(`确认删除地区「${row.name}」？`)
    await AreaApi.deleteArea(row.id)
    message.success('删除成功')
    await getList()
  } catch {}
}

/** 初始化 **/
onMounted(() => {
  getList()
})
</script>
