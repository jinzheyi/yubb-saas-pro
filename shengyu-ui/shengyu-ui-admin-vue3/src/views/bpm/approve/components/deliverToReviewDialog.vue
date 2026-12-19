<template>
  <!-- 转交审批弹窗 -->
  <el-dialog v-model="reviewVisibleDialog" class="le-dialog" title="转交审批" width="700" destroy-on-close :close-on-click-modal="false">
    <el-form ref="formRef" v-loading="uploadLoading" label-position="top" element-loading-text="图片上传中..." :model="form" label-width="80px">
      <el-form-item label="转交方式" prop="type">
        <el-radio-group v-model="form.type">
          <el-radio label="0">
            转办
            <el-tooltip effect="dark" content="把审批任务完全交给对方处理，对方审批后进入下一节点，原审批人不再持有该任务。" placement="top">
              <el-button text :icon="QuestionFilled" style="padding: 0"/>
            </el-tooltip>
          </el-radio>
          <el-radio label="1">
            委派
            <el-tooltip effect="dark" content="临时请对方先处理，对方处理后会回到你这里确认（可归还/收回）。" placement="top">
              <el-button text :icon="QuestionFilled" style="padding: 0"/>
            </el-tooltip>
          </el-radio>
          <el-radio label="2">
            代理
            <el-tooltip effect="dark" content="由代理人在本任务上代为处理，处理结果视同你本人操作。" placement="top">
              <el-button text :icon="QuestionFilled" style="padding: 0"/>
            </el-tooltip>
          </el-radio>
        </el-radio-group>
      </el-form-item>
      <el-form-item label="当前审批节点" prop="approveTask" v-if="type == 'monitor'">
        <el-select v-model="approveTask" placeholder="请选择当前审批节点">
          <el-option v-for="item in taskIdList" :key="item.taskId" :label="item.actorName" :value="item.taskId" />
        </el-select>
      </el-form-item>
      <el-form-item label="转交给" prop="userId">
        <div class="flex flex-align-center">
          <el-tooltip content="选择人员" placement="bottom">
            <el-button style="width: 32px" @click="selectHandler({}, 1)">
              <svg-icon style="font-size: 18px" icon-class="flow-user-add" />
            </el-button>
          </el-tooltip>
          <FlowNodeAvatar v-for="(item, index) in assigneesItemObject" :key="index" :name="item.name" style="margin-top: 5px" />
        </div>
      </el-form-item>
      <el-form-item label="审批意见" prop="content">
        <el-input v-model="form.content" type="textarea" placeholder="请输入审批意见" :maxlength="200" show-word-limit/>
      </el-form-item>
      <el-form-item prop="fileArgs" label="附件">
        <ApprovalFileUpload v-model="form.fileArgs" />
      </el-form-item>
    </el-form>
    <template #footer>
      <span class="dialog-footer">
        <el-button :loading="btnDisabled" class="dialog-btn" @click="closeDialog">取 消</el-button>
        <el-button type="primary" :loading="btnDisabled" class="dialog-btn" @click="submitForm">确 定</el-button>
      </span>
    </template>
    <!--  选择人员/角色-->
    <use-select :maxSelected="1" ref="useSelectRef" v-bind="active_selectOpts" @update:selected="updateActive_assigneeMap" :bid="'61ce8527-8b7c-4a06-8917-e4050e66b37d'"/>
  </el-dialog>
</template>

<script setup>
  import { computed, onMounted, reactive, ref, toRefs, nextTick } from 'vue';
  import ApprovalFileUpload from '@/views/bpm/approve/components/ApprovalFileUpload.vue';
  import { QuestionFilled } from '@element-plus/icons-vue';
  import user from '@/api/bpm/system/user';
  import { processTransferApi, transferMonitor } from '@/api/bpm/processTask';
  import { ElMessage } from 'element-plus';
  import { debounce } from 'lodash-es';
  import UseSelect from '@/components/flowComponents/scWorkflow/select.vue';
  import FlowNodeAvatar from '@/components/flowComponents/Flow/FlowNodeAvatar.vue';
  import SvgIcon from '@/components/flowComponents/SvgIcon/index.vue';

  const props = defineProps({
    modelValue: {
      type: Boolean,
      default: false,
    },
    taskIdList: {
      type: Array,
      default: () => {
        return []
      },
    },
    taskId: {
      type: String,
      default: undefined
    },
    type: {
      type: String,
      default: 'default'
    },
  });
  const btnDisabled = ref(false);
  const approveTask = ref('')
  const form = reactive({
    content: '',
    userId: '',
    type: '0',
    fileArgs: [],
  });
  const formRef = ref(null);
  const uploadLoading = ref(false);
  const userOptList = ref([]);
  const $myEmit = defineEmits(['update:modelValue', 'successCb']);
  const datas = reactive({
    btnDisabled: false,
    active_selectOpts: {},
    useSelectRef: null,
    active_assigneeKey: null,
    assigneesItemObject: [],
  });
  const { active_selectOpts, useSelectRef, active_assigneeKey, assigneesItemObject } = toRefs(datas);

  // 获取用户
  const getUserList = async () => {
    var params = {
      data: {
        keyword: null,
        departmentId: null,
      },
      page: 1,
      pageSize: 99999,
    };
    // const res = await user.userPageApi(params);
    // userOptList.value = res.records.map((item) => {
    //   return {
    //     value: item.id,
    //     label: item.username,
    //   };
    // });
  };

  const submitForm = debounce(() => {
    if (!form.type) {
      ElMessage({
        message: '请选择转方式',
        type: 'warning',
      });
      return false;
    }
    if (!Array.isArray(assigneesItemObject.value) || assigneesItemObject.value.length === 0) {
      ElMessage({
        message: '请选择转交人',
        type: 'warning',
      });
      return false;
    }
    if(props.taskIdList.length > 0 && props.type == 'monitor' && !approveTask.value) {
      ElMessage({
        message: '请选择当前审批节点',
        type: 'warning',
      });
      return false;
    }
    btnDisabled.value = true;
    const formData = {
      ...form,
      type: Number(form.type),
      taskId: props.type == 'monitor' ? approveTask.value : props.taskId,
    };
    formRef.value
      .validate()
      .then(async (valid) => {
        if (valid) {
          formData.assigneeList = assigneesItemObject.value.map((item) => {
            return {
              userId: item.id,
              username: item.name,
            };
          });
        
          if(props.type == 'monitor') {
            const data = await transferMonitor(formData)
            if (!data) {
              ElMessage({
                message: '执行失败',
                type: 'error',
              });
              return false;
            }
          } else {
            const data = await processTransferApi(formData);
            if (!data) {
              ElMessage({
                message: '执行失败',
                type: 'error',
              });
              return false;
            }
          }
          
          $myEmit('successCb');
          closeDialog();
          btnDisabled.value = false;
        }
      })
      .catch((err) => {
        console.error('挂起订单表单拦截', err);
        btnDisabled.value = false;
      });
  });

  const closeDialog = () => {
    $myEmit('update:modelValue', false);
  };

  onMounted(() => {
    getUserList();
  });

  const reviewVisibleDialog = computed({
    get() {
      return props.modelValue;
    },
    set(val) {
      $myEmit('update:modelValue', val);
    },
  });

  // 选择用户处理函数
  const selectHandler = (item, type) => {
    let config = { assignees: [], type };
    if (item.selectMode === 1) {
      config.selectOpts = { maxSelected: 1 };
    }

    config.selectOpts = { ...config.selectOpts };

    active_assigneeKey.value = item.nodeKey;
    active_selectOpts.value = config.selectOpts || {};
    nextTick(() => {
      useSelectRef.value.open(type, config.assignees);
    });
  };

  // 更新选择的用户
  const updateActive_assigneeMap = (assignees) => {
    assigneesItemObject.value = assignees;
  };

  const clearValidate = () => {};
</script>

<style scoped lang="scss">
  .example-img-box {
    width: 100% !important;
  }

  .example-img-box .el-form-item__content {
    display: block;
  }
</style>
