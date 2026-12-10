<template>
  <div>
    <BasicTable @register="registerTable" :showIndexColumn="true" :indexColumnProps="indexColumnProps">
      <!--工具按钮-->
      <template #toolbar>
        <el-button type="primary" @click="handleAdd">新增</el-button>
      </template>
      <!--操作栏-->
      <template #action="{ record }">
        <TableAction :actions="getTableAction(record)" />
      </template>
    </BasicTable>
    <!-- 表单弹窗 -->
    <TransferConfigureModal @register="registerModal" @success="handleSuccess" />
  </div>
</template>

<script lang="ts" name="transferConfigure" setup>
  import { BasicTable, TableAction } from '@/components/BpmTable';
  import { useModal } from '@/components/Modal';
  import { useListPage } from '@/hooks/system/useListPage';
  import { useMessage } from '@/hooks/web/useMessage';
  import { searchFormSchema, columnsList } from './data';
  import { list, deleteByIds, toggleEnable } from './api';
  import { useListCacheStore } from '@/store/modules/listCache';
  import { useListCache } from '@/hooks/system/useListCache';
  import { onMounted, ref } from 'vue';
  import TransferConfigureModal from './transferConfigureModal.vue';

  const { createMessage, createConfirm } = useMessage();
  const listCacheStore = useListCacheStore();

  //注册modal
  const [registerModal, { openModal }] = useModal();

  //注册table数据
  const { tableContext } = useListPage({
    tableProps: {
      title: '审批代理配置',
      api: list,
      showTableSetting: false,
      rowKey: 'id',
      beforeFetch: (params) => {
        const { userId, transferId, enable, pageNo, pageSize } = params;
        params.column = '';
        params.order = '';
        params.data = {};
        params.page = pageNo;
        let queryParam = Object.assign({}, params);
        listCacheStore.setCacheInfo('transferConfigure', queryParam);
        queryParam.data.userId = userId;
        queryParam.data.transferId = transferId;
        queryParam.data.enable = enable;
        return queryParam;
      },
      columns: columnsList,
      formConfig: {
        labelWidth: 120,
        autoAdvancedCol: 4,
        showAdvancedButton: false,
        schemas: searchFormSchema,
        autoSubmitOnEnter: true,
        fieldMapToNumber: [],
      },
      actionColumn: {
        width: 180,
        fixed: 'right',
      },
      rowSelection: {
        type: 'checkbox',
      },
    },
  });

  /**
   * 序号列配置
   */
  const indexColumnProps = {
    dataIndex: 'index',
    width: '15px',
  };

  const [registerTable, { reload, getForm, getSelectRowKeys, setPagination }] = tableContext;
  const { restoreCache, getStoreCache } = useListCache({
    cacheName: 'transferConfigure',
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
   * 编辑事件
   */
  async function handleEdit(record: Recordable) {
    openModal(true, {
      record,
      isUpdate: true,
      showFooter: true,
    });
  }

  /**
   * 删除事件
   */
  async function handleDelete(record) {
    createConfirm({
      iconType: 'warning',
      title: '确认删除',
      content: '确定要删除该条记录吗？',
      onOk: async () => {
        await deleteByIds([record.id]);
        createMessage.success('删除成功');
        reload();
      },
    });
  }

  /**
   * 成功回调
   */
  function handleSuccess() {
    reload();
  }

  /**
   * 启用/禁用
   */
  async function handleToggleEnable(record) {
    const action = record.enable === 1 ? '禁用' : '启用';
    createConfirm({
      iconType: 'warning',
      title: `确认${action}`,
      content: `确定要${action}该条记录吗？`,
      onOk: async () => {
        await toggleEnable(record.id, record.enable === 1 ? 0 : 1);
        createMessage.success(`${action}成功`);
        reload();
      },
    });
  }

  /**
   * 获取表格操作按钮配置
   */
  function getTableAction(record) {
    return [
      {
        label: '编辑',
        onClick: handleEdit.bind(null, record),
      },
      {
        label: record.enable === 1 ? '禁用' : '启用',
        onClick: handleToggleEnable.bind(null, record),
      },
      {
        label: '删除',
        color: 'error',
        popConfirm: {
          title: '确认删除？',
          confirm: handleDelete.bind(null, record),
        },
      },
    ];
  }

  onMounted(async () => {
    if (restoreCache()) {
      setTimeout(() => reload(), 50);
    }
  });
</script>

<style scoped></style>
