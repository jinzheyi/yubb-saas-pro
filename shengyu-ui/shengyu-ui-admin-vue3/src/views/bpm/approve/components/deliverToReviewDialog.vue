<template>
  <!-- 转交审批弹窗 -->
  <el-dialog v-model="reviewVisibleDialog" class="le-dialog" :title="$t('bpm.k1331')" width="700" destroy-on-close :close-on-click-modal="false">
    <el-form ref="formRef" v-loading="uploadLoading" label-position="top" element-loading-text="图片上传中..." :model="form" label-width="80px">
      <el-form-item :label="$t('bpm.k1332')" prop="type">
        <el-radio-group v-model="form.type">
          <el-radio value="0">
            {{ $t('bpm.k1335') }}
            <el-tooltip effect="dark" :content="$t('bpm.k0663')" placement="top">
              <el-button text :icon="QuestionFilled" style="padding: 0"/>
            </el-tooltip>
          </el-radio>
          <el-radio value="1">
            {{ $t('bpm.k0417') }}
            <el-tooltip effect="dark" :content="$t('bpm.k0087')" placement="top">
              <el-button text :icon="QuestionFilled" style="padding: 0"/>
            </el-tooltip>
          </el-radio>
          <el-radio value="2">
            {{ $t('bpm.k0112') }}
            <el-tooltip effect="dark" :content="$t('bpm.k0973')" placement="top">
              <el-button text :icon="QuestionFilled" style="padding: 0"/>
            </el-tooltip>
          </el-radio>
        </el-radio-group>
      </el-form-item>
      <el-form-item :label="$t('bpm.k0582')" prop="approveTask" v-if="type == 'monitor'">
        <el-select v-model="approveTask" :placeholder="$t('bpm.k1271')">
          <el-option v-for="item in taskIdList" :key="item.taskId" :label="item.actorName" :value="item.taskId" />
        </el-select>
      </el-form-item>
      <el-form-item :label="$t('bpm.k1333')" prop="userId">
        <div class="flex flex-align-center">
          <el-tooltip :content="$t('bpm.k1372')" placement="bottom">
            <el-button style="width: 32px" @click="selectHandler({}, 1)">
              <svg-icon style="font-size: 18px" icon-class="flow-user-add" />
            </el-button>
          </el-tooltip>
          <FlowNodeAvatar v-for="(item, index) in assigneesItemObject" :key="index" :name="item.name" style="margin-top: 5px" />
        </div>
      </el-form-item>
      <el-form-item :label="$t('ui.approvalComment')" prop="content">
        <el-input v-model="form.content" type="textarea" :placeholder="$t('bpm.k1238')" :maxlength="200" show-word-limit/>
      </el-form-item>
      <el-form-item prop="fileArgs" :label="$t('ui.attachment')">
        <ApprovalFileUpload v-model="form.fileArgs" />
      </el-form-item>
    </el-form>
    <template #footer>
      <span class="dialog-footer">
        <el-button :loading="btnDisabled" class="dialog-btn" @click="closeDialog">{{ $t('bpm.k0290') }}</el-button>
        <el-button type="primary" :loading="btnDisabled" class="dialog-btn" @click="submitForm">{{ $t('bpm.k0997') }}</el-button>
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
import { bt } from '@/utils/bpmI18n'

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

  const submitForm = debounce(async () => {
    if (btnDisabled.value) return;
    if (!form.type) {
      ElMessage({
        message: bt('bpm.k1295'),
        type: 'warning',
      });
      return false;
    }
    if (!Array.isArray(assigneesItemObject.value) || assigneesItemObject.value.length === 0) {
      ElMessage({
        message: bt('bpm.k1294'),
        type: 'warning',
      });
      return false;
    }
    if (props.taskIdList.length > 0 && props.type == 'monitor' && !approveTask.value) {
      ElMessage({
        message: bt('bpm.k1271'),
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
    try {
      const valid = await formRef.value?.validate();
      if (!valid) return;
      formData.assigneeList = assigneesItemObject.value.map((item) => ({
        userId: item.id,
        username: item.name,
      }));
      const data = props.type == 'monitor' ? await transferMonitor(formData) : await processTransferApi(formData);
      if (!data) {
        ElMessage({
          message: bt('bpm.k0647'),
          type: 'error',
        });
        return;
      }
      $myEmit('successCb');
      closeDialog();
    } catch (err) {
      console.error('转交表单拦截', err);
    } finally {
      btnDisabled.value = false;
    }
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
    const currentSelected = Array.isArray(assigneesItemObject.value) ? assigneesItemObject.value : [];
    const config = { assignees: currentSelected, type, selectOpts: {} };
    if (item.selectMode === 1) {
      config.selectOpts = { maxSelected: 1 };
    }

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
