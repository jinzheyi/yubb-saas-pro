<template>
  <el-drawer
    :close-on-click-modal="false"
    class="le-drawer local-launch_drawer-wrap"
    :model-value="modelValue"
    :size="isFullscreen ? '100%' : (isPaperTheme ? '92%' : '80%')"
    append-to-body
    @update:model-value="updateModelValue"
  >
    <template #header>
      <div class="flex items-center justify-between pr-2">
        <div class="flex items-center gap-2">
          <span class="text-base font-semibold text-slate-800">{{ record.processName }}</span>
          <el-tag size="small" type="primary" effect="light">{{ $t('ui.startApproval') }}</el-tag>
        </div>
        <div class="flex items-center gap-2">
          <el-button v-if="isPaperTheme" size="small" type="primary" plain @click="showFlowDrawer = true">
            {{ $t('bpm.k0472') }} ({{ processTimelineList.length }})
          </el-button>
          <WindowZoomToggle v-model="isFullscreen" />
        </div>
      </div>
    </template>
    <div v-if="validateForm.loading" v-loading="true" class="local_loading"></div>
    <div class="launch-meta-row mb-3 flex flex-wrap items-center gap-2 rounded-lg border border-slate-200 bg-slate-50/60 px-3 py-2">
      <span class="shrink-0 text-[13px] font-medium text-slate-600">{{ $t('bpm.k0900') }}</span>
      <el-input
        v-model="launchTitle"
        size="small"
        maxlength="100"
        clearable
        :placeholder="$t('bpm.k1245')"
        class="launch-meta-row__title"
      />
      <el-checkbox v-model="launchUrgent" class="shrink-0">{{ $t('bpm.k0241') }}</el-checkbox>
    </div>
    <div class="info-wrap grid grid-cols-1 gap-6 lg:grid-cols-12">
      <div :class="isPaperTheme ? 'lg:col-span-12' : 'lg:col-span-7'">
        <el-divider content-position="left">{{ record.processName }}表单</el-divider>
        <div class="self-Everright-formEditor">
          <er-form-preview ref="EReditorRef" :is-show-complete-button="false" :file-upload-u-r-i="uploadFileApi" />
        </div>
      </div>
      <div v-if="!isPaperTheme" class="lg:col-span-5">
        <el-divider content-position="left">{{ $t('bpm.k0472') }}</el-divider>
        <el-timeline class="timeline-wrap">
        <el-timeline-item v-for="(v, index) in processTimelineList" :key="index">
          <template v-if="v.conditionNodes">
            <el-radio-group v-model="processChecked[v.nodeKey]" size="small">
              <el-radio-button v-for="c of v.conditionNodes" :key="c.nodeKey" :value="c.nodeKey">{{ c.nodeName }}</el-radio-button>
            </el-radio-group>
          </template>
          <template v-else>
            <div style="padding-bottom: 6px">{{ v.nodeName }}</div>
            <span v-if="v.type === 5" class="text-gray-500">调用子流程 [ {{ v.callProcess?.split?.(':')?.[1] || '' }} ]</span>
            <div v-if="assigneeMap[v.nodeKey]" style="display: flex; align-items: center; gap: 6px; flex-wrap: wrap">
              <template v-if="assigneeMap[v.nodeKey].type === 1">
                <el-tooltip v-if="!assigneeMap[v.nodeKey].disabled" :content="$t('ui.addUser')" placement="left">
                  <el-button style="width: 32px" @click="selectHandler(v.nodeKey, 1)">
                    <svg-icon style="font-size: 18px" icon-class="flow-user-add" />
                  </el-button>
                </el-tooltip>
                <FlowNodeAvatar v-for="(item, idx) in assigneeMap[v.nodeKey].assignees" :key="idx" :id="item.id" :name="item.name" :avatar="item.avatar || ''" style="margin-top: 5px" />
              </template>
              <template v-else>
                <el-tooltip v-if="!assigneeMap[v.nodeKey].disabled" :content="$t('bpm.k0940')" placement="left">
                  <el-button style="width: 32px" @click="selectHandler(v.nodeKey, 3)">
                    <svg-icon style="font-size: 18px" icon-class="flow-group-add" />
                  </el-button>
                </el-tooltip>
                <FlowNodeAvatar v-for="(item, index) in assigneeMap[v.nodeKey].assignees" :key="index" :name="item.name" style="margin-top: 5px">
                  <template #avatar>
                    <svg-icon icon-class="flow-group" color="#fff" />
                  </template>
                </FlowNodeAvatar>
              </template>
            </div>
            <div v-else-if="assigneeDesc[v.nodeKey]">
              <!-- 没有assigneeMap 的情况下 尝试获取描述 -->
              <el-tag>{{ assigneeDesc[v.nodeKey] }}</el-tag>
            </div>
          </template>
        </el-timeline-item>
      </el-timeline>
      </div>
    </div>

    <template #footer>
      <el-button @click="updateModelValue(false)">{{ $t('ui.cancel') }}</el-button>
      <el-button :disabled="validateForm.loading" type="info" style="margin-left: 8px" @click="onSubmit(true)">{{ $t('ui.saveDraft') }}</el-button>
      <el-button :disabled="validateForm.loading" type="primary" style="margin-left: 8px" @click="onSubmit(false)">{{ $t('ui.confirm') }}</el-button>
    </template>
  </el-drawer>
  <!-- 纸质公文表单模式下，审批流程以右侧抽屉侧滑展示，避免长表单底部反复滚动 -->
  <el-drawer
    v-model="showFlowDrawer"
    :title="$t('bpm.k0472')"
    size="420px"
    append-to-body
  >
    <el-timeline class="timeline-wrap">
      <el-timeline-item v-for="(v, index) in processTimelineList" :key="index">
        <template v-if="v.conditionNodes">
          <el-radio-group v-model="processChecked[v.nodeKey]" size="small">
            <el-radio-button v-for="c of v.conditionNodes" :key="c.nodeKey" :value="c.nodeKey">{{ c.nodeName }}</el-radio-button>
          </el-radio-group>
        </template>
        <template v-else>
          <div style="padding-bottom: 6px">{{ v.nodeName }}</div>
          <span v-if="v.type === 5" class="text-gray-500">调用子流程 [ {{ v.callProcess?.split?.(':')?.[1] || '' }} ]</span>
          <div v-if="assigneeMap[v.nodeKey]" style="display: flex; align-items: center; gap: 6px; flex-wrap: wrap">
            <template v-if="assigneeMap[v.nodeKey].type === 1">
              <el-tooltip v-if="!assigneeMap[v.nodeKey].disabled" :content="$t('ui.addUser')" placement="left">
                <el-button style="width: 32px" @click="selectHandler(v.nodeKey, 1)">
                  <svg-icon style="font-size: 18px" icon-class="flow-user-add" />
                </el-button>
              </el-tooltip>
              <FlowNodeAvatar v-for="(item, idx) in assigneeMap[v.nodeKey].assignees" :key="idx" :id="item.id" :name="item.name" :avatar="item.avatar || ''" style="margin-top: 5px" />
            </template>
            <template v-else>
              <el-tooltip v-if="!assigneeMap[v.nodeKey].disabled" :content="$t('bpm.k0940')" placement="left">
                <el-button style="width: 32px" @click="selectHandler(v.nodeKey, 3)">
                  <svg-icon style="font-size: 18px" icon-class="flow-group-add" />
                </el-button>
              </el-tooltip>
              <FlowNodeAvatar v-for="(item, index) in assigneeMap[v.nodeKey].assignees" :key="index" :name="item.name" style="margin-top: 5px">
                <template #avatar>
                  <svg-icon icon-class="flow-group" color="#fff" />
                </template>
              </FlowNodeAvatar>
            </template>
          </div>
          <div v-else-if="assigneeDesc[v.nodeKey]">
            <el-tag>{{ assigneeDesc[v.nodeKey] }}</el-tag>
          </div>
        </template>
      </el-timeline-item>
    </el-timeline>
  </el-drawer>
  <!--  选择人员/角色-->
  <use-select ref="useSelectRef" v-bind="active_selectOpts" @update:selected="updateActive_assigneeMap"/>
</template>
<script setup lang="ts">
  import model from '@/api/bpm/process';
  import { processTaskApprovalInfo } from '@/api/bpm/processTask';
  import { erFormPreview } from '@/components/flowComponents/packages/formEditor';
  import { clearDataSourceRuntimeContext } from '@/components/flowComponents/packages/hooks/use-options-source';
  import { ref, computed, reactive, nextTick, watch } from 'vue';
  import { ElMessage } from 'element-plus';
  import UseSelect from '@/components/flowComponents/scWorkflow/select.vue';
  import FlowNodeAvatar from '@/components/flowComponents/Flow/FlowNodeAvatar.vue';
  import { setTypeOptions_config } from '@/components/flowComponents/scWorkflow/nodes/config';
  import { bt } from '@/utils/bpmI18n';
  import type { ModelContentConfig } from '@/views/bpm/approve/components/config.ts';
  import { getUploadUrl } from '@/utils/upload';
  import WindowZoomToggle from '@/components/flowComponents/scWorkflow/components/WindowZoomToggle.vue';
  const isFullscreen = ref(false);
  const isPaperTheme = ref(false);
  const showFlowDrawer = ref(false);
  const uploadFileApi = ref(getUploadUrl());
  const EReditorRef = ref();
  // 流程标题 / 紧急程度
  const launchTitle = ref('');
  const launchUrgent = ref(false);
  type Props = {
    modelValue: boolean;
    record: { processId: string; processName: string; [key: string]: any };
  };
  const props = defineProps<Props>();
  watch(
    () => props.modelValue,
    (open) => {
      if (open) {
        launchTitle.value = '';
        launchUrgent.value = false;
        // 发起单：实例尚未创建，清空数据源流程上下文（后端按发起人=当前登录用户解析 ${sys.startUserId}）
        clearDataSourceRuntimeContext();
      }
    }
  );
  const emit = defineEmits<{
    'update:modelValue': [bool: boolean]; // 具名元组语法
    update: [value: string];
  }>();
  const updateModelValue = (bool: boolean) => emit('update:modelValue', bool);
  type Assignee = { name: string; id: string };
  type AssigneeSelectOpts = {
    minSelected?: number;
    maxSelected?: number;
    candidateAssignees?: Assignee[];
  };
  type AssigneeItem = {
    type: 1 | 3; // 1: 用户 3: 角色
    assignees: Assignee[];
    disabled?: boolean;
    selectOpts?: AssigneeSelectOpts;
  };
  const useSelectRef = ref();
  const assigneeMap = ref<{
    [key: string]: AssigneeItem;
  }>({});
  const assigneeDesc = ref<{
    [key: string]: string;
  }>({});
  const active_assigneeKey = ref<string>();
  const active_selectOpts = ref<AssigneeSelectOpts>({});
  const updateActive_assigneeMap = (assignees: Assignee[]) => {
    const _cur = assigneeMap.value[active_assigneeKey.value] as AssigneeItem;
    if (_cur) {
      _cur.assignees = assignees;
    }
  };
  const selectHandler = (nodeKey: string, type: 1 | 3) => {
    if (!assigneeMap.value[nodeKey]) {
      assigneeMap.value[nodeKey] = { assignees: [], type } as AssigneeItem;
    }
    const config = assigneeMap.value[nodeKey];
    active_assigneeKey.value = nodeKey;
    active_selectOpts.value = config.selectOpts || {};
    nextTick(() => {
      useSelectRef.value.open(type, config.assignees);
    });
  };
  const validateForm = ref({
    api: {},
    option: {
      submitBtn: false,
    },
    rule: [],
    loading: false,
  });

  const doSubmit = async (saveAsDraft: boolean) => {
    const processId = props.record.processId;
    validateForm.value.loading = true;
    try {
      const formData = EReditorRef.value.getData();
      let processForm: any = {};
      try {
        processForm = JSON.parse(cur_processForm_str || '{}');
      } catch {
        processForm = {};
      }
      processForm = { ...processForm, formData };
      const activeNodeKeys = new Set(processTimelineList.value.map((n: any) => n?.nodeKey).filter(Boolean));
      const _assigneeMap = assigneeMap.value;
      const assigneeMap_ = Object.keys(_assigneeMap).reduce(
        (obj, nodeKey: string) => {
          if (!activeNodeKeys.has(nodeKey)) return obj;
          const _o = _assigneeMap[nodeKey];
          obj[nodeKey] = {
            assigneeList: _o.assignees,
            type: _o.type,
          };
          return obj;
        },
        {} as { [nodeKey: string]: any }
      );
      const res = await model.processLaunchApi({
        processId, // 流程ID
        instanceId: props.record?.instanceId || undefined,
        processForm: JSON.stringify(processForm), // 流程表单JSON内容 & local_value 保存
        assigneeMap: assigneeMap_,
        saveAsDraft,
        title: launchTitle.value.trim() || undefined,
        urgent: launchUrgent.value || undefined,
      });
      ElMessage.success(saveAsDraft ? '已暂存至草稿箱' : '提交成功');
      emit('update', res);
      updateModelValue(false);
    } finally {
      validateForm.value.loading = false;
    }
  };

  const onSubmit = async (saveAsDraft = false) => {
    if (validateForm.value.loading) {
      return;
    }
    if (saveAsDraft) {
      await doSubmit(true);
      return;
    }
    const form = EReditorRef.value.getSelfFormRef();
    form.validate(async (valid) => {
      if (valid) {
        if (EReditorRef.value?.validateLogic) {
          const logicRes = EReditorRef.value.validateLogic();
          if (!logicRes.valid) {
            ElMessage.error(logicRes.messages[0] || '表单逻辑校验未通过');
            return;
          }
        }
        if (EReditorRef.value?.validateEnhance) {
          const enhanceRes = await EReditorRef.value.validateEnhance();
          if (!enhanceRes.valid) {
            ElMessage.error(enhanceRes.message || '自定义提交前校验未通过');
            return;
          }
        }
        // 提交前校验发起人自选审批人（setType === 4）
        const activeKeys = new Set(processTimelineList.value.map((n: any) => n.nodeKey));
        for (const node of processTimelineList.value as any[]) {
          if (+node.type === 1 && node.setType === 4 && activeKeys.has(node.nodeKey)) {
            const picked = assigneeMap.value[node.nodeKey]?.assignees;
            if (!Array.isArray(picked) || picked.length === 0) {
              ElMessage.warning(`请选择「${node.nodeName || '审批节点'}」的审批人`);
              return;
            }
          }
        }
        await doSubmit(false);
      }
    });
  };

  // 当前form 表单数据字符串
  let cur_processForm_str = '{}';
  let cur_formStructure = {};
  const processChecked = reactive<{ [nodeKey: string]: any }>({});
  const modelContentConfig = ref<ModelContentConfig | any>({});
  const packageProcess = (data: ModelContentConfig, list: ModelContentConfig[] = []) => {
    const new_list: ModelContentConfig[] = [data];
    let curData = data;
    while (curData.childNode) {
      new_list.push(curData.childNode);
      curData = curData.childNode;
    }
    return new_list.reduce((_list, config) => {
      // 并行路由 / 包容路由：遍历所有激活分支的子节点
      if (Array.isArray(config.parallelNodes) && config.parallelNodes.length) {
        _list.push(config);
        config.parallelNodes.forEach((branch: any) => {
          if (branch.childNode) {
            packageProcess(branch.childNode, _list);
          }
        });
        return _list;
      }
      if (Array.isArray(config.inclusiveNodes) && config.inclusiveNodes.length) {
        _list.push(config);
        config.inclusiveNodes.forEach((branch: any) => {
          if (branch.childNode) {
            packageProcess(branch.childNode, _list);
          }
        });
        return _list;
      }
      // 条件分支
      if (Array.isArray(config.conditionNodes)) {
        _list.push(config);
        if (Array.isArray(config.conditionNodes) && config.conditionNodes.length) {
          const _val = processChecked[config.nodeKey];
          let condition: any = config.conditionNodes[0];
          if (_val) {
            config.conditionNodes.some((_condition) => {
              if (_condition.nodeKey === _val) {
                condition = _condition;
                return true;
              }
            });
          } else {
            // console.error('else......', condition)
            processChecked[config.nodeKey] = condition.nodeKey;
          }
          // console.warn('条件节点', condition.nodeName)
          if (condition.childNode) {
            packageProcess(condition.childNode, _list);
          }
        }
      } else {
        // 0:发起人 1:审批人 2:抄送人 3:条件审批 4:条件分支 5:办理子流程 6:定时器在务 7:触发器在务 8:并行路由 9:包容路由 10:路由分支
        switch (+config.type) {
          case 0: {
            // 发起人
            // console.error('发起人')
            break;
          }
          case 1: {
            // 审批人
            // 针对审核人 不同情况控制
            if (Reflect.has(config, 'setType')) {
              let disabled = false;
              let selectOpts = {};
              const user_fn = (type: 1 | 3 = 1) => {
                const _key = config.nodeKey;
                if (!assigneeMap.value[_key]) {
                  assigneeMap.value[_key] = { assignees: config.nodeAssigneeList, type, disabled, selectOpts };
                }
              };
              switch (config.setType) {
                case 1:
                  // 指定人员 (不允许重新选择) // 但展示
                  disabled = true;
                  user_fn();
                  break;
                case 2:
                  // 主管 (不需要选择)
                  assigneeDesc.value[config.nodeKey] = config.examineLevel === 1 ? '直接主管' : `发起人的第${config.examineLevel}级主管`;
                  break;
                case 3:
                  // 指定角色（预设审批角色不允许发起人自行篡改替换）
                  const _key = config.nodeKey;
                  if (!assigneeMap.value[_key]) {
                    assigneeMap.value[_key] = { assignees: config.nodeAssigneeList, type: 3, disabled: true };
                  }
                  break;
                case 4:
                  // 发起人自选 (1: 选择一个人, 2: 选择多个人 3: 自选角色)
                  // const isMultiple = config.selectMode === 2
                  let type = 1;
                  if (config.selectMode === 1) {
                    selectOpts = { maxSelected: 1 };
                  }
                  // 插入备选列表 candidateAssignees
                  selectOpts = { ...selectOpts, candidateAssignees: config.nodeCandidate?.assignees };
                  user_fn(config.selectMode === 3 ? 3 : 1);
                  break;
                case 5: // 发起人自己 (不能选择)
                  assigneeDesc.value[config.nodeKey] = bt(setTypeOptions_config[5]);
                  break;
                case 6:
                  // 连续多级主管 (不能选择)
                  assigneeDesc.value[config.nodeKey] = config.examineLevel === 1 ? '直接主管' : `发起人的第${config.examineLevel}级主管`;
                  break;
              }
            }
            break;
          }
          case 2: {
            // 抄送人
            // 选择人员 & allowSelection 控制 true 允许选择 否则  隐藏
            const _key = config.nodeKey;
            if (!assigneeMap.value[_key]) {
              assigneeMap.value[_key] = { assignees: config.nodeAssigneeList, type: 1, disabled: !config.allowSelection };
            }
            break;
          }
          /*case 3: {
					// 条件审批
					console.error('条件审批')
					break
				}
				case 4: {
					// 条件分支
					console.error('条件分支')
					break
				}
				case 5: {
					// 办理子流程
					console.error('办理子流程')
					break
				}
				case 6: {
					// 定时器在务
					console.error('定时器在务')
					break
				}
				case 7: {
					// 触发器在务
					console.error('触发器在务')
					break
				}*/
        }
        _list.push(config);
      }
      return _list;
    }, list as ModelContentConfig[]);
  };
  const processTimelineList = computed(() => {
    return packageProcess(modelContentConfig.value);
  });
  // window.assigneeMap = assigneeMap
  // window.processChecked = processChecked
  // watchEffect(() => {
  // 	console.error(processTimelineList.value, 'processTimelineList')
  // })
  if (props.record?.processId) {
    validateForm.value.loading = true;
    const tasks: Promise<any>[] = [model.processLaunchDetailApi(props.record.processId)];
    if (props.record?.instanceId) {
      tasks.push(
        processTaskApprovalInfo({
          instanceId: props.record.instanceId,
          instanceState: -1,
        }).catch(() => null)
      );
    }
    Promise.all(tasks)
      .then(([res, draftInfo]: any[]) => {
        let modelContent_config: any = {};
        try {
          const modelContent = JSON.parse(res.modelContent);
          modelContent_config = modelContent.nodeConfig ?? modelContent.childNode;
        } catch (e) {}
        modelContentConfig.value = modelContent_config;
        cur_processForm_str = res.processForm || '{}';

        let formStructure: any = {};
        try {
          formStructure = JSON.parse(cur_processForm_str)?.formStructure || {};
        } catch {
          formStructure = {};
        }
        const formConfig = modelContent_config?.extendConfig?.formConfig || [];
        cur_formStructure = formStructure; // 存储一份
        isPaperTheme.value = (cur_formStructure as any)?.config?.pc?.formTheme === 'paper';
        const hiddenIds = new Set(
          formConfig.filter((fi: any) => fi && fi.opera === '2' && fi.id != null).map((fi: any) => String(fi.id))
        );
        const filterLayoutNodes = (nodes: any[]): any[] =>
          (Array.isArray(nodes) ? nodes : []).filter((node: any) => {
            if (!node) return false;
            if (node.id != null && hiddenIds.has(String(node.id))) return false;
            ['list', 'rows', 'columns', 'children'].forEach((k) => {
              if (Array.isArray(node[k])) node[k] = filterLayoutNodes(node[k]);
            });
            return true;
          });
        const newFields = ((cur_formStructure as any)?.fields || []).filter((_field: any) => {
          const matchingFormItem = formConfig.find((formItem: any) => String(formItem.id) == String(_field.id));
          if (matchingFormItem) {
            if (matchingFormItem.opera === '2') {
              return false;
            }
            _field.opera = matchingFormItem.opera;
            if (matchingFormItem.required === true && matchingFormItem.opera === '1') {
              _field.options.required = true;
            }
            // '0': 只读 '1': 编辑 '2': 隐藏
            _field.options.disabled = ['0', '1'].indexOf(matchingFormItem.opera) > -1 ? !Number(matchingFormItem.opera) : false;
          }
          return true;
        });
        cur_formStructure = {
          ...cur_formStructure,
          list: filterLayoutNodes((cur_formStructure as any)?.list || []),
          fields: newFields,
        };

        let draftFormData: any = undefined;
        if (draftInfo) {
          if (draftInfo.title) launchTitle.value = draftInfo.title;
          if (draftInfo.urgent !== undefined) launchUrgent.value = Boolean(draftInfo.urgent);
          if (draftInfo.formContent) {
            try {
              const parsedDraft = typeof draftInfo.formContent === 'string' ? JSON.parse(draftInfo.formContent) : draftInfo.formContent;
              draftFormData = parsedDraft?.formData ?? parsedDraft;
            } catch (e) {}
          }
        }

        nextTick(() => {
          if (draftFormData && typeof draftFormData === 'object') {
            EReditorRef.value?.setData?.(cur_formStructure, draftFormData);
          } else {
            EReditorRef.value?.setData?.(cur_formStructure);
          }
        });
        validateForm.value.rule = newFields;
      })
      .finally(() => {
        validateForm.value.loading = false;
      });
  }
</script>
<style lang="scss">
  .local-launch_drawer-wrap {
    /*.local_loading {
		position: absolute;
		left: 0;
		display: flex;
		align-items: center;
		justify-content: center;
		width: 100%;
		height: 100%;
		z-index: 999;
		background: rgba(0, 0, 0, 0.05);
	}*/
  }
  @media (max-width: 750px) {
    .local-launch_drawer-wrap {
      width: 90vw !important;
    }
  }
</style>
<style scoped lang="scss">
  .launch-meta-row {
    &__title {
      flex: 1 1 240px;
      max-width: 420px;
    }
  }
  .info-wrap {
    //display: flex;
    .form-wrap {
      flex: 1;
    }
    .timeline-wrap {
      //margin-left: 8px;
      flex-shrink: 0;
      padding-left: 60px;
      //padding: 0;
      //width: 360px;
    }

    // 修改everright 表单的样式
    .self-Everright-formEditor {
      :deep(.Everright-formEditor-selectElement) {
        padding: 4px 8px;
      }
      :deep(.Everright-formEditor-TableLayout) {
        padding: 8px !important;
      }
    }
  }
</style>
