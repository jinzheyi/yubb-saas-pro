
<template>
  <div class="other-settings-wrapper" v-if="isDataReady">
    <div class="other-settings-panel">
      <div class="other-settings-setting-item">
        <div class="_1zQ9x381ImhBju8yBmxOez">提交人权限</div>
        <div class="_2j8sMpwI4XNYcuEeV6f56-">
          <div class="other-setting-checkbox-item">
            <el-checkbox v-model="flowInfo.processSetting.allowRevocation" label="允许撤销审批中的申请" />
            <!-- <p class="revoke-setting-sub-text mtb10">第一个审批节点通过后，提交人仍可撤销申请（配置前已发起的申请不生效）</p> -->
          </div>
          <template v-if="false">
            <div class="other-setting-checkbox-item">
              <el-checkbox label="允许撤销31天内通过的审批" />
              <p class="revoke-setting-sub-text mtb10">员工可申请撤销已通过的审批（配置前已通过的审批不可撤销）</p>
            </div>
            <div class="other-setting-checkbox-item">
              <el-checkbox label="允许修改31天内通过的审批" />
              <p class="revoke-setting-sub-text mtb10">提交人可申请修改已通过的审批，用于销假等场景（仅可修改一次，配置前已发起的审批不可修改）</p>
            </div>
            <div class="other-setting-checkbox-item">
              <el-checkbox label="允许代他人提交" />
              <p class="revoke-setting-sub-text mtb10">代提人和实际提交人都需在该审批的发起范围内，提交后将共享审批单后续状态</p>
            </div>
          </template>
        </div>
      </div>
      <div class="other-settings-setting-item">
        <div class="_1zQ9x381ImhBju8yBmxOez">审批人权限</div>
        <div class="_2j8sMpwI4XNYcuEeV6f56-">
          <el-checkbox v-model="flowInfo.processSetting.allowRevocationNextNode" label="审批之后在下一个节点未处理前是否允许撤销当前审批（配置前已发起的审批不生效）" />
        </div>
      </div>
      <div class="other-settings-setting-item">
        <div class="_1zQ9x381ImhBju8yBmxOez">参与者权限</div>
        <div class="_2j8sMpwI4XNYcuEeV6f56-">
          <el-checkbox v-model="flowInfo.processSetting.allowCcAfterEnd" label="流程结束后，是否允许流程参与者进行手动抄送（配置前已发起的审批不生效）" />
        </div>
      </div>
      <div class="other-settings-setting-item">
        <div class="_1zQ9x381ImhBju8yBmxOez">连续审批节点设置</div>
        <div class="_2j8sMpwI4XNYcuEeV6f56-">
          <el-radio-group v-model="flowInfo.processSetting.repeatOperateSkip" class="other-settings-radio-group">
            <el-radio :label="3">不自动同意，每个节点都需要审批</el-radio>
            <el-radio :label="1">仅审批一次，后续重复的审批节点均自动同意</el-radio>
            <el-radio :label="2">仅针对连续审批的节点自动同意</el-radio>
          </el-radio-group>
        </div>
      </div>
      
      <div v-if="false" class="other-settings-setting-item">
        <div class="_1zQ9x381ImhBju8yBmxOez">审批人设置</div>
        <div class="_2j8sMpwI4XNYcuEeV6f56-">
          <div class="other-setting-checkbox-item">
            <el-checkbox label="允许审批人批量处理" />
            <p class="revoke-setting-sub-text mtb10">勾选后，审批人在处理此流程的任务时，可一次批量处理多个任务</p>
          </div>
          <div class="other-setting-checkbox-item">
            <el-checkbox label="开启秒批提示" />
            <p class="revoke-setting-sub-text mtb10">若审批人浏览单据小于3秒或通过快捷审批处理，系统会在审批记录中进行标记</p>
          </div>
          <div class="other-setting-checkbox-item">
            <el-checkbox label="可在审批卡片上进行快捷审批" />
            <p class="revoke-setting-sub-text mtb10">可在审批bot的消息卡片、移动端列表卡片上进行快捷操作，无需进入具体详情页操作</p>
          </div>
        </div>
      </div>

      <div v-if="false" class="other-settings-setting-item">
        <div class="_1zQ9x381ImhBju8yBmxOez">转发设置</div>
        <div class="_2j8sMpwI4XNYcuEeV6f56-">
          <div class="other-setting-checkbox-item">
            <el-checkbox label="仅可转发给审批相关人员" />
            <p class="revoke-setting-sub-text mtb10">审批单仅可被转发给申请人、审批人、抄送人，不能被转发给其他人</p>
          </div>
        </div>
      </div>

      <div v-if="false" class="other-settings-setting-item">
        <div class="_1zQ9x381ImhBju8yBmxOez">效率统计</div>
        <div class="_2j8sMpwI4XNYcuEeV6f56-">
          <div class="other-setting-checkbox-item">
            <el-checkbox label="该流程数据不纳入效率统计" />
            <p class="revoke-setting-sub-text mtb10">在效率诊断（包括团队、个人、管理员看板）中排除该流程的审批耗时数据</p>
          </div>
        </div>
      </div>


    </div>
  </div>
</template>
<script setup name="ExtendSet">
  import { onMounted, nextTick, ref, reactive} from 'vue'
  import useFlowStore from '@/store/modules/flow';
  import process from '@/api/bpm/process';
  

  const paramTags = ref([])
  const flowInfo = useFlowStore();
  flowInfo.processSetting.repeatOperateSkip = 3;
  const isDataReady = ref(false);

  // 当前激活的输入框和光标位置
  const activeInput = ref(null)
  const cursorPosition = ref(0)

  // 字段状态和错误信息
  const fieldStatus = reactive({})
  const fieldErrors = reactive({})

  const validate = () => {
    // 根据后续的业务需求 调整 validate 的功能
    return new Promise((resolve, reject) => {
      resolve();
    });
  };

  // 自定义指令
const vParameterInput = {
  mounted(el) {
    const input = el.querySelector('input') || el
    const handleFocus = () => {
      activeInput.value = input
      cursorPosition.value = input.selectionStart
    }
    
    const handleInput = () => {
      cursorPosition.value = input.selectionStart
    }
    
    input.addEventListener('focus', handleFocus)
    input.addEventListener('click', handleFocus)
    input.addEventListener('input', handleInput)
    input.addEventListener('keyup', handleInput)
    
    // 清理函数
    return () => {
      input.removeEventListener('focus', handleFocus)
      input.removeEventListener('click', handleFocus)
      input.removeEventListener('input', handleInput)
      input.removeEventListener('keyup', handleInput)
    }
  }
}

  //获取参数列表
  const queryParamsList = async () => {
    const res = await process.getTemplateParam();
    paramTags.value = res
  }

  //  替换参数
  const insertParameter = (param) => {
    if (!activeInput.value) return
  
    const input = activeInput.value
    const start = cursorPosition.value
    const currentValue = input.value || ''
    
    // 确保参数值包含 {}，如果没有就加上
    let paramValue = param.value
    if (!paramValue.startsWith('{') || !paramValue.endsWith('}')) {
      paramValue = `{${param.value}}`
    }
    
    // 在光标位置插入参数
    const newValue = currentValue.slice(0, start) + paramValue + currentValue.slice(start)
    input.value = newValue
    input.dispatchEvent(new Event('input'))
    
    // 更新光标位置到参数后面
    const newPosition = start + paramValue.length
    cursorPosition.value = newPosition
    input.setSelectionRange(newPosition, newPosition)
    input.focus()
  }

  onMounted(async () => {
    flowInfo.ensureDataStructure();
    await nextTick();
    queryParamsList()
    console.log('flowInfo1111===>',flowInfo.processSetting);
    isDataReady.value = true;
  })
  defineExpose({
    validate,
  });
</script>
<style scoped lang="scss">
  .other-settings-wrapper {
    box-sizing: border-box;
    padding: 20px 24px;
    overflow-y: auto;
    height: 100%;
    background-color: var(--ai-canvas, var(--el-bg-color-page));
  }

  .other-settings-panel {
    width: 100%;
    box-sizing: border-box;
    padding: 8px 32px;
    background-color: var(--ai-surface, var(--el-bg-color));
    border: 1px solid var(--ai-border, var(--el-border-color-lighter));
    border-radius: 14px;
    box-shadow: var(--ai-shadow-card);
    text-align: left;
  }

  .other-settings-setting-item {
    display: flex;
    align-items: flex-start;
    gap: 24px;
    padding: 20px 0;
    border-bottom: 1px solid var(--ai-border, var(--el-border-color-lighter));

    &:last-child {
      border-bottom: none;
    }

    ._1zQ9x381ImhBju8yBmxOez {
      width: 140px;
      padding-top: 2px;
      color: var(--ai-text-strong, var(--el-text-color-primary));
      font-size: 14px;
      font-weight: 500;
      line-height: 22px;
      white-space: nowrap;
      flex-shrink: 0;
      flex-grow: 0;
    }

    ._2j8sMpwI4XNYcuEeV6f56- {
      flex: 1;
      min-width: 0;
    }

    :deep(.el-checkbox) {
      height: auto;
      align-items: flex-start;
      white-space: normal;

      .el-checkbox__input {
        margin-top: 3px;
      }

      .el-checkbox__label {
        line-height: 22px;
        white-space: normal;
        color: var(--ai-text, var(--el-text-color-regular));
      }
    }

    .other-settings-radio-group {
      display: flex;
      flex-wrap: wrap;
      gap: 10px 28px;

      :deep(.el-radio) {
        margin-right: 0;
        height: 26px;
      }
    }
  }
  .other-settings-wrapper,
  .other-settings-panel {
    display: flex;
    flex-direction: column;
    //align-items: center;
  }

  .revoke-setting-sub-text {
    //color: #646a73;
    font-size: 14px;
    margin-top: 4px;
    line-height: 22px;
    margin-left: 24px;
    &.mtb10 {
      margin-bottom: 10px;
    }
  }

  :deep(.other-setting-checkbox-item) {
    .el-checkbox {
      height: var(--el-checkbox-height, 20px);
      &.is-checked {
        .el-checkbox__label {
          color: var(--el-color-info-light);
        }
      }
    }
  }

  .message-set-card {
    display: flex;
    align-items: center;
    row-gap: 15px;
    column-gap: 30px;
    flex-wrap: wrap;
    .set-box {
      display: flex;
      align-items: center;
      .label {
        flex-shrink: 0;
      }
      .value {
        width: 100%
      }
    }
  }
  .oa-message {
    margin-top: 20px;
    display: flex;
    flex-direction: column;
    row-gap: 20px;
    column-gap: 20px;
    .title {
      font-weight: 700;
    }
    .message-set-card {
      margin-left: 10px;
    }
  }
  .parameter-toolbar {
    margin-bottom: 8px;
  }

  .parameter-tags {
    display: flex;
    gap: 8px;
    flex-wrap: wrap;
  }

  .parameter-tag {
    background: #f0f7ff;
    border: 1px solid #1890ff;
    color: #1890ff;
    padding: 4px 8px;
    border-radius: 4px;
    font-size: 12px;
    cursor: pointer;
    transition: all 0.2s;
  }

</style>
