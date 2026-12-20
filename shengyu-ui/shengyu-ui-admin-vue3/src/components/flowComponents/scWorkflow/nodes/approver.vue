<!--审批节点-->
<template>
  <div class="node-wrap">
    <div class="node-wrap-box" :class="[disabled ? 'node-wrap-box--disabled' : '', `node-wrap-box--${nodeConfig.local_status}`]">
      <div class="title" style="background: var(--el-color-warning)">
        <el-icon class="icon"><user-filled /></el-icon>
        <span v-show="!isEditTitle" class="title_label" @click="editTitle('box_nodeTitle')"
          >{{ nodeConfig.nodeName }}<el-icon v-if="!disabled" class="edit-icon"><edit /></el-icon
        ></span>
        <el-input
          v-show="isEditTitle"
          ref="box_nodeTitle"
          v-model="nodeConfig.nodeName"
          clearable
          size="small"
          @blur="saveTitle"
          @keyup.enter="saveTitle"
        />
        <el-icon v-if="!disabled" class="close" @click.stop="delNode()"><close /></el-icon>
      </div>
      <div class="content" @click="show">
        <span v-if="toText(nodeConfig)">{{ toText(nodeConfig) }}</span>
        <span v-else class="placeholder">请选择</span>
      </div>
    </div>
    <add-node v-model="nodeConfig.childNode" :disabled="disabled"/>
    <el-drawer v-model="drawer" title="审批人设置" destroy-on-close append-to-body :size="isFullscreen ? '100%' : 760" class="aDrawer">
      <template #header>
        <div class="node-wrap-drawer__title flex items-center">
          <label v-show="!isEditTitle" @click="editTitle('nodeTitle')"
            >{{ form.nodeName }}<el-icon class="node-wrap-drawer__title-edit"><edit /></el-icon
          ></label>
          <el-input
            v-show="isEditTitle"
            ref="nodeTitle"
            v-model="form.nodeName"
            clearable
            class="w-40"
            @blur="saveNodeTitle"
            @keyup.enter="saveNodeTitle"
          />
          <div class="ml-auto">
            <WindowZoomToggle v-model="isFullscreen" />
          </div>
        </div>
      </template>
      <el-container>
        <el-main>
          <!-- 人工审批 -->
          <div>
            <div class="self-radio-group">
              <el-radio-group v-model="radio1">
                <el-radio-button v-for="v of approveType_1_options" :key="v.value" :label="v.value">{{ v.label }}</el-radio-button>
                <el-radio-button label="4">
                  前后置处理器{{ handlerTotalCount > 0 ? ` (${handlerTotalCount})` : '' }}
                </el-radio-button>
              </el-radio-group>
            </div>
            <!-- 设置审批人 -->
            <el-form v-show="radio1 === '1'" label-position="top" class="aForm">
              <el-form-item label="">
                <div class="item-wrap approver" style="width: 100%">
                  <div class="approver-list">
                    <div class="approver-wrapper">
                      <div class="header">
                        <span>审批人员类型</span>
                      </div>
                      <div class="main-content">
                        <el-radio-group :model-value="form.setType" class="main-content-radio" @change="setTypeChange">
                          <el-radio v-for="v of setTypeOptions" :key="v.value" :label="v.value">{{ v.label }}</el-radio>
                        </el-radio-group>
                      </div>
                    </div>
                  </div>
                </div>
              </el-form-item>

              <el-form-item v-if="form.setType === 1" label="选择成员">
                <el-button type="primary" icon="plus" round @click="selectHandle(1, form.nodeAssigneeList)">选择人员</el-button>
                <div class="tags-list">
                  <el-tag v-for="(user, index) in form.nodeAssigneeList" :key="user.id" closable @close="delUser(index)">{{ user.name }}</el-tag>
                </div>
              </el-form-item>

              <!-- <el-form-item v-if="form.setType === 2" label="指定主管">
                <div>发起人的第 <el-input-number v-model="form.examineLevel" :min="1" :max="20" /> 级主管</div>
              </el-form-item> -->

              <el-form-item v-if="form.setType === 3" label="选择角色">
                <el-button type="primary" icon="plus" round @click="selectHandle(3, form.nodeAssigneeList)">选择角色</el-button>
                <el-radio-group v-model="form.groupStrategy" style="margin-left: 15px">
                  <el-radio :label="0">认领审批</el-radio>
                  <el-radio :label="1">全部人员参与审批</el-radio>
                </el-radio-group>
                <div class="tags-list">
                  <el-tag v-for="(role, index) in form.nodeAssigneeList" :key="role.id" type="info" closable @close="delRole(index)">{{ role.name }}</el-tag>
                </div>
              </el-form-item>

              <el-form-item v-if="form.setType === 7" label="选择部门">
                <el-select
                  :model-value="(form.nodeAssigneeList || []).map((item) => String(item.id))"
                  multiple
                  filterable
                  clearable
                  collapse-tags
                  collapse-tags-tooltip
                  placeholder="请选择部门（可多选）"
                  style="width: 100%"
                  @change="onDeptChange"
                >
                  <el-option v-for="dept in deptOptions" :key="dept.id" :label="dept.name" :value="String(dept.id)" />
                </el-select>
                <el-radio-group v-model="form.groupStrategy" style="margin: 8px 0 0 0">
                  <el-radio :label="0">认领审批</el-radio>
                  <el-radio :label="1">全部人员参与审批</el-radio>
                </el-radio-group>
              </el-form-item>

              <template v-if="form.setType === 4">
                <el-form-item label="发起人自选">
                  <el-radio-group :model-value="form.selectMode" @change="selectModeChange">
                    <el-radio v-for="v of selectModeOptions" :key="v.value" :label="v.value">{{ v.label }}</el-radio>
                  </el-radio-group>
                </el-form-item>
                
                <el-form-item v-if="[1, 2].includes(form.selectMode)" label="候选人">
                  <el-button type="primary" icon="plus" round @click="selectHandle_nodeCandidate(form.nodeCandidate)">选择人员</el-button>
                  <div class="tags-list">
                    <el-tag v-for="(user, index) in form.nodeCandidate?.assignees" :key="user.id" closable @close="delAssigneeItem(index)">{{
                      user.name
                    }}</el-tag>
                  </div>
                </el-form-item>
                <el-form-item v-else label="候选角色">
                  <el-button type="primary" icon="plus" round @click="selectHandle_nodeCandidate(form.nodeCandidate)">选择角色</el-button>
                  <div class="tags-list">
                    <el-tag v-for="(role, index) in form.nodeCandidate?.assignees" :key="role.id" type="info" closable @close="delAssigneeItem(index)">{{
                      role.name
                    }}</el-tag>
                  </div>
                </el-form-item>
              </template>
              <el-form-item v-if="form.setType === 9" label="审批矩阵">
                <MatrixConfigPanel
                  v-model="form.extendConfig.matrixConfig"
                  :form-fields="mainFormFields"
                />
              </el-form-item>

              <el-form-item v-if="form.setType === 10" label="选择表单人员字段">
                <el-select
                  v-model="formFieldKeys"
                  multiple
                  filterable
                  clearable
                  placeholder="选择表单中的「人员选择」字段"
                  style="width: 100%"
                >
                  <el-option v-for="f in userSelectFields" :key="f.key" :label="f.label" :value="f.key">
                    <div class="flex items-center justify-between gap-3">
                      <span class="truncate">{{ f.label }}</span>
                      <span class="shrink-0 text-xs text-slate-400">{{ f.key }}</span>
                    </div>
                  </el-option>
                </el-select>
                <div v-if="!userSelectFields.length" class="text-xs leading-5 text-amber-500">
                  当前表单中暂无人员选择字段，请先在表单设计器里添加「人员选择」控件
                </div>
                <div class="text-xs leading-5 text-slate-400">
                  运行时按表单里实际选择的人员派发待办；多个字段取并集。发起时该字段必填才可靠。
                </div>
              </el-form-item>

              <el-form-item label="">
                <el-checkbox v-model="form.allowInitiatorSelectedPass" label="允许无人员时自动通过"/>
              </el-form-item>

              <el-form-item v-if="form.setType === 6 || form.setType === 2" label="连续主管审批终点">
                <el-radio-group v-model="form.directorMode">
                  <el-radio v-for="v of directorModeOptions" :key="v.value" :label="v.value">{{ v.label }}</el-radio>
                </el-radio-group>
                <div v-if="form.directorMode === 1" style="margin-top: 4px">
                  直到发起人的第 <el-input-number v-model="form.examineLevel" :min="1" :max="20" /> 级主管
                </div>
              </el-form-item>
              <el-divider/>
              <el-form-item label="">
                <el-checkbox v-model="form.termAuto" label="超时自动审批"/>

                <el-checkbox v-model="form.remind" label="审批提醒"/>

                <el-checkbox v-model="form.allowSameApprovalNotAutomaticallySkip" label="相同审批人节点不允许自动跳过"/>
              </el-form-item>
              <template v-if="form.termAuto">
                <div class="term-auto">
                  <div>
                    <el-form-item label="审批期限（为 0 则不生效）">
                      <el-input-number :disabled="form.allowWorkMode" v-model.number="form.term" :min="0" clearable :precision="0" /> 小时
                    </el-form-item>
                    <el-form-item label="审批期限超时后执行">
                      <el-radio-group v-model="form.termMode">
                        <el-radio :label="0">自动通过</el-radio>
                        <el-radio :label="1">自动拒绝</el-radio>
                        <el-radio :label="2">升级上级主管</el-radio>
                        <el-radio :label="3">自动转办</el-radio>
                      </el-radio-group>
                      <div class="text-xs text-slate-400 mt-1 leading-5">
                        {{ termModeTip }}
                      </div>
                    </el-form-item>
                    <el-form-item v-if="form.termMode === 3" label="兜底处理人（无有效代理配置时转交给该人员）">
                      <el-select
                        v-model="form.extendConfig.timeoutFallbackUserId"
                        filterable
                        clearable
                        placeholder="请选择兜底处理人"
                        style="width: 100%"
                      >
                        <el-option
                          v-for="u in fallbackUserOptions"
                          :key="u.id"
                          :label="u.nickname"
                          :value="String(u.id)"
                        />
                      </el-select>
                    </el-form-item>
                  </div>
                  <div class="allow-work-mode">
                    <el-checkbox v-model="form.allowWorkMode" @change="onChangeCheckbox" label="开启工作日验证"/>
                    <template v-if="form.allowWorkMode">
                      <div><el-input-number v-model.number="form.workDay" :min="0" clearable :precision="0" /> 工作日</div>
                      <div>
                        <el-time-picker 
                          arrow-control 
                          format="HH:mm" 
                          value-format="HH:mm" 
                          :picker-options="{selectableRange: '00:00:00 - 23:59:59'}" 
                          v-model="form.workTime"
                        />
                        <span>时分</span>
                      </div>
                    </template>
                  </div>
                </div>
              </template>
              <el-divider/>
              <el-form-item label="多人审批时审批方式">
                <el-radio-group v-model="form.examineMode">
                  <el-radio v-for="v of examineModeOptions" :key="v.value" style="width: 100%" :label="v.value">{{ v.label }}</el-radio>
                </el-radio-group>
              </el-form-item>
              <template v-if="form.examineMode === 4">
                <el-alert
                  type="info"
                  :closable="false"
                  show-icon
                  class="mb-3"
                  title="票签规则：为每位审批人设置投票权重（合计 100%），累计同意权重达到「通过权重阈值」即审批通过，否则继续等待其他审批人投票。"
                />
                <el-form-item label="通过权重阈值">
                  <div class="flex items-center gap-2">
                    <el-input-number v-model="form.passWeight" :min="1" :max="100" :step="5" controls-position="right" style="width: 140px" />
                    <span>%</span>
                    <span class="text-xs text-slate-400">累计同意权重 ≥ 阈值即通过（默认 50%）</span>
                  </div>
                </el-form-item>
                <el-form-item v-if="[1, 3, 7].includes(form.setType)" label="审批人投票权重">
                  <div class="w-full">
                    <div class="flex items-center justify-between mb-1">
                      <span class="text-xs" :class="totalWeight === 100 ? 'text-slate-500' : 'text-red-500'">
                        权重合计：{{ totalWeight }}%（需等于 100%）
                      </span>
                      <el-button link type="primary" size="small" :disabled="!form.nodeAssigneeList || !form.nodeAssigneeList.length" @click="evenlyAssignWeight">平均分配</el-button>
                    </div>
                    <div v-for="(item, idx) in form.nodeAssigneeList || []" :key="item.id || idx" class="flex items-center gap-2 mb-1">
                      <span class="flex-1 truncate">{{ item.name || '-' }}</span>
                      <el-input-number v-model="item.weight" :min="1" :max="100" size="small" controls-position="right" style="width: 110px" />
                      <span>%</span>
                    </div>
                    <div v-if="!form.nodeAssigneeList || !form.nodeAssigneeList.length" class="text-xs text-slate-400">请先选择审批人后再分配权重</div>
                  </div>
                </el-form-item>
                <el-alert
                  v-else
                  type="warning"
                  :closable="false"
                  show-icon
                  class="mb-3"
                  title="当前审批人类型不支持按成员分配权重，票签无法生效；请改用「指定成员 / 角色 / 部门」审批人类型，或选择其他审批方式。"
                />
              </template>
              <el-divider/>
              <el-form-item label="审批人与提交人为同一人时">
                <el-radio-group v-model="form.approveSelf" class="flex flex-wrap gap-y-2">
                  <el-radio v-for="v of approveSelfOptions" :key="v.value" style="width: auto; margin-right: 24px" :label="v.value">{{ v.label }}</el-radio>
                </el-radio-group>
              </el-form-item>
            </el-form>

            <!-- 表单设置 -->
            <div v-show="radio1 === '2'">
              <el-form label-position="top" class="aForm">
                <el-form-item>
                  <template #label>
                    <span>添加子表单</span>
                    <FieldHelpTip content="审批人办理当前节点时，除主表单外额外填写的补充表单。支持多挂载（最多 3 个）：每张子表单数据域相互隔离、分区渲染，回写目标变量不允许冲突，避免多表单互相覆盖导致审批混乱。" />
                  </template>
                  <div class="flex flex-wrap items-center gap-2">
                    <el-button type="primary" icon="plus" round @click="selectHandle(5, form.actionUrl)">选择子表单</el-button>
                    <span class="text-xs text-slate-400">（最多 3 个，各自独立配置必填/回写/字段权限）</span>
                    <div class="tags-list inline">
                      <el-tag v-for="(user, index) in form.actionUrl" :key="user.id" closable @close="delFormTemplate(index)">{{ user.name }}</el-tag>
                    </div>
                    <div v-if="form.actionUrl && form.actionUrl.length" class="tags-list inline">
                      <el-link :underline="false" @click.stop="showFormEv">
                        表单预览<el-icon class="el-icon--right"><View /></el-icon>
                      </el-link>
                    </div>
                  </div>
                </el-form-item>
                <el-form-item v-if="subFormList.length">
                  <template #label>
                    <span>子表单配置（每张子表单独立数据域，互不合并）</span>
                    <FieldHelpTip content="每张子表单可独立设置：同意时必填、字段回写主流程变量（目标变量不可重复）、字段级权限（只读/编辑/隐藏/必填）。审批页按卡片分区渲染。" />
                  </template>
                  <div class="w-full space-y-3">
                    <el-collapse v-model="activeSubFormPanels">
                      <el-collapse-item v-for="(sf, sfIdx) in subFormList" :key="sf.id" :name="sf.id">
                        <template #title>
                          <div class="flex items-center gap-2 pr-2">
                            <el-tag size="small" type="info">补充表单 {{ sfIdx + 1 }}</el-tag>
                            <span class="font-medium text-slate-700">{{ sf.name }}</span>
                            <el-tag v-if="sf.requiredOnAgree" size="small" type="danger">同意必填</el-tag>
                            <el-tag size="small">{{ (sf.writeBackMappings || []).length }} 条回写</el-tag>
                          </div>
                        </template>
                        <div class="space-y-3 pt-1">
                          <div>
                            <div class="mb-1 text-xs font-semibold text-slate-600">必填策略</div>
                            <el-checkbox v-model="sf.requiredOnAgree">同意时必填（未填写将阻止提交，后端强制校验）</el-checkbox>
                          </div>
                          <div>
                            <div class="mb-1 text-xs font-semibold text-slate-600">字段回写至主流程变量</div>
                            <div class="space-y-2">
                              <div v-for="(wb, wIdx) in sf.writeBackMappings" :key="wIdx" class="flex items-center gap-2">
                                <FlowFieldSelect
                                  v-model="wb.subFieldKey"
                                  :form-structure="sf.structure"
                                  :include-system-vars="false"
                                  placeholder="选择子表单字段或输入 Key"
                                  class="flex-1"
                                />
                                <span class="text-xs text-gray-400 shrink-0">→</span>
                                <FlowFieldSelect
                                  v-model="wb.targetVarKey"
                                  :form-structure="parentFormStructure"
                                  placeholder="选择主流程变量或自定义输入"
                                  class="flex-1"
                                />
                                <el-button link type="danger" icon="Delete" @click="sf.writeBackMappings.splice(wIdx, 1)" />
                              </div>
                              <el-button link type="primary" icon="Plus" @click="sf.writeBackMappings.push({ subFieldKey: '', targetVarKey: '' })">添加回写规则</el-button>
                              <div v-if="writeBackConflictOf(sf)" class="text-xs text-red-500">
                                回写目标变量「{{ writeBackConflictOf(sf) }}」与其他子表单冲突，保存时将被拒绝
                              </div>
                            </div>
                          </div>
                          <div>
                            <div class="mb-1 text-xs font-semibold text-slate-600">字段级权限</div>
                            <el-table :data="sf.fieldPermissions" size="small" style="width: 100%" border max-height="220">
                              <el-table-column property="label" label="表单字段" align="center" min-width="120" />
                              <el-table-column align="center" width="200">
                                <template #header>操作权限</template>
                                <template #default="scope">
                                  <el-radio-group v-model="scope.row.opera" size="small">
                                    <el-radio label="0">只读</el-radio>
                                    <el-radio label="1">编辑</el-radio>
                                    <el-radio label="2">隐藏</el-radio>
                                  </el-radio-group>
                                </template>
                              </el-table-column>
                              <el-table-column align="center" width="70">
                                <template #header>必填</template>
                                <template #default="scope">
                                  <el-checkbox v-model="scope.row.required" :disabled="scope.row.opera !== '1'" />
                                </template>
                              </el-table-column>
                            </el-table>
                          </div>
                        </div>
                      </el-collapse-item>
                    </el-collapse>
                  </div>
                </el-form-item>
                <el-form-item label="表单权限">
                  <el-table ref="multipleTableRef" :data="form.extendConfig.formConfig" style="width: 100%" border>
                    <el-table-column property="label" label="表单字段" align="center" />
                    <el-table-column align="center">
                      <template #header>操作权限</template>
                      <template #default="scope">
                        <el-radio-group v-model="scope.row.opera">
                          <el-radio label="0" size="small">只读</el-radio>
                          <el-radio label="1" size="small">编辑</el-radio>
                          <el-radio label="2" size="small">隐藏</el-radio>
                        </el-radio-group>
                      </template>
                    </el-table-column>
                    <el-table-column align="center" width="86">
                      <template #header>
                        <span class="inline-flex items-center gap-1">
                          <span>必填</span>
                          <el-tooltip content="仅「编辑」权限下生效：审批人在本节点提交时该字段必须填写" placement="top">
                            <el-icon><QuestionFilled /></el-icon>
                          </el-tooltip>
                        </span>
                      </template>
                      <template #default="scope">
                        <el-checkbox v-model="scope.row.required" :disabled="scope.row.opera !== '1'" />
                      </template>
                    </el-table-column>
                  </el-table>
                </el-form-item>
              </el-form>
            </div>

            <!-- 操作权限 -->
            <el-form v-show="radio1 === '3'" label-position="top" class="aForm">
              <el-form-item label="" style="margin-bottom: 28px">
                <div style="display: flex; flex-direction: column">
                  <el-checkbox v-model="form.allowTransfer" label="允许转交" />
                  <el-checkbox v-model="form.allowAppendNode" label="允许加签/减签" />
                  <el-checkbox v-model="form.allowRollback" label="允许回退" />
                  <el-checkbox v-model="form.allowCc" label="允许抄送" />
                  <el-checkbox v-model="form.allowCirculate" label="允许传阅" />
                  <el-checkbox v-model="form.allowRejection" label="允许驳回" />
                  <el-checkbox v-model="form.allowRefuse" label="允许拒绝" />
                </div>
              </el-form-item>

              <el-form-item label="驳回策略" style="margin-bottom: 28px">
                <el-radio-group v-model="form.rejectStrategy">
                  <el-radio v-for="v of rejectStrategy_options" :key="v.value" :label="v.value">{{ v.label }}</el-radio>
                </el-radio-group>
              </el-form-item>

              <el-form-item label="驳回重新审批策略" style="margin-bottom: 28px">
                <el-radio-group v-model="form.rejectStart">
                  <el-radio v-for="v of rejectStart_options" :key="v.value" :label="v.value">{{ v.label }}</el-radio>
                </el-radio-group>
              </el-form-item>

              <el-form-item label="AI 自动预审（callAi）">
                <FieldHelpTip content="开启后节点待办创建时自动调用大模型预审：置信度达标时按 AI 建议自动通过/拒绝，置信度不足或建议复核时转人工（AI 意见写入流程变量供详情页展示，不阻断人工链路）。模型接入在「系统管理 - AI 模型配置」维护。" />
                <div class="w-full space-y-2">
                  <el-checkbox v-model="aiReview.enabled">启用 AI 自动预审</el-checkbox>
                  <template v-if="aiReview.enabled">
                    <div class="flex items-center gap-2">
                      <span class="w-28 text-xs text-slate-500">置信度阈值</span>
                      <el-input-number v-model="aiReview.confidenceThreshold" :min="0" :max="1" :step="0.05" size="small" />
                      <span class="text-xs text-slate-400">低于该值转人工复核</span>
                    </div>
                    <div class="flex items-center gap-2">
                      <span class="w-28 text-xs text-slate-500">低置信度策略</span>
                      <el-select v-model="aiReview.fallbackStrategy" size="small" style="width: 200px">
                        <el-option value="MANUAL" label="转人工审批（推荐）" />
                        <el-option value="DEFAULT_PASS" label="默认自动通过" />
                        <el-option value="DEFAULT_REJECT" label="默认自动拒绝" />
                      </el-select>
                    </div>
                    <div>
                      <div class="mb-1 text-xs text-slate-500">补充提示词（可选，支持引用流程变量）</div>
                      <el-input v-model="aiReview.promptTemplate" type="textarea" :rows="2" placeholder="例如：重点核对金额与预算科目是否匹配" />
                    </div>
                  </template>
                </div>
              </el-form-item>

              <el-form-item label="提示: ">
                <div><el-text type="primary">*</el-text>&nbsp;若审批人设置为连续多级上级、连续多级部门负责人时，允许的加签 / 减签不能生效。</div>
                <div><el-text type="primary">*</el-text>&nbsp;若多人审批方式为依次审批时，允许的加签 / 减签不能生效。</div>
              </el-form-item>
            </el-form>

            <!-- 前后置处理器 -->
            <div v-show="radio1 === '4'" class="space-y-5 px-1">
              <NodeHandlersPanel
                v-model="form.extendConfig.preHandlers"
                :form-structure="mainFormStructure"
                description="前置处理器（Pre-Handlers）：节点待办激活时自动执行（支持多情况条件分流、字段赋值与前置校验）"
              />
              <NodeHandlersPanel
                v-model="form.extendConfig.postHandlers"
                :form-structure="mainFormStructure"
                description="后置处理器（Post-Handlers）：审批提交（同意/驳回）后执行，同步事务模式失败将回滚当前审批"
                :show-sync-mode="true"
                :show-on-action="true"
              />
            </div>
          </div>
        </el-main>
        <el-footer>
          <el-button type="primary" @click="save">保存</el-button>
          <el-button @click="drawer = false">取消</el-button>
        </el-footer>
      </el-container>
    </el-drawer>

    <!-- 预览子表单 -->
    <form-detail v-if="visibleFormDetail" ref="formDetail" v-model="visibleFormDetail" :template-id="templateId"/>
  </div>
</template>

<script>
  import { confirmDeleteNode } from '../utils/confirm.js';
  import FormDetail from './formDetail.vue';
  import addNode from './addNode.vue';
  import FlowFieldSelect from '../components/FlowFieldSelect.vue';
  import FieldHelpTip from '../components/FieldHelpTip.vue';
  import WindowZoomToggle from '../components/WindowZoomToggle.vue';
  import NodeHandlersPanel from '../components/NodeHandlersPanel.vue';
  import formTemplateApi from '@/api/bpm/formtemplate';
  // import { Plus } from '@element-plus/icons-vue'
  import { mapState } from 'pinia'; //引入映射函数
  import {
    approveTypeOptions,
    approveType_1_options,
    rejectStrategy_options,
    rejectStart_options,
    setTypeOptions,
    selectModeOptions,
    selectModeOptions_config,
    approveSelfOptions,
    directorModeOptions,
    examineModeOptions,
    setTypeOptions_config,
  } from './config';
  import { ElMessage } from 'element-plus';
  import MatrixConfigPanel from '../components/MatrixConfigPanel.vue';
  import { extractFlatFormFields, extractUserSelectFields } from '../utils/formFields.js';
  import { getSimpleUserList } from '@/api/system/user';
  import { getSimpleDeptList } from '@/api/system/dept';
  import { patchExtendConfig, generateNodeKey } from '../utils/extendConfig.js';

  export default {
    components: {
      addNode,
      FormDetail,
      FlowFieldSelect,
      FieldHelpTip,
      WindowZoomToggle,
      NodeHandlersPanel,
      MatrixConfigPanel,
    },
    inject: ['select', 'getProcessForm', 'getBusinessForm'],
    props: {
      modelValue: { type: Object, default: () => {} },
      disabled: {
        type: Boolean,
        default: false,
      },
    },
    data() {
      return {
        nodeConfig: {},
        drawer: false,
        isEditTitle: false,
        form: {},
        radio1: '1',
        approveTypeOptions,
        approveType_1_options,
        setTypeOptions,
        selectModeOptions,
        examineModeOptions,
        directorModeOptions,
        approveSelfOptions,
        visibleFormDetail: false,
        templateId: '',
        subFormList: [],
        activeSubFormPanels: [],
        isInitializing: false,
        aiReview: {
          enabled: false,
          confidenceThreshold: 0.8,
          fallbackStrategy: 'MANUAL',
          promptTemplate: '',
        },
        parentFormStructure: {},
        subFormStructure: {},
        isFullscreen: false,
        rejectStrategy_options,
        rejectStart_options,
        fallbackUserOptions: [],
        deptOptions: [],
      };
    },
    computed: {
      mainFormStructure() {
        const pf = this.getProcessForm ? this.getProcessForm() : null;
        return pf?.formStructure || {};
      },
      mainFormFields() {
        const pf = this.getProcessForm ? this.getProcessForm() : null;
        return extractFlatFormFields(pf?.formStructure, false) || [];
      },
      // 主表单中可作审批人的人员选择字段
      userSelectFields() {
        const pf = this.getProcessForm();
        return extractUserSelectFields(pf?.formStructure) || [];
      },
      // 表单人员字段：nodeAssigneeList 存 {id: 字段Key, name: 字段名}
      formFieldKeys: {
        get() {
          return (this.form.nodeAssigneeList || []).map((item) => item.id).filter(Boolean);
        },
        set(keys) {
          const labelMap = {};
          this.userSelectFields.forEach((f) => (labelMap[f.key] = f.label));
          this.form.nodeAssigneeList = (keys || []).map((key) => ({ id: key, name: labelMap[key] || key }));
        },
      },
      handlerTotalCount() {
        const pre = this.form?.extendConfig?.preHandlers?.length || 0;
        const post = this.form?.extendConfig?.postHandlers?.length || 0;
        return pre + post;
      },
      totalWeight() {
        const list = this.form?.nodeAssigneeList;
        if (!Array.isArray(list)) return 0;
        return list.reduce((sum, item) => sum + (Number(item?.weight) || 0), 0);
      },
      termModeTip() {
        switch (this.form.termMode) {
          case 0:
            return '超过审批期限后系统自动通过该节点。';
          case 1:
            return '超过审批期限后系统自动拒绝并结束流程。';
          case 2:
            return '超过审批期限后升级为该处理人的上级主管（最多向上回溯两级部门负责人）。';
          case 3:
            return '超过审批期限后优先按其个人代理配置转交；无有效代理时转交给下方兜底处理人。';
          default:
            return '';
        }
      },
    },
    watch: {
      modelValue() {
        this.nodeConfig = this.modelValue;
      },
      'form.examineMode'(val) {
        if (val === 4) {
          if (this.form.passWeight === undefined || this.form.passWeight === null) {
            this.form.passWeight = 50;
          }
          this.ensureVoteWeights();
        }
      },
      'form.nodeAssigneeList'() {
        if (this.form?.examineMode === 4) {
          this.ensureVoteWeights();
        }
      },
      'form.actionUrl': {
        deep: true,
        handler(val) {
          if (this.isInitializing) return;
          if (!Array.isArray(val)) {
            this.subFormList = [];
            return;
          }
          if (val.length > 3) {
            val.splice(3);
            ElMessage.info('每个审批节点最多挂载 3 个附加子表单，已保留前 3 个');
          }
          // 同步 subFormList：保留已有配置，新增的补默认项
          const next = val.map((item) => {
            const exist = this.subFormList.find((sf) => String(sf.id) === String(item.id));
            return exist || this.buildDefaultSubForm(item);
          });
          this.subFormList = next;
          // 为新增项加载表单结构（用于回写字段选择与字段级权限）
          next.forEach((sf) => {
            if (!sf.structure) {
              this.loadSubFormStructure(sf.id);
            }
          });
        },
      },
    },
    mounted() {
      this.nodeConfig = this.modelValue;
    },
    methods: {
      onChangeCheckbox(event) {
        if(!event) {
          this.form.workDay = 1
          this.form.workTime = '23:59'
        } else {
          this.form.workTime = '23:59'
        }
      },

      show() {
        if (this.disabled) return;
        this.isInitializing = true;
        this.form = JSON.parse(JSON.stringify(this.nodeConfig));
        const { formStructure } = this.getProcessForm();
        const { formId, formName } = this.getBusinessForm();

        const formConfig = this.form.extendConfig?.formConfig || [];
        this.parentFormStructure = formStructure || {};

        // 先根据 extendConfig.subFormConfigs（兼容旧字符串 actionUrl）重构 actionUrl 数组，再初始化子表单配置
        const savedMulti = this.form.extendConfig?.subFormConfigs;
        const rawActionUrl = this.form?.actionUrl;
        if (Array.isArray(savedMulti) && savedMulti.length) {
          this.form.actionUrl = savedMulti.map((c) => ({
            id: c.templateId,
            name: c.templateName,
          }));
        } else if (typeof rawActionUrl === 'string' && rawActionUrl.length) {
          const colonIdx = rawActionUrl.indexOf(':');
          if (colonIdx !== -1) {
            this.form.actionUrl = [{ id: rawActionUrl.slice(0, colonIdx), name: rawActionUrl.slice(colonIdx + 1) }];
          } else {
            this.form.actionUrl = [{ id: rawActionUrl, name: rawActionUrl }];
          }
        } else if (Array.isArray(rawActionUrl)) {
          this.form.actionUrl = rawActionUrl;
        } else {
          this.form.actionUrl = [];
        }

        // 初始化子表单列表：优先多挂载 subFormConfigs，兼容旧单挂载 subFormConfig
        this.initSubFormList();
        // 初始化 AI 自动预审配置（callAi + extendConfig.aiConfig）
        const savedAi = this.form.extendConfig?.aiConfig || {};
        this.aiReview = {
          enabled: Boolean(this.form.callAi),
          agentId: savedAi.agentId || this.form.callAi || 'default',
          confidenceThreshold: savedAi.confidenceThreshold ?? 0.8,
          fallbackStrategy: savedAi.fallbackStrategy || 'MANUAL',
          promptTemplate: savedAi.promptTemplate || '',
        };

        const operateTable = [];
        (formStructure?.fields || []).forEach((item) => {
          const matched = formConfig.find((i) => i.id === item.id);
          operateTable.push({ label: item.label, id: item.id, opera: matched ? matched.opera : '1', required: matched ? Boolean(matched.required) : false });
          if (item.type === 'subform' && Array.isArray(item.list?.[0])) {
            item.list[0].forEach((block) => {
              const cols = Array.isArray(block?.columns) ? block.columns : [block];
              cols.forEach((colField) => {
                if (colField?.id) {
                  const colMatched = formConfig.find((i) => i.id === colField.id);
                  operateTable.push({
                    label: `${item.label} / ${colField.label || colField.key}`,
                    id: colField.id,
                    opera: colMatched ? colMatched.opera : '1',
                    required: colMatched ? Boolean(colMatched.required) : false,
                  });
                }
              });
            });
          }
        });
        let nextFormConfig = operateTable;

        // 自定义表单新增控制节点是否可编辑参数
        if (formId) {
          const matched = formConfig.find((item) => String(item.id) === String(formId));
          nextFormConfig = [
            {
              label: formName,
              id: formId,
              opera: matched ? matched.opera : '1',
              required: matched ? Boolean(matched.required) : false,
            },
          ];
        }
        // 只增量更新 formConfig，保留 extendConfig 上的其它键（triggerConfig / preHandlers / postHandlers / matrixConfig 等）
        patchExtendConfig(this.form, { formConfig: nextFormConfig });

        // 根据 setType 给 nodeAssigneeList nodeCandidate做初始化
        const setType = this.form.setType;
        if ([1, 3, 7, 10].includes(setType)) {
          if (!this.form.nodeAssigneeList) this.form.nodeAssigneeList = [];
        } else if (setType === 4) {
          if (!Array.isArray(this.form.nodeCandidate?.assignees)) this.selectModeChange(this.form.selectMode);
        }
        // 票签：补齐默认通过阈值与成员权重
        if (this.form.examineMode === 4) {
          if (this.form.passWeight === undefined || this.form.passWeight === null) {
            this.form.passWeight = 50;
          }
          this.ensureVoteWeights();
        }
        this.drawer = true;
        // 仅在未配置时给默认值，不再强制覆盖已保存的“连续主管审批终点”
        if (this.form.directorMode === undefined || this.form.directorMode === null) {
          this.form.directorMode = 1;
        }
        // 部门节点：按需加载部门候选（只需加载一次）
        if (setType === 7 && !this.deptOptions.length) {
          getSimpleDeptList()
            .then((list) => {
              this.deptOptions = Array.isArray(list) ? list : [];
            })
            .catch(() => {});
        }
        // 超时转办兜底人候选项（按需加载一次）
        if (!this.fallbackUserOptions.length) {
          getSimpleUserList()
            .then((list) => {
              this.fallbackUserOptions = Array.isArray(list) ? list : [];
            })
            .catch(() => {});
        }
        this.$nextTick(() => {
          this.isInitializing = false;
        });
      },
      editTitle(refName) {
        if (this.disabled) return;
        this.isEditTitle = true;
        this.$nextTick(() => {
          this.$refs[refName]?.focus();
        });
      },
      saveTitle() {
        // 只能是 汉字字母数字
        // const reg = new RegExp("[`~!@#$^&*()=|{}':;',\\[\\].<>《》/?~！@#￥……&*（）——|{}【】‘；：”“'。，、？ ]")
        const reg = /^[a-zA-Z0-9\u4e00-\u9fa5]+$/;
        // form.nodeName
        if (!this.nodeConfig.nodeName) {
          return ElMessage.warning('审批人标题不能为空');
        }
        if (!reg.test(this.nodeConfig.nodeName)) {
          return ElMessage.warning('审批人标题只能是数字字母汉字');
        }
        this.isEditTitle = false;
      },
      saveNodeTitle() {
        // const reg = new RegExp("[`~!@#$^&*()=|{}':;',\\[\\].<>《》/?~！@#￥……&*（）——|{}【】‘；：”“'。，、？ ]")
        const reg = /^[a-zA-Z0-9\u4e00-\u9fa5]+$/;
        // form.nodeName
        if (!this.form.nodeName) {
          return ElMessage.warning('审批人标题不能为空');
        }
        if (!reg.test(this.form.nodeName)) {
          return ElMessage.warning('审批人标题只能是数字字母汉字');
        }
        this.isEditTitle = false;
      },
      emit(data) {
        this.$emit('update:modelValue', data);
      },
      save() {
        const _form = this.form;

        if (!_form.nodeKey) {
          // 运维无需手填技术字段，缺失时自动生成
          _form.nodeKey = generateNodeKey(_form.type);
        }
        // 票签校验：仅支持指定成员/角色/部门，且权重合计需等于 100
        if (_form.examineMode === 4) {
          if (![1, 3, 7].includes(_form.setType)) {
            return ElMessage.warning('票签仅支持「指定成员 / 角色 / 部门」审批人类型，请调整审批人类型或改用其他审批方式');
          }
          if (!_form.passWeight || Number(_form.passWeight) < 1 || Number(_form.passWeight) > 100) {
            return ElMessage.warning('请设置 1~100 之间的票签通过权重阈值');
          }
          const list = _form.nodeAssigneeList || [];
          if (!list.length) {
            return ElMessage.warning('请先选择审批人并分配投票权重');
          }
          const invalid = list.some((it) => !Number(it.weight) || Number(it.weight) < 1);
          if (invalid) {
            return ElMessage.warning('每位审批人的投票权重需大于 0');
          }
          if (this.totalWeight !== 100) {
            return ElMessage.warning(`票签审批人权重合计需等于 100%，当前为 ${this.totalWeight}%`);
          }
        }
        switch (_form.setType) {
          case 1: {
            // 选择成员
            if (!_form.nodeAssigneeList || !_form.nodeAssigneeList.length) return ElMessage.warning('请先选择指定成员');
            break;
          }
          case 3: {
            // 选择角色
            if (!_form.nodeAssigneeList || !_form.nodeAssigneeList.length) return ElMessage.warning('请先选择审批角色');
            break;
          }
          case 7: {
            // 选择部门
            if (!_form.nodeAssigneeList || !_form.nodeAssigneeList.length) return ElMessage.warning('请先选择审批部门');
            break;
          }
          case 10: {
            // 表单人员字段
            if (!_form.nodeAssigneeList || !_form.nodeAssigneeList.length) return ElMessage.warning('请先选择表单中的人员字段');
            break;
          }
          case 4: {
            // 发起人自选
            if (!_form.nodeCandidate) {
              _form.nodeCandidate = { type: [1, 2].includes(_form.selectMode) ? 0 : 1, assignees: [] };
            }
            const config = selectModeOptions_config[this.form.selectMode] || {};
            const assignees = _form.nodeCandidate.assignees || [];
            const limit = this.getSelectModeLimit(this.form.selectMode);
            // 留空表示发起时自由选择；只有在配置了候选池时，才要求候选池人数满足该自选模式的下限
            if (assignees.length > 0 && assignees.length < limit.minSelected) {
              return ElMessage.warning(`${config.label || '发起人自选'}至少需要选择 ${limit.minSelected} 个候选人`);
            }
            break;
          }
        }
        // 超时升级/转办：仅在“自动转办”模式下保留兜底人
        if (_form.termMode !== 3 && _form.extendConfig && _form.extendConfig.timeoutFallbackUserId) {
          delete _form.extendConfig.timeoutFallbackUserId;
        }
        // AI 自动预审（callAi）配置
        if (this.aiReview.enabled) {
          _form.callAi = this.aiReview.agentId || 'default';
          _form.extendConfig = {
            ...(_form.extendConfig || {}),
            aiConfig: {
              agentId: this.aiReview.agentId || 'default',
              promptTemplate: this.aiReview.promptTemplate || '',
              confidenceThreshold: Number(this.aiReview.confidenceThreshold ?? 0.8),
              fallbackStrategy: this.aiReview.fallbackStrategy || 'MANUAL',
            },
          };
        } else {
          _form.callAi = undefined;
          if (_form.extendConfig) {
            delete _form.extendConfig.aiConfig;
          }
        }
        if (_form.actionUrl && _form.actionUrl.length) {
          const { id, name } = _form.actionUrl[0];
          _form.actionUrl = `${id}:${name}`;
          // 多挂载配置：数据域隔离 + 回写冲突阻断
          const subFormConfigs = (this.subFormList || []).map((sf) => ({
            templateId: sf.id,
            templateName: sf.name,
            requiredOnAgree: Boolean(sf.requiredOnAgree),
            writeBackMappings: (sf.writeBackMappings || []).filter((w) => w.subFieldKey && w.targetVarKey),
            fieldPermissions: (sf.fieldPermissions || []).filter((fp) => fp.opera !== '1' || fp.required),
          }));
          // 回写冲突校验（配置期阻断，防止多表单写同一变量互相覆盖）
          const targetSeen = {};
          for (const cfg of subFormConfigs) {
            for (const wb of cfg.writeBackMappings) {
              if (targetSeen[wb.targetVarKey]) {
                return ElMessage.error(`子表单「${cfg.templateName}」回写目标变量「${wb.targetVarKey}」与其他子表单冲突，请修改映射后再保存`);
              }
              targetSeen[wb.targetVarKey] = cfg.templateName;
            }
          }
          _form.extendConfig = {
            ...(_form.extendConfig || {}),
            subFormConfigs,
            // 兼容旧结构：单挂载字段保留第一张
            subFormConfig: subFormConfigs[0],
          };
        } else {
          _form.actionUrl = undefined;
          if (_form.extendConfig) {
            delete _form.extendConfig.subFormConfig;
            delete _form.extendConfig.subFormConfigs;
          }
        }
        this.emit(_form);
        this.drawer = false;
      },
      delNode() {
        confirmDeleteNode(() => this.emit(this.nodeConfig.childNode));
      },
      delUser(index) {
        this.form.nodeAssigneeList.splice(index, 1);
      },
      delRole(index) {
        this.form.nodeAssigneeList.splice(index, 1);
      },
      delAssigneeItem(index) {
        this.form.nodeCandidate.assignees.splice(index, 1);
      },
      delFormTemplate(index) {
        const removed = this.form.actionUrl.splice(index, 1)[0];
        if (removed) {
          this.subFormList = this.subFormList.filter((sf) => String(sf.id) !== String(removed.id));
        }
        if (!this.form.actionUrl.length) {
          this.subFormStructure = {};
        }
      },
      buildDefaultSubForm(item) {
        return {
          id: item?.id,
          name: item?.name,
          structure: null,
          requiredOnAgree: false,
          writeBackMappings: [],
          fieldPermissions: [],
        };
      },
      initSubFormList() {
        const savedMulti = this.form.extendConfig?.subFormConfigs;
        const savedSingle = this.form.extendConfig?.subFormConfig || {};
        const list = Array.isArray(this.form.actionUrl) ? this.form.actionUrl : [];
        this.subFormList = list.map((item) => {
          const saved = Array.isArray(savedMulti)
            ? savedMulti.find((c) => String(c.templateId) === String(item.id))
            : (String(savedSingle.templateId) === String(item.id) ? savedSingle : null);
          const sf = this.buildDefaultSubForm(item);
          if (saved) {
            sf.requiredOnAgree = Boolean(saved.requiredOnAgree);
            sf.writeBackMappings = Array.isArray(saved.writeBackMappings)
              ? JSON.parse(JSON.stringify(saved.writeBackMappings))
              : [];
            sf.fieldPermissions = Array.isArray(saved.fieldPermissions)
              ? JSON.parse(JSON.stringify(saved.fieldPermissions))
              : [];
          }
          this.loadSubFormStructure(item.id);
          return sf;
        });
        this.activeSubFormPanels = this.subFormList.length ? [this.subFormList[0].id] : [];
      },
      writeBackConflictOf(sf) {
        const mine = (sf.writeBackMappings || []).map((w) => w.targetVarKey).filter(Boolean);
        for (const key of mine) {
          const other = (this.subFormList || []).find(
            (o) => String(o.id) !== String(sf.id) && (o.writeBackMappings || []).some((w) => w.targetVarKey === key)
          );
          if (other) {
            return key;
          }
        }
        return '';
      },
      buildFieldPermissions(structure) {
        // 依据表单结构生成字段级权限行（默认可编辑）
        const rows = [];
        const walk = (node) => {
          if (!node) return;
          if (Array.isArray(node)) {
            node.forEach(walk);
            return;
          }
          if (node.id && node.label && node.type) {
            rows.push({ id: node.id, label: node.label, opera: '1', required: false });
          }
          if (Array.isArray(node.list)) node.list.forEach(walk);
          if (Array.isArray(node.columns)) node.columns.forEach(walk);
          if (node.childNode) walk(node.childNode);
        };
        walk(structure?.fields || structure);
        return rows;
      },
      selectHandle(type, assignees) {
        // type: 1人员, 3角色 5子表单
        this.select(type, { assignees });
      },
      ensureVoteWeights() {
        const list = this.form?.nodeAssigneeList;
        if (!Array.isArray(list) || !list.length) return;
        const needFill = list.some((it) => it.weight === undefined || it.weight === null || it.weight === '');
        if (needFill) {
          this.distributeWeights(list);
        }
      },
      distributeWeights(list) {
        const arr = Array.isArray(list) ? list : [];
        const n = arr.length;
        if (!n) return;
        const base = Math.floor(100 / n);
        let remain = 100 - base * n;
        arr.forEach((it) => {
          const extra = remain > 0 ? 1 : 0;
          it.weight = base + extra;
          if (remain > 0) remain -= 1;
        });
      },
      evenlyAssignWeight() {
        this.distributeWeights(this.form.nodeAssigneeList || []);
      },
      getSelectModeLimit(mode) {
        // 1 自选一个人：只能配 1 个候选；2 自选多个人：至少 2 个候选；3 自选角色：至少 1 个候选角色
        if (mode === 2) {
          return { minSelected: 2 };
        }
        if (mode === 1) {
          return { minSelected: 1, maxSelected: 1 };
        }
        return { minSelected: 1 };
      },
      selectHandle_nodeCandidate(nodeCandidate) {
        const expectedType = [1, 2].includes(this.form.selectMode) ? 0 : 1;
        const safeCandidate =
          nodeCandidate && typeof nodeCandidate === 'object'
            ? {
                ...nodeCandidate,
                type: nodeCandidate.type !== undefined ? nodeCandidate.type : expectedType,
                assignees: Array.isArray(nodeCandidate.assignees) ? nodeCandidate.assignees : [],
              }
            : { type: expectedType, assignees: [] };
        this.form.nodeCandidate = safeCandidate;
        const limit = this.getSelectModeLimit(this.form.selectMode);
        // form.nodeCandidate: {type: 0(用户)|1(角色), assignees: {name, id}[]}
        // select type: 1人员, 3角色 5子表单
        this.select({ 0: 1, 1: 3 }[safeCandidate.type], { ...safeCandidate, ...limit });
      },
      selectModeChange(mode) {
        const oldMode = this.form.selectMode;
        this.form.selectMode = mode;
        // console.error(mode, oldMode, 'mode, oldMode')
        if (!this.form.nodeCandidate) {
          this.form.nodeCandidate = {};
        }
        // selectMode(mode): 1(自选一个人) | 2(自选多个人) | 3(自选角色)
        // nodeCandidate.type 0:用户 1:角色
        this.form.nodeCandidate.type = [1, 2].includes(mode) ? 0 : 1;
        const isSameMode = [1, 2].includes(mode) && [1, 2].includes(oldMode);
        if (!isSameMode || !Array.isArray(this.form.nodeCandidate.assignees)) {
          // selectMode 变化 对 assignees 重置
          this.form.nodeCandidate.assignees = [];
        }
      },
      onDeptChange(ids) {
        const selected = Array.isArray(ids) ? ids : [];
        this.form.nodeAssigneeList = selected.map((id) => {
          const matched = this.deptOptions.find((d) => String(d.id) === String(id));
          return { id: String(id), name: matched?.name || String(id) };
        });
      },
      setTypeChange(setType) {
        // console.error(type, 'type, oldType', oldType)
        const oldType = this.form.setType;
        this.form.setType = setType;
        // 原数据
        if ([1, 3, 7, 10].includes(oldType)) {
          // 上次setType 为 1:选择成员 / 3:角色 / 7:部门 对 nodeAssigneeList 重置
          this.form.nodeAssigneeList = [];
        } else if (oldType === 4) {
          // 4: 发起人自选 重置（保留 type，避免切回时 type 丢失）
          this.form.nodeCandidate = {
            type: [1, 2].includes(this.form.selectMode) ? 0 : 1,
            assignees: [],
          };
        }
        // 新数据
        if ([1, 3, 7, 10].includes(setType)) {
          if (!this.form.nodeAssigneeList) this.form.nodeAssigneeList = [];
          if (setType === 7 && !this.deptOptions.length) {
            getSimpleDeptList()
              .then((list) => {
                this.deptOptions = Array.isArray(list) ? list : [];
              })
              .catch(() => {});
          }
        } else if (setType === 4) {
          if (!Array.isArray(this.form.nodeCandidate?.assignees) || this.form.nodeCandidate?.type === undefined) {
            this.selectModeChange(this.form.selectMode);
          }
        }
      },
      toText(nodeConfig) {
        // 审批人摘要：直接展示运维看得懂的审批人/角色/部门/主管/矩阵信息
        const type = nodeConfig.setType;
        const names = (list) => (Array.isArray(list) ? list.map((item) => item.name).filter(Boolean).join('、') : '');
        const modeText = (base) => {
          if (!nodeConfig.examineMode || nodeConfig.examineMode === 1) return base;
          const labelMap = { 1: '依次审批', 2: '会签', 3: '或签', 4: '票签' };
          if (nodeConfig.examineMode === 4) {
            return `${base}（票签，同意权重≥${nodeConfig.passWeight || 50}%通过）`;
          }
          return `${base}（${labelMap[nodeConfig.examineMode] || '多方式'}）`;
        };
        if (type === 1) {
          const text = names(nodeConfig.nodeAssigneeList);
          return text ? modeText(text) : false;
        } else if (type === 2) {
          const head = nodeConfig.examineLevel === 1 ? '部门负责人' : `发起人的第${nodeConfig.examineLevel}级主管`;
          return head;
        } else if (type === 3) {
          const text = names(nodeConfig.nodeAssigneeList);
          if (!text) return false;
          const groupTip = nodeConfig.groupStrategy === 1 ? '全部参与' : '认领审批';
          return `角色-${text}（${groupTip}）`;
        } else if (type === 4) {
          const modeMap = { 1: '自选一个人', 2: '自选多个人', 3: '自选角色' };
          const candidates = names(nodeConfig.nodeCandidate?.assignees);
          const label = modeMap[nodeConfig.selectMode] || '发起人自选';
          return candidates ? `发起人自选-${label}（候选：${candidates}）` : `发起人自选-${label}`;
        } else if (type === 5) {
          return '发起人自己';
        } else if (type === 6) {
          const endText =
            Number(nodeConfig.directorMode) === 1 ? `直到第${nodeConfig.examineLevel || 1}级主管` : '直到最上层主管';
          return `分管领导（${endText}）`;
        } else if (type === 7) {
          const text = names(nodeConfig.nodeAssigneeList);
          if (!text) return false;
          const groupTip = Number(nodeConfig.groupStrategy) === 1 ? '全部参与' : '认领审批';
          return `部门-${text}（${groupTip}）`;
        } else if (type === 10) {
          const text = names(nodeConfig.nodeAssigneeList);
          return text ? `表单字段-${text}` : false;
        } else if (type === 9) {
          const matrix = nodeConfig?.extendConfig?.matrixConfig || {};
          const label = matrix.matrixName || matrix.name || matrix.matrixCode;
          return label ? `审批矩阵-${label}` : '审批矩阵';
        } else {
          const label = setTypeOptions_config[type] || '-';
          return label;
        }
      },
      showFormEv() {
        this.templateId = this.form.actionUrl[0].id;
        this.visibleFormDetail = !this.visibleFormDetail;
      },
      async loadSubFormStructure(templateId) {
        if (!templateId) return;
        try {
          const detail = await formTemplateApi.formTemplateDetailApi(templateId);
          const parsed = typeof detail?.content === 'string' ? JSON.parse(detail.content || '{}') : detail?.content || {};
          const structure = parsed?.formStructure || parsed || {};
          const sf = (this.subFormList || []).find((x) => String(x.id) === String(templateId));
          if (sf) {
            sf.structure = structure;
            // 依据结构补全字段级权限行（保留已配置项）
            const built = this.buildFieldPermissions(structure);
            const savedById = {};
            (sf.fieldPermissions || []).forEach((fp) => (savedById[fp.id] = fp));
            sf.fieldPermissions = built.map((row) => savedById[row.id] || row);
            this.subFormStructure = structure;
          } else {
            this.subFormStructure = structure;
          }
        } catch (e) {
          this.subFormStructure = {};
        }
      },
    },
  };
</script>

<style lang="scss">
  // 审批类型
  .self-radio-group {
    margin-bottom: 16px;
    .el-radio-group {
      display: flex;
      padding: 4px;
      width: 100%;
      background-color: var(--ai-canvas, var(--el-fill-color-light));
      border: 1px solid var(--ai-border, var(--el-border-color-lighter));
      border-radius: var(--ai-radius, 10px);
      .el-radio-button {
        flex: 1;
      }
      .el-radio-button__inner {
        width: 100%;
        border: 0 !important;
        border-radius: calc(var(--ai-radius, 10px) - 2px) !important;
        background: transparent !important;
        color: var(--ai-text, var(--el-text-color-regular)) !important;
        font-weight: 500;
        box-shadow: none !important;
        transition: background-color 180ms ease, color 180ms ease, box-shadow 180ms ease;
      }
      .el-radio-button__original-radio:checked + .el-radio-button__inner {
        background: var(--ai-surface, #fff) !important;
        color: var(--ai-primary, var(--el-color-primary)) !important;
        font-weight: 600;
        box-shadow: 0 1px 3px rgb(15 23 42 / 8%), 0 1px 2px rgb(15 23 42 / 4%) !important;
      }
    }
  }

  // 审批人员类型
  .approver-wrapper {
    border: 1px solid var(--ai-border, #e6e9f0);
    border-radius: var(--ai-radius, 10px);
    background: var(--ai-surface, #fff);
    overflow: hidden;
    .header {
      padding: 0 16px;
      background: var(--el-fill-color-light, #f8f9fc);
      border-bottom: 1px solid var(--ai-border, #e6e9f0);
      height: 38px;
      line-height: 38px;
      display: flex;
      justify-content: space-between;
      align-items: center;
      span {
        color: var(--ai-text-strong, #172033);
        font-size: 13px;
        font-weight: 600;
      }
    }
    .main-content-radio {
      padding: 12px 16px;
      width: 100%;

      &.el-radio-group {
        display: flex;
        flex-wrap: wrap;
        .el-radio {
          width: 33.33%;
          height: 34px;
          margin-right: 0px;
        }
      }
    }
  }

  // 表单表头样式
  .aForm {
    &.el-form {
      .el-form-item {
        .el-form-item__label {
          color: var(--ai-text-strong, #172033);
          font-weight: 600;
        }
      }
    }
  }

  .tags-list {
    &.inline {
      display: inline;
      width: 50%;
      margin-top: 0px;
      margin-left: 10px;
    }
    .el-tag {
      margin-right: 10px;
    }
  }
  .term-auto {
    display: flex;
    align-items: flex-start;
  }
  .allow-work-mode {
    display: flex;
    flex-direction: column;
    row-gap: 10px;
    margin-left: 20px;
  }
</style>
