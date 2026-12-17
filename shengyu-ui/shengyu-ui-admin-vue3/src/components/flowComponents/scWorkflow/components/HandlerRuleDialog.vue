<template>
  <el-dialog
    :model-value="modelValue"
    :fullscreen="isFullscreen"
    width="940px"
    top="4vh"
    append-to-body
    destroy-on-close
    @update:model-value="$emit('update:modelValue', $event)"
  >
    <template #header>
      <div class="flex items-center justify-between pr-6">
        <span class="text-base font-semibold text-slate-800">动作与多情况规则配置</span>
        <WindowZoomToggle v-model="isFullscreen" />
      </div>
    </template>
    <div class="space-y-4">
      <!-- 运维快速配置向导 -->
      <div class="flex items-center justify-between rounded-lg border border-indigo-100 bg-indigo-50/60 px-3.5 py-2 text-[12px] text-indigo-900">
        <div class="flex items-center gap-2">
          <span class="rounded bg-indigo-600 px-1.5 py-0.5 text-[10px] font-semibold text-white">配置向导</span>
          <span>
            <b>① 何时触发</b>（无条件/按表单条件）→ <b>② 执行什么动作</b>（内置规则或后端业务动作）→ <b>③ 参数映射</b>（把表单字段传给动作）→ <b>④ 在线试算</b>验证效果
          </span>
        </div>
      </div>

      <!-- ① 触发条件（多情况分流） -->
      <div class="rounded-lg border border-slate-200 bg-slate-50/50 p-3.5">
        <div class="mb-2.5 flex items-center justify-between">
          <div class="flex items-center gap-1.5 text-[13px] font-semibold text-slate-800">
            <span class="inline-flex h-5 w-5 items-center justify-center rounded-full bg-indigo-100 text-[11px] text-indigo-700">1</span>
            <span>触发条件（多情况分流）</span>
            <FieldHelpTip content="可配置「只有当表单满足特定条件时才执行本动作」（例如：请假类型 = 年假 时才扣减年假额度）。不配置则无条件执行。" />
          </div>
          <el-radio-group v-model="condEnabled" size="small">
            <el-radio-button :label="false">无条件执行</el-radio-button>
            <el-radio-button :label="true">按条件执行</el-radio-button>
          </el-radio-group>
        </div>

        <div v-if="condEnabled" class="space-y-2 rounded bg-white p-2.5 border border-slate-100">
          <div class="flex items-center gap-2 text-[12px] text-slate-600">
            <span>匹配逻辑：</span>
            <el-radio-group v-model="draft.conditionLogic" size="small">
              <el-radio label="AND">满足全部条件 (且)</el-radio>
              <el-radio label="OR">满足任一条件 (或)</el-radio>
            </el-radio-group>
          </div>
          <div v-for="(c, idx) in draft.conditions" :key="idx" class="flex items-center gap-2">
            <FlowFieldSelect
              v-model="c.field"
              :form-structure="formStructure"
              placeholder="选择表单字段或输入自定义Key"
              size="small"
              style="width: 210px"
              @change="onConditionFieldChange(c)"
            />
            <el-select v-model="c.op" size="small" style="width: 115px" @change="onConditionOpChange(c)">
              <el-option v-for="op in OP_OPTIONS" :key="op.value" :label="op.label" :value="op.value" />
            </el-select>
            <template v-if="c.op !== 'empty' && c.op !== 'not_empty'">
              <el-select v-model="c.valueType" size="small" style="width: 92px" @change="c.value = ''">
                <el-option label="固定值" value="fixed" />
                <el-option label="表单字段" value="field" />
              </el-select>
              <FlowFieldSelect
                v-if="c.valueType === 'field'"
                v-model="c.value"
                :form-structure="formStructure"
                placeholder="选择对比字段"
                size="small"
                class="flex-1"
              />
              <el-select
                v-else-if="getFieldValueOptions(c.field).length > 0 && (c.op === 'in' || c.op === 'not_in')"
                :model-value="splitCommaValues(c.value)"
                multiple
                filterable
                allow-create
                default-first-option
                placeholder="请选择选项（支持多选或输入）"
                size="small"
                class="flex-1"
                @update:model-value="(vals) => (c.value = joinCommaValues(vals))"
              >
                <el-option
                  v-for="opt in getFieldValueOptions(c.field)"
                  :key="opt.value"
                  :label="`${opt.label} (${opt.value})`"
                  :value="opt.value"
                />
              </el-select>
              <el-select
                v-else-if="getFieldValueOptions(c.field).length > 0"
                v-model="c.value"
                filterable
                allow-create
                default-first-option
                placeholder="请选择选项值"
                size="small"
                class="flex-1"
              >
                <el-option
                  v-for="opt in getFieldValueOptions(c.field)"
                  :key="opt.value"
                  :label="`${opt.label} (${opt.value})`"
                  :value="opt.value"
                />
              </el-select>
              <el-input
                v-else
                v-model="c.value"
                :placeholder="c.op === 'in' || c.op === 'not_in' ? '多个值用英文逗号分隔' : '比较值'"
                size="small"
                class="flex-1"
              />
            </template>
            <span v-else class="flex-1 text-[12px] text-slate-400">无需填写比较值</span>
            <el-button link type="danger" size="small" :icon="Delete" @click="draft.conditions.splice(idx, 1)" />
          </div>
          <el-button link type="primary" size="small" :icon="Plus" @click="addCondition">添加条件</el-button>
        </div>
      </div>

      <!-- ② 动作类型与核心配置 -->
      <div class="rounded-lg border border-slate-200 bg-slate-50/50 p-3.5 space-y-3">
        <div class="flex items-center gap-1.5 text-[13px] font-semibold text-slate-800">
          <span class="inline-flex h-5 w-5 items-center justify-center rounded-full bg-indigo-100 text-[11px] text-indigo-700">2</span>
          <span>动作类型与配置</span>
          <FieldHelpTip content="优先推荐使用免代码内置动作（表单字段赋值 / 规则校验拦截）；复杂外部联动可使用动态数据源、Spring Bean 或 Webhook。" />
        </div>

        <el-form label-width="110px" size="small">
          <el-form-item label="动作名称">
            <el-input v-model="draft.label" placeholder="可选，给运维看易懂的备注名（如：扣减年假额度）" />
          </el-form-item>

          <el-form-item label="动作类型" required>
            <el-select v-model="draft.actionCode" filterable placeholder="请选择动作类型（支持搜索名称或编码）" style="width: 100%" @change="handleActionChange">
              <el-option-group v-for="grp in groupedActionOptions" :key="grp.label" :label="grp.label">
                <el-option v-for="act in grp.options" :key="act.actionCode" :label="act.actionName" :value="act.actionCode">
                  <div class="flex items-center justify-between gap-4">
                    <div class="flex items-center gap-1.5">
                      <span>{{ act.actionName }}</span>
                      <span class="rounded bg-slate-100 px-1.5 py-0.5 font-mono text-[10px] text-slate-500">{{ act.actionCode }}</span>
                    </div>
                    <span class="text-xs text-slate-400 truncate max-w-[340px]">{{ act.description || act.sourceLocation }}</span>
                  </div>
                </el-option>
              </el-option-group>
            </el-select>
          </el-form-item>

          <!-- 动作来源与参数说明卡片 -->
          <div v-if="selectedActionMeta" class="mb-3 ml-[110px] rounded-md border border-slate-200 bg-white px-3 py-2 text-[12px] space-y-1.5">
            <div class="flex flex-wrap items-center justify-between gap-2">
              <div class="flex items-center gap-2 text-slate-700">
                <el-tag size="small" :type="selectedActionMeta.category === 'builtin' ? 'success' : selectedActionMeta.category === 'backend_action' ? 'primary' : 'warning'" effect="light">
                  {{ selectedActionMeta.sourceType || (selectedActionMeta.category === 'builtin' ? '系统内置' : '外部/服务') }}
                </el-tag>
                <span class="font-medium">{{ selectedActionMeta.sourceLocation || selectedActionMeta.description }}</span>
                <span class="font-mono text-[11px] text-slate-400">code: {{ selectedActionMeta.actionCode }}</span>
              </div>
              <el-button
                v-if="selectedActionMeta.inputParams?.length"
                type="primary"
                link
                size="small"
                @click="applyRecommendedInputs(true)"
              >
                一键填入推荐入参
              </el-button>
            </div>
            <div v-if="selectedActionMeta.description" class="text-slate-500">{{ selectedActionMeta.description }}</div>
            <div v-if="selectedActionMeta.inputParams?.length || selectedActionMeta.outputParams?.length" class="flex flex-wrap gap-x-4 gap-y-1 pt-0.5 text-[11px]">
              <div v-if="selectedActionMeta.inputParams?.length" class="text-slate-600">
                <span class="font-medium text-slate-700">需要入参：</span>
                <span v-for="(p, idx) in selectedActionMeta.inputParams" :key="p.key">
                  <code class="rounded bg-slate-100 px-1 text-indigo-700">{{ p.key }}</code>({{ p.label }})<span v-if="idx < selectedActionMeta.inputParams.length - 1">、</span>
                </span>
              </div>
              <div v-if="selectedActionMeta.outputParams?.length" class="text-slate-600">
                <span class="font-medium text-slate-700">返回出参：</span>
                <span v-for="(p, idx) in selectedActionMeta.outputParams" :key="p.key">
                  <code class="rounded bg-slate-100 px-1 text-emerald-700">{{ p.key }}</code>({{ p.label }})<span v-if="idx < selectedActionMeta.outputParams.length - 1">、</span>
                </span>
              </div>
            </div>
          </div>

          <!-- 免代码：表单字段赋值 -->
          <template v-if="draft.actionCode === 'set_field'">
            <el-form-item>
              <template #label>
                <span class="inline-flex items-center gap-1">
                  <span>赋值规则</span>
                  <FieldHelpTip content="将固定值、系统变量（如当前时间）或其他表单字段值写入目标表单字段/流程变量，供后续节点或条件分支使用。" />
                </span>
              </template>
              <div class="w-full space-y-2 rounded bg-white p-2.5 border border-slate-100">
                <div v-for="(row, idx) in draft.fieldAssignments" :key="idx" class="flex items-center gap-2">
                  <FlowFieldSelect
                    v-model="row.targetField"
                    :form-structure="formStructure"
                    :include-system-vars="false"
                    placeholder="目标字段（可选或自填）"
                    size="small"
                    style="width: 200px"
                  />
                  <span class="text-slate-400">=</span>
                  <el-select v-model="row.sourceType" size="small" style="width: 110px" @change="row.sourceValue = ''">
                    <el-option label="固定值" value="fixed" />
                    <el-option label="表单字段" value="formField" />
                    <el-option label="系统变量" value="systemVar" />
                  </el-select>
                  <FlowFieldSelect
                    v-if="row.sourceType === 'formField'"
                    v-model="row.sourceValue"
                    :form-structure="formStructure"
                    placeholder="选择来源字段"
                    size="small"
                    class="flex-1"
                  />
                  <el-select v-else-if="row.sourceType === 'systemVar'" v-model="row.sourceValue" placeholder="选择系统变量" size="small" class="flex-1">
                    <el-option label="当前日期时间 (now)" value="now" />
                    <el-option label="当前日期 (today)" value="today" />
                    <el-option label="流程实例ID (instanceId)" value="instanceId" />
                    <el-option label="发起人ID (startUserId)" value="startUserId" />
                    <el-option label="发起人姓名 (startUserName)" value="startUserName" />
                    <el-option label="当前审批人ID (operatorId)" value="operatorId" />
                    <el-option label="当前审批人姓名 (operatorName)" value="operatorName" />
                    <el-option label="当前节点名称 (nodeName)" value="nodeName" />
                    <el-option label="审批操作类型 (actionType)" value="actionType" />
                  </el-select>
                  <el-input v-else v-model="row.sourceValue" placeholder="输入固定值（如：已财务审核）" size="small" class="flex-1" />
                  <el-button link type="danger" size="small" :icon="Delete" @click="draft.fieldAssignments.splice(idx, 1)" />
                </div>
                <el-button link type="primary" size="small" :icon="Plus" @click="addFieldAssignment">添加赋值项</el-button>
              </div>
            </el-form-item>
          </template>

          <!-- 免代码：规则校验拦截 -->
          <template v-else-if="draft.actionCode === 'validate_rule'">
            <el-form-item>
              <template #label>
                <span class="inline-flex items-center gap-1">
                  <span>通过条件</span>
                  <FieldHelpTip content="只有满足以下全部校验规则时才允许放行；不满足时将直接阻断并向用户弹出下方配置的错误提示语。" />
                </span>
              </template>
              <div class="w-full space-y-2 rounded bg-white p-2.5 border border-slate-100">
                <div class="flex items-center gap-2 text-[12px] text-slate-600">
                  <span>校验逻辑：</span>
                  <el-radio-group v-model="draft.validateLogic" size="small">
                    <el-radio label="AND">必须全部满足</el-radio>
                    <el-radio label="OR">满足任一即可</el-radio>
                  </el-radio-group>
                </div>
                <div v-for="(r, idx) in draft.validateRules" :key="idx" class="flex items-center gap-2">
                  <FlowFieldSelect
                    v-model="r.field"
                    :form-structure="formStructure"
                    placeholder="选择待校验字段"
                    size="small"
                    style="width: 200px"
                  />
                  <el-select v-model="r.op" size="small" style="width: 115px">
                    <el-option v-for="op in OP_OPTIONS" :key="op.value" :label="op.label" :value="op.value" />
                  </el-select>
                  <template v-if="r.op !== 'empty' && r.op !== 'not_empty'">
                    <el-select v-model="r.valueType" size="small" style="width: 92px" @change="r.value = ''">
                      <el-option label="固定值" value="fixed" />
                      <el-option label="表单字段" value="field" />
                    </el-select>
                    <FlowFieldSelect
                      v-if="r.valueType === 'field'"
                      v-model="r.value"
                      :form-structure="formStructure"
                      placeholder="选择对比字段（如剩余余额）"
                      size="small"
                      class="flex-1"
                    />
                    <el-input
                      v-else
                      v-model="r.value"
                      placeholder="期望值"
                      size="small"
                      class="flex-1"
                    />
                  </template>
                  <span v-else class="flex-1 text-[12px] text-slate-400">无需填写比较值</span>
                  <el-button link type="danger" size="small" :icon="Delete" @click="draft.validateRules.splice(idx, 1)" />
                </div>
                <el-button link type="primary" size="small" :icon="Plus" @click="addValidateRule">添加校验规则</el-button>
              </div>
            </el-form-item>
            <el-form-item label="拦截提示语" required>
              <el-input v-model="draft.errorMessage" placeholder="如：请假天数不能大于 30 天，请调整后提交！" />
            </el-form-item>
          </template>

          <!-- 数据源 -->
          <el-form-item v-else-if="draft.actionCode === 'datasource'" label="选择数据源" required>
            <el-select v-model="draft.dsCode" filterable placeholder="选择已注册动态数据源" style="width: 100%">
              <el-option v-for="ds in dataSourceOptions" :key="ds.dsCode" :label="`${ds.dsName} (${ds.dsCode})`" :value="ds.dsCode" />
            </el-select>
          </el-form-item>

          <!-- Spring Bean -->
          <template v-else-if="draft.actionCode === 'spring_bean'">
            <el-form-item label="内部服务 Bean" required>
              <div class="flex w-full gap-2">
                <el-select
                  v-model="draft.beanName"
                  filterable
                  allow-create
                  default-first-option
                  placeholder="选择已注册服务或输入 Bean 名"
                  style="flex: 1"
                >
                  <el-option v-for="b in beanOptions" :key="b.beanName" :label="b.label" :value="b.beanName" />
                </el-select>
                <el-input v-model="draft.methodName" placeholder="方法名（默认 execute）" style="width: 200px" />
              </div>
            </el-form-item>
          </template>

          <!-- HTTP Webhook -->
          <el-form-item v-else-if="draft.actionCode === 'http_webhook'" label="回调地址" required>
            <div class="flex w-full gap-2">
              <el-select v-model="draft.method" style="width: 100px">
                <el-option label="POST" value="POST" />
                <el-option label="GET" value="GET" />
              </el-select>
              <el-input v-model="draft.url" placeholder="https://..." class="flex-1" />
            </div>
          </el-form-item>
        </el-form>
      </div>

      <!-- ③ 参数映射与出参回写（外部/数据源/Bean动作显示） -->
      <div v-if="needsParamMapping" class="rounded-lg border border-slate-200 bg-slate-50/50 p-3.5 space-y-3">
        <div class="flex items-center gap-1.5 text-[13px] font-semibold text-slate-800">
          <span class="inline-flex h-5 w-5 items-center justify-center rounded-full bg-indigo-100 text-[11px] text-indigo-700">3</span>
          <span>参数映射与结果回写</span>
          <FieldHelpTip content="入参映射：把表单字段或系统变量传给数据源/接口；出参回写：把接口返回 JSON 中的字段自动写回流程表单变量。" />
        </div>

        <div class="space-y-2">
          <div class="text-[12px] font-medium text-slate-600">入参映射（动作接收参数 ← 表单字段/系统变量）</div>
          <div v-for="(row, idx) in draft.paramMappings" :key="'in-' + idx" class="flex items-center gap-2">
            <el-input v-model="row.targetKey" placeholder="接口/SQL 参数名" size="small" style="width: 170px" />
            <span class="text-slate-400">←</span>
            <el-select v-model="row.sourceType" size="small" style="width: 110px" @change="row.sourceValue = ''">
              <el-option label="表单字段" value="formField" />
              <el-option label="系统变量" value="systemVar" />
              <el-option label="固定值" value="fixed" />
            </el-select>
            <FlowFieldSelect
              v-if="row.sourceType === 'formField'"
              v-model="row.sourceValue"
              :form-structure="formStructure"
              placeholder="选择表单字段或输入Key"
              size="small"
              class="flex-1"
            />
            <el-select v-else-if="row.sourceType === 'systemVar'" v-model="row.sourceValue" placeholder="选择系统变量" size="small" class="flex-1">
              <el-option label="流程实例ID (instanceId)" value="instanceId" />
              <el-option label="发起人ID (startUserId)" value="startUserId" />
              <el-option label="发起人姓名 (startUserName)" value="startUserName" />
              <el-option label="当前审批人ID (operatorId)" value="operatorId" />
              <el-option label="当前审批人姓名 (operatorName)" value="operatorName" />
              <el-option label="当前节点名称 (nodeName)" value="nodeName" />
              <el-option label="审批操作类型 (actionType)" value="actionType" />
            </el-select>
            <el-input v-else v-model="row.sourceValue" placeholder="固定值" size="small" class="flex-1" />
            <el-button link type="danger" size="small" :icon="Delete" @click="draft.paramMappings.splice(idx, 1)" />
          </div>
          <el-button link type="primary" size="small" :icon="Plus" @click="addParamMapping">添加入参映射</el-button>
        </div>

        <div class="space-y-2 border-t border-slate-200 pt-2.5">
          <div class="text-[12px] font-medium text-slate-600">出参回写（接口返回字段 → 写回表单变量）</div>
          <div v-for="(row, idx) in draft.outputMapping" :key="'out-' + idx" class="flex items-center gap-2">
            <el-input v-model="row.sourceKey" placeholder="返回 JSON 字段名（如 erpOrderNo）" size="small" style="width: 220px" />
            <span class="text-slate-400">→</span>
            <FlowFieldSelect
              v-model="row.targetField"
              :form-structure="formStructure"
              :include-system-vars="false"
              placeholder="写回的目标表单字段或自定义Key"
              size="small"
              class="flex-1"
            />
            <el-button link type="danger" size="small" :icon="Delete" @click="draft.outputMapping.splice(idx, 1)" />
          </div>
          <el-button link type="primary" size="small" :icon="Plus" @click="addOutputMapping">添加出参回写</el-button>
        </div>
      </div>

      <!-- ④ 执行策略与在线试算 -->
      <div class="rounded-lg border border-slate-200 bg-slate-50/50 p-3.5 space-y-3">
        <div class="flex items-center gap-1.5 text-[13px] font-semibold text-slate-800">
          <span class="inline-flex h-5 w-5 items-center justify-center rounded-full bg-indigo-100 text-[11px] text-indigo-700">4</span>
          <span>执行策略与在线沙箱试算</span>
        </div>

        <div class="flex flex-wrap items-center gap-4 text-[12px]">
          <div v-if="showOnAction" class="flex items-center gap-1.5">
            <span class="text-slate-600">触发操作：</span>
            <el-select v-model="draft.onAction" size="small" style="width: 120px">
              <el-option label="仅同意时" value="approve" />
              <el-option label="仅驳回时" value="reject" />
              <el-option label="全部操作" value="all" />
            </el-select>
          </div>
          <div v-if="showSyncMode" class="flex items-center gap-1.5">
            <span class="text-slate-600">事务模式：</span>
            <el-select v-model="draft.syncMode" size="small" style="width: 120px">
              <el-option label="同步事务" value="sync" />
              <el-option label="异步补偿" value="async" />
            </el-select>
          </div>
          <div v-if="showOnError" class="flex items-center gap-1.5">
            <span class="text-slate-600">异常处理：</span>
            <el-select v-model="draft.onError" size="small" style="width: 120px">
              <el-option label="失败阻断" value="block" />
              <el-option label="失败忽略" value="ignore" />
            </el-select>
          </div>
        </div>

        <!-- 沙箱试算 -->
        <div class="rounded border border-indigo-100 bg-indigo-50/40 p-2.5 space-y-2">
          <div class="flex items-center justify-between">
            <span class="text-[12px] font-medium text-indigo-900">模拟表单变量试算（验证条件命中与参数映射）</span>
            <div class="flex items-center gap-3">
              <el-checkbox v-if="needsParamMapping" v-model="realExecute" size="small">真实调用动作</el-checkbox>
              <el-button type="primary" plain size="small" :loading="testing" @click="runSandboxTest">试算验证</el-button>
            </div>
          </div>
          <el-input
            v-model="simVarsJson"
            type="textarea"
            :rows="2"
            size="small"
            placeholder='输入模拟表单 JSON，例如：{"leaveType": "年假", "days": 5}'
          />
          <div v-if="testResult" class="rounded bg-white p-2 text-[12px] border border-indigo-100 space-y-1">
            <div>
              条件评估：
              <el-tag :type="testResult.conditionMatched ? 'success' : 'info'" size="small">
                {{ testResult.conditionMatched ? '命中' : '未命中（将跳过）' }}
              </el-tag>
            </div>
            <div v-if="testResult.resolvedParams" class="text-slate-600">
              解析入参：<code>{{ JSON.stringify(testResult.resolvedParams) }}</code>
            </div>
            <div v-if="testResult.result" class="text-slate-700">
              执行结果：<code>{{ JSON.stringify(testResult.result) }}</code>
            </div>
            <div v-if="testResult.error" class="text-red-600">错误：{{ testResult.error }}</div>
            <div v-if="testResult.message && !testResult.result" class="text-slate-500">{{ testResult.message }}</div>
          </div>
        </div>
      </div>
    </div>

    <template #footer>
      <el-button @click="$emit('update:modelValue', false)">取消</el-button>
      <el-button type="primary" @click="confirmSave">确认应用</el-button>
    </template>
  </el-dialog>
</template>

<script setup lang="ts">
import { computed, reactive, ref, watch } from 'vue';
import { Delete, Plus } from '@element-plus/icons-vue';
import { ElMessage } from 'element-plus';
import { defHttp } from '@/config/axios/defHttpCompat';
import dictApi from '@/api/bpm/system/dict';
import FieldHelpTip from './FieldHelpTip.vue';
import FlowFieldSelect from './FlowFieldSelect.vue';
import WindowZoomToggle from './WindowZoomToggle.vue';

const props = defineProps<{
  modelValue: boolean;
  ruleData?: Record<string, any> | null;
  formStructure?: Record<string, any>;
  actionOptions: any[];
  dataSourceOptions: any[];
  beanOptions: any[];
  showSyncMode?: boolean;
  showOnAction?: boolean;
  showOnError?: boolean;
}>();

const emit = defineEmits(['update:modelValue', 'confirm']);

const OP_OPTIONS = [
  { label: '等于 (=)', value: 'eq' },
  { label: '不等于 (!=)', value: 'ne' },
  { label: '大于 (>)', value: 'gt' },
  { label: '大于等于 (>=)', value: 'gte' },
  { label: '小于 (<)', value: 'lt' },
  { label: '小于等于 (<=)', value: 'lte' },
  { label: '包含文本', value: 'contains' },
  { label: '属于集合 (IN)', value: 'in' },
  { label: '为空', value: 'empty' },
  { label: '不为空', value: 'not_empty' },
];

const isFullscreen = ref(false);
const condEnabled = ref(false);
const realExecute = ref(false);
const testing = ref(false);
const testResult = ref<any>(null);
const simVarsJson = ref('{}');

const draft = reactive<any>({
  order: 1,
  label: '',
  actionCode: 'set_field',
  conditionLogic: 'AND',
  conditions: [],
  fieldAssignments: [],
  validateLogic: 'AND',
  validateRules: [],
  errorMessage: '',
  dsCode: '',
  beanName: '',
  methodName: '',
  method: 'POST',
  url: '',
  syncMode: 'sync',
  onAction: 'approve',
  onError: 'block',
  paramMappings: [],
  outputMapping: [],
});

const dictOptionsCache = reactive<Record<string, Array<{ label: string; value: string }>>>({});

const ensureDictOptionsLoaded = (dictCode?: string) => {
  if (!dictCode || dictOptionsCache[dictCode]) return;
  dictOptionsCache[dictCode] = [];
  dictApi.dictListSelectOptionApi(dictCode).then((list: any[]) => {
    dictOptionsCache[dictCode] = (list || []).map((item: any) => ({
      label: String(item.title ?? item.label ?? item.content ?? item.value),
      value: String(item.content ?? item.value ?? item.title),
    }));
  }).catch(() => {});
};

const getFieldValueOptions = (fieldKey: string): Array<{ label: string; value: string }> => {
  if (!fieldKey || !props.formStructure) return [];
  const fields: any[] = props.formStructure.fields || props.formStructure.list || [];
  const field = fields.find((f: any) => f.key === fieldKey || f.id === fieldKey);
  if (!field) return [];
  if (field.type === 'selectDict' && field.options?.dictCode) {
    ensureDictOptionsLoaded(field.options.dictCode);
    return dictOptionsCache[field.options.dictCode] || [];
  }
  const dataKey = field.options?.dataKey || field.key || field.id;
  const dataNode = props.formStructure.data?.[dataKey];
  const rawList = Array.isArray(dataNode?.list)
    ? dataNode.list
    : Array.isArray(field.options?.options)
      ? field.options.options
      : [];
  return rawList
    .filter((item: any) => item && (item.value !== undefined || item.label !== undefined))
    .map((item: any) => ({
      label: String(item.label ?? item.title ?? item.value),
      value: String(item.value ?? item.content ?? item.label),
    }));
};

const onConditionFieldChange = (c: any) => {
  c.value = '';
};

const onConditionOpChange = (c: any) => {
  if (c.op === 'empty' || c.op === 'not_empty') {
    c.value = '';
    return;
  }
  if (c.op !== 'in' && c.op !== 'not_in' && typeof c.value === 'string' && c.value.includes(',')) {
    c.value = c.value.split(',')[0]?.trim() || '';
  }
};

const splitCommaValues = (val: any): string[] => {
  if (Array.isArray(val)) return val.map(String).filter(Boolean);
  if (val === undefined || val === null || val === '') return [];
  return String(val)
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
};

const joinCommaValues = (vals: any): string => {
  return Array.isArray(vals) ? vals.map((v) => String(v).trim()).filter(Boolean).join(',') : '';
};

const needsParamMapping = computed(() => !['set_field', 'validate_rule', 'system_log'].includes(draft.actionCode));

const selectedActionMeta = computed(() => (props.actionOptions || []).find((a: any) => a.actionCode === draft.actionCode) || null);

const groupedActionOptions = computed(() => {
  const list = props.actionOptions || [];
  const builtin: any[] = [];
  const backend: any[] = [];
  const integration: any[] = [];
  for (const act of list) {
    if (act.category === 'builtin' || ['set_field', 'validate_rule'].includes(act.actionCode)) {
      builtin.push(act);
    } else if (act.category === 'backend_action' || act.sourceType === '@BpmAction' || (act.inputParams && act.inputParams.length)) {
      backend.push(act);
    } else {
      integration.push(act);
    }
  }
  const groups: Array<{ label: string; options: any[] }> = [];
  if (builtin.length) groups.push({ label: '免代码内置能力（推荐，无需写代码）', options: builtin });
  if (backend.length) groups.push({ label: '后端业务动作（Java @BpmAction 注册，可一键填参）', options: backend });
  if (integration.length) groups.push({ label: '通用外部集成（数据源 / HTTP Webhook / Spring Bean）', options: integration });
  return groups;
});

const applyRecommendedInputs = (overwrite = false) => {
  const meta = selectedActionMeta.value;
  if (!meta || !Array.isArray(meta.inputParams) || !meta.inputParams.length) return;
  if (!overwrite && draft.paramMappings.length > 0) return;
  draft.paramMappings = meta.inputParams.map((p: any) => ({
    targetKey: p.key,
    sourceType: p.defaultSourceType || 'formField',
    sourceValue: p.defaultSourceValue || p.key,
  }));
  // 同步更新模拟试算变量 JSON
  try {
    const sample = JSON.parse(simVarsJson.value || '{}');
    draft.paramMappings.forEach((p: any) => {
      if (p.sourceType === 'formField' && p.sourceValue && !(p.sourceValue in sample)) {
        sample[p.sourceValue] = '';
      }
    });
    simVarsJson.value = JSON.stringify(sample, null, 2);
  } catch {
    // ignore
  }
};

const handleActionChange = () => {
  if (draft.paramMappings.length === 0) {
    applyRecommendedInputs(false);
  }
};

const normalizeOutputMapping = (raw: any) => {
  if (Array.isArray(raw)) return JSON.parse(JSON.stringify(raw));
  if (raw && typeof raw === 'object') {
    return Object.entries(raw).map(([sourceKey, targetField]) => ({ sourceKey, targetField }));
  }
  return [];
};

watch(
  () => [props.modelValue, props.ruleData],
  ([visible]) => {
    if (!visible) return;
    testResult.value = null;
    const src = props.ruleData ? JSON.parse(JSON.stringify(props.ruleData)) : {};
    draft.order = src.order ?? 1;
    draft.label = src.label || '';
    draft.actionCode = src.actionCode || 'set_field';
    draft.conditionLogic = src.conditionLogic || 'AND';
    draft.conditions = Array.isArray(src.conditions)
      ? src.conditions.map((c: any) => ({ ...c, valueType: c.valueType || 'fixed' }))
      : [];
    condEnabled.value = draft.conditions.length > 0;
    draft.fieldAssignments = Array.isArray(src.fieldAssignments) && src.fieldAssignments.length
      ? src.fieldAssignments
      : [{ targetField: '', sourceType: 'fixed', sourceValue: '' }];
    draft.validateLogic = src.validateLogic || 'AND';
    draft.validateRules = Array.isArray(src.validateRules) && src.validateRules.length
      ? src.validateRules.map((r: any) => ({ ...r, valueType: r.valueType || 'fixed' }))
      : [{ field: '', op: 'not_empty', value: '' }];
    draft.errorMessage = src.errorMessage || '';
    draft.dsCode = src.dsCode || '';
    draft.beanName = src.beanName || '';
    draft.methodName = src.methodName || '';
    draft.method = src.method || 'POST';
    draft.url = src.url || '';
    draft.syncMode = src.syncMode || 'sync';
    draft.onAction = src.onAction || 'approve';
    draft.onError = src.onError || 'block';
    draft.paramMappings = Array.isArray(src.paramMappings) ? src.paramMappings : [];
    draft.outputMapping = normalizeOutputMapping(src.outputMapping);

    // 自动预填充模拟 JSON 的字段名，方便运维直接填值试算
    const sample: Record<string, any> = {};
    draft.conditions.forEach((c: any) => {
      if (c.field) sample[c.field] = c.valueType === 'field' ? '' : (c.value || '');
      if (c.valueType === 'field' && c.value && !(c.value in sample)) sample[c.value] = '';
    });
    draft.validateRules.forEach((r: any) => {
      if (r.field && !(r.field in sample)) sample[r.field] = '';
      if (r.valueType === 'field' && r.value && !(r.value in sample)) sample[r.value] = '';
    });
    draft.paramMappings.forEach((p: any) => {
      if (p.sourceType === 'formField' && p.sourceValue && !(p.sourceValue in sample)) {
        sample[p.sourceValue] = '';
      }
    });
    simVarsJson.value = JSON.stringify(sample, null, 2);
  },
  { immediate: true }
);

const addCondition = () => draft.conditions.push({ field: '', op: 'eq', valueType: 'fixed', value: '' });
const addFieldAssignment = () => draft.fieldAssignments.push({ targetField: '', sourceType: 'fixed', sourceValue: '' });
const addValidateRule = () => draft.validateRules.push({ field: '', op: 'not_empty', valueType: 'fixed', value: '' });
const addParamMapping = () => draft.paramMappings.push({ targetKey: '', sourceType: 'formField', sourceValue: '' });
const addOutputMapping = () => draft.outputMapping.push({ sourceKey: '', targetField: '' });

const buildPayload = () => {
  const payload: Record<string, any> = {
    order: draft.order,
    label: draft.label,
    actionCode: draft.actionCode,
    conditionLogic: draft.conditionLogic,
    conditions: condEnabled.value ? draft.conditions.filter((c: any) => c.field) : [],
    syncMode: draft.syncMode,
    onAction: draft.onAction,
    onError: draft.onError,
  };
  if (draft.actionCode === 'set_field') {
    payload.fieldAssignments = draft.fieldAssignments.filter((r: any) => r.targetField);
  } else if (draft.actionCode === 'validate_rule') {
    payload.validateLogic = draft.validateLogic;
    payload.validateRules = draft.validateRules.filter((r: any) => r.field);
    payload.errorMessage = draft.errorMessage;
  } else {
    payload.dsCode = draft.dsCode;
    payload.beanName = draft.beanName;
    payload.methodName = draft.methodName;
    payload.method = draft.method;
    payload.url = draft.url;
    payload.paramMappings = draft.paramMappings.filter((p: any) => p.targetKey);
    payload.outputMapping = draft.outputMapping.filter((o: any) => o.sourceKey && o.targetField);
  }
  return payload;
};

const runSandboxTest = async () => {
  let vars = {};
  try {
    vars = simVarsJson.value.trim() ? JSON.parse(simVarsJson.value) : {};
  } catch {
    ElMessage.warning('模拟表单 JSON 格式有误，请检查');
    return;
  }
  testing.value = true;
  try {
    testResult.value = await defHttp.post({
      url: '/bpm/trigger/test-hook',
      data: {
        hookConfig: buildPayload(),
        variables: vars,
        realExecute: realExecute.value,
      },
    });
  } finally {
    testing.value = false;
  }
};

const confirmSave = () => {
  if (draft.actionCode === 'validate_rule' && !draft.errorMessage) {
    ElMessage.warning('请填写规则校验不通过时的拦截提示语');
    return;
  }
  if (draft.actionCode === 'datasource' && !draft.dsCode) {
    ElMessage.warning('请选择动态数据源');
    return;
  }
  emit('confirm', buildPayload());
  emit('update:modelValue', false);
};
</script>
