<template>
  <div>
    <BasicTable @register="registerTable" :showIndexColumn="true" :indexColumnProps="indexColumnProps">
      <template #bodyCell="{ column, record }">
        <template v-if="column.key === 'instanceState'">
          <span>
            {{ handleState(record.instanceState) }}
          </span>
        </template>
        <template v-if="column.key === 'taskActorList'">
          <span v-if="record?.taskActorList && record?.taskActorList.length > 0">
            {{record.taskActorList?.map(e => e.actorName).join('、')}}
          </span>
          <span v-else>无</span>
        </template>
      </template>
      <!--操作栏-->
      <template #action="{ record }">
        <TableAction :actions="getTableAction(record)" />
      </template>
    </BasicTable>
    <!-- 表单区域 -->
    <ProcessEditorModal @register="registerModal" @success="handleSuccess"/> 
    <!-- 允许抄送 -->
    <make-copy-dialog v-if="makeCopyVisible" :instanceId="itemInstanceId" type="monitor" v-model="makeCopyVisible" :task-id="''" @success-cb="handleSuccess"/>
    <!-- 转交审批弹窗 -->
    <deliver-to-review-dialog
      v-if="deliverToVisible"
      v-model="deliverToVisible"
      :taskIdList="itemTaskList"
      :instanceId="itemInstanceId"
       type="monitor"
      @success-cb="handleSuccess"
    />
    <!-- 跳转弹窗 -->
    <JumpApproveDialog v-if="rollbackVisible" v-model="rollbackVisible" :taskId="itemTaskId" :instanceId="itemInstanceId" @success-cb="handleSuccess"/>
  </div>
</template>

<script lang="ts" name="processMonitor" setup>
  import { BasicTable, TableAction } from '@/components/BpmTable';
  import { useModal } from '@/components/Modal';
  import { useListPage } from '@/hooks/system/useListPage';
  import { searchFormSchema, columnsList } from './data';
  import { getDictItems } from '@/api/common/api';
  import { list } from './api';
  import { useListCacheStore } from '@/store/modules/listCache';
  import { useListCache } from '@/hooks/system/useListCache';
  import { onMounted, ref } from 'vue';
  import useTaskProcessStore from '@/store/modules/taskProcess';
  import ProcessEditorModal from './processEditorModal.vue'
  import makeCopyDialog from '@/views/bpm/approve/components/makeCopyDialog.vue';
  import DeliverToReviewDialog from '@/views/bpm/approve/components/deliverToReviewDialog.vue';
  import JumpApproveDialog from './jumpApproveDialog.vue'
  const listCacheStore = useListCacheStore();
  const taskProcessInfo = useTaskProcessStore();

  const dictList:any = []
  const makeCopyVisible = ref(false)
  const deliverToVisible = ref(false)
  const rollbackVisible = ref(false)
  const itemInstanceId = ref()
  const itemTaskList = ref([])//未操作者list
  const itemTaskId = ref('')
  //注册model
  const [registerModal, { openModal }] = useModal();

  //注册table数据
  const { tableContext } = useListPage({
    tableProps: {
      title: '流程监控',
      api: list,
      showTableSetting: false,
      beforeFetch: (params) => {
        const { processName, currentNodeName, instanceId, instanceState, businessData, pageNo, pageSize } = params;
        params.column = ''
        params.order = ''
        params.data = {}
        params.page = pageNo
        let queryParam = Object.assign({}, params);
        listCacheStore.setCacheInfo('processMonitor', queryParam);
        queryParam.data.processName = processName
        queryParam.data.businessData = businessData
        queryParam.data.currentNodeName = currentNodeName
        queryParam.data.instanceId = instanceId
        // queryParam.data.completed = completed
        queryParam.data.instanceState = instanceState ? instanceState.split(',') : []
        return queryParam;
      },
      columns: columnsList,
      formConfig: {
        labelWidth: 180,
        autoAdvancedCol: 4,
        showAdvancedButton: false,
        schemas: searchFormSchema,
        autoSubmitOnEnter: true,
        fieldMapToNumber: [],
      },
      actionColumn: {
        width: 220,
        fixed: 'right',
      },
    },
  });

  const INSTANCE_STATE_MAP: Record<string, string> = {
    '-1': '暂存待审',
    '0': '审批中',
    '1': '已通过',
    '2': '已拒绝',
    '3': '已撤销',
    '4': '已终止',
    '5': '已作废',
  }
  const handleState = (state) => {
    const key = String(state ?? '');
    if (dictList.value && dictList.value.length > 0) {
      return dictList.value.find((e) => String(e.value) === key)?.title || INSTANCE_STATE_MAP[key] || key;
    }
    return INSTANCE_STATE_MAP[key] || key;
  }

  /**
   * 序号列配置
   */
  const indexColumnProps = {
    dataIndex: 'index',
    width: '15px',
  };

  const [registerTable, { reload, getForm, setPagination }] = tableContext;
  const { restoreCache, getStoreCache } = useListCache({
    cacheName: 'processMonitor',
    form: getForm,
    pagination: setPagination,
    stateFields: [],
  });

  /**
   * 新增事件
   */
  function handleAdd() {
    openModal(true, {
      isUpdate: false,
      showFooter: true,
    });
  }

  /**
   * 流程数据修改
   */
  async function onEdit(record: Recordable) {
    // taskProcessInfo.setCurrentTaskRow(record);
    openModal(true, {
      record,
      isUpdate: true,
      showFooter: true,
    });
  }

  /**
   * 模型修改
   * @param record 当前行数据
   */
  async function onModelEdit(record: Recordable) {
    // 调用详情API获取完整数据
    // await queryById({ id: record.id }, (data) => {
    //   // 复用编辑表单，但设置为只读
    //   openModal(true, {
    //     record: data,
    //     isUpdate: true,
    //     showFooter: false,
    //     isDetail: true,
    //   });
    // });
  }

  /**
   * 删除事件
   */
  async function handleDelete(record) {
    // await deleteOne({ id: record.id }, handleSuccess);
  }
  /**
   * 成功回调
   */
  function handleSuccess() {
    reload();
  }

  const onMakeCopy = (record) => {
    itemInstanceId.value = record.instanceId
    makeCopyVisible.value = !makeCopyVisible.value
  }

  //转交审批
  const onDeliverTo = (record) => {
    itemTaskList.value = record.taskActorList
    deliverToVisible.value = !deliverToVisible.value
  }

    //任务跳转
  const onJumpTo = (record) => {
    itemTaskId.value = record.taskId.length > 0 ? record.taskId[0] : ''
    itemInstanceId.value = record.instanceId
    rollbackVisible.value = !rollbackVisible.value
  }


  /**
   * 获取表格操作按钮配置
   * @param record 当前行数据
   * @returns 操作按钮配置数组
   */
  function getTableAction(record) {
    return [
      {
        label: '流程修改',
        onClick: onEdit.bind(null, record),
      },
      {
        label: '抄送',
        onClick: onMakeCopy.bind(null, record),
      },
      {
        label: '转交',
        ifShow: record.taskId?.length > 0,
        onClick: onDeliverTo.bind(null, record),
      },
      {
        label: '跳转',
        ifShow: record.taskId?.length > 0,
        onClick: onJumpTo.bind(null, record),
      }
    ];
  }

  onMounted(async () => {
    if (restoreCache()) {
      setTimeout(() => reload(), 50);
    }
  })


</script>

<style scoped></style>
