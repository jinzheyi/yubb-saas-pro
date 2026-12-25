<template>
  <!-- 抄送人 -->
  <el-dialog v-model="makeCopyVisible" class="le-dialog" :title="$t('bpm.k0465')" width="700" destroy-on-close :close-on-click-modal="false">
    <el-form ref="ruleFormRef" style="max-width: 600px" label-width="auto" status-icon :label-position="'top'">
      <el-form-item :label="$t('bpm.k0654')" prop="person" :rules="[{ required: true, message: $t('bpm.k0655') }]">
        <div class="flex flex-align-center">
          <el-tooltip :content="$t('ui.addUser')" placement="bottom">
            <el-button style="width: 32px" @click="selectHandler({}, 1)">
              <svg-icon style="font-size: 18px" icon-class="flow-user-add" />
            </el-button>
          </el-tooltip>
          <FlowNodeAvatar v-for="(item, index) in assigneesItemObject" :key="index" :name="item.name" style="margin-top: 5px" />
        </div>
      </el-form-item>

      <el-form-item :label="$t('bpm.k0659')" prop="content">
        <el-input v-model="content" type="textarea" :placeholder="$t('ui.enterContent')" :maxlength="200" show-word-limit/>
      </el-form-item>
      <!-- <el-form-item label="开启后抄送人需开启提交" prop="content">
        <el-checkbox v-model="ccSubmit" label="抄送人需要提交"></el-checkbox>
      </el-form-item> -->

    </el-form>
    <template #footer>
      <span class="dialog-footer">
        <el-button :loading="btnDisabled" class="dialog-btn" @click="closeDialog">{{ $t('bpm.k0290') }}</el-button>
        <el-button type="primary" :loading="btnDisabled" class="dialog-btn" @click="submitForm">{{ $t('bpm.k0997') }}</el-button>
      </span>
    </template>

    <!--  选择人员/角色-->
    <use-select ref="useSelectRef" v-bind="active_selectOpts" @update:selected="updateActive_assigneeMap" :bid="'61ce8527-8b7c-4a06-8917-e4050e66b37d'"/>
  </el-dialog>
</template>

<script setup>
  import { computed, reactive, watch, toRefs, nextTick } from 'vue';
  import UseSelect from '@/components/flowComponents/scWorkflow/select.vue';
  import { debounce } from 'lodash-es';
  import FlowNodeAvatar from '@/components/flowComponents/Flow/FlowNodeAvatar.vue';
  import process from '@/api/bpm/process';
  import { ElMessage } from 'element-plus';
  import SvgIcon from '@/components/flowComponents/SvgIcon/index.vue';
import { bt } from '@/utils/bpmI18n'

  const props = defineProps({
    modelValue: {
      type: Boolean,
      default: false,
    },
    taskId: {
      type: String,
      default: undefined,
    },
    instanceId: {
      type: String,
      default: undefined,
    },
    type: {
      type: String,
      default: 'detail' //是否是流程详情来还是流程监控来 detail | monitor
    }
  });
  const datas = reactive({
    btnDisabled: false,
    active_selectOpts: {},
    useSelectRef: null,
    active_assigneeKey: null,
    assigneesItemObject: [],
    content: '',
    ccSubmit: false
  });

  const { btnDisabled, active_selectOpts, useSelectRef, active_assigneeKey, assigneesItemObject, content, ccSubmit } = toRefs(datas);

  const $myEmit = defineEmits(['update:modelValue', 'successCb']);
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

  const updateActive_assigneeMap = (assignees) => {
    assigneesItemObject.value = assignees;
  };

  const instanceIdComputed = computed(() => {
    return props.instanceId
  })

  const submitForm = debounce(async () => {
    if (btnDisabled.value) return;
    if (!Array.isArray(assigneesItemObject.value) || !assigneesItemObject.value.length) {
      ElMessage({
        message: bt('bpm.k1273'),
        type: 'warning',
      });
      return false;
    }
    btnDisabled.value = true;
    const params = {
      instanceId: instanceIdComputed.value,
      taskId: props.taskId,
      userIds: assigneesItemObject.value.map((item) => item.id),
      content: content.value,
      ccSubmit: ccSubmit.value
    };
    try {
      if (props.type == 'detail') {
        await process.carbonCopyProcessApi(params);
      } else {
        await process.monitorCarbonCopy(params);
      }
      $myEmit('successCb');
      closeDialog();
    } catch (error) {
      console.error(error);
    } finally {
      btnDisabled.value = false;
    }
  });

  const closeDialog = () => {
    $myEmit('update:modelValue', false);
  };

  const makeCopyVisible = computed({
    get() {
      return props.modelValue;
    },
    set(val) {
      $myEmit('update:modelValue', val);
    },
  });

  const clearValidate = () => {};
</script>

<style scoped lang="scss"></style>
