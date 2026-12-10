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
    <el-drawer v-model="drawer" title="审批人设置" destroy-on-close append-to-body :size="600" class="aDrawer">
      <template #header>
        <div class="node-wrap-drawer__title">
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
          <el-input v-model="form.nodeKey" clearable class="w-40 pl-1.5" placeholder="请填写nodeKey"/>
        </div>
      </template>
      <el-container>
        <el-main>
          <el-form label-position="top" class="aForm" v-if="false">
            <el-form-item label="审批类型" style="margin-bottom: 8px">
              <el-radio-group v-model="form.typeOfApprove">
                <el-radio v-for="v of approveTypeOptions" :key="v.value" :label="v.value">{{ v.label }}</el-radio>
              </el-radio-group>
            </el-form-item>
          </el-form>
          <!-- 人工审批 -->
          <div>
            <div class="self-radio-group">
              <el-radio-group v-model="radio1">
                <el-radio-button v-for="v of approveType_1_options" :key="v.value" :label="v.value">{{ v.label }}</el-radio-button>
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
                      </el-radio-group>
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
              <el-divider/>
              <el-form-item label="审批人与提交人为同一人时">
                <el-radio-group v-model="form.approveSelf">
                  <el-radio v-for="v of approveSelfOptions" :key="v.value" style="width: 50%" :label="v.value">{{ v.label }}</el-radio>
                </el-radio-group>
              </el-form-item>
            </el-form>

            <!-- 表单设置 -->
            <div v-show="radio1 === '2'">
              <el-form label-position="top" class="aForm">
                <el-form-item label="添加子表单">
                  <div class="flex flex-align-center">
                    <el-button type="primary" icon="plus" round @click="selectHandle(5, form.actionUrl)">选择子表单</el-button>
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

              <el-form-item label="提示: ">
                <div><el-text type="primary">*</el-text>&nbsp;若审批人设置为连续多级上级、连续多级部门负责人时，允许的加签 / 减签不能生效。</div>
                <div><el-text type="primary">*</el-text>&nbsp;若多人审批方式为依次审批时，允许的加签 / 减签不能生效。</div>
              </el-form-item>
            </el-form>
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
  import FormDetail from './formDetail.vue';
  import addNode from './addNode.vue';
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

  export default {
    components: {
      addNode,
      FormDetail,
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
        rejectStrategy_options,
        rejectStart_options,
      };
    },
    computed: {},
    watch: {
      modelValue() {
        this.nodeConfig = this.modelValue;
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
        this.form = JSON.parse(JSON.stringify(this.nodeConfig));
        const { formStructure } = this.getProcessForm();
        const { formId, formName } = this.getBusinessForm();
        const businessForm = this.getBusinessForm();
        console.log(7777777);
        console.log(this.form);
        console.log(this.getProcessForm());
        console.log(this.getBusinessForm());

        const formConfig = this.form.extendConfig?.formConfig || [];

        const operateTable = (formStructure?.fields || []).map((item) => {
          let opera = '1';
          formConfig.map((i) => {
            if (item.id === i.id) {
              opera = i.opera;
            }
          });
          return { label: item.label, id: item.id, opera: opera };
        });
        this.form.extendConfig = { formConfig: operateTable };

        // 自定义表单新增控制节点是否可编辑参数
        if (formId) {
          if (formConfig.length === 0) {
            this.form.extendConfig = { formConfig: [{ label: formName, id: formId, opera: '1' }] };
          } else {
            const operateTable2 = formConfig.map((item) => {
              let opera = '1';
              if (item.id === formId) {
                opera = item.opera;
              }
              return {
                label: formName,
                id: formId,
                opera: opera,
              };
            });
            this.form.extendConfig = { formConfig: operateTable2 };
          }
        }

        // 将后台给的 actionUrl 重新组装
        const newActionUrl = this.form?.actionUrl;
        if (newActionUrl && newActionUrl.length !== 0) {
          const val = newActionUrl.split(':');
          this.form.actionUrl = [{ id: val[0], name: val[1] }];
        } else {
          this.form.actionUrl = [];
        }
        // 根据 setType 给 nodeAssigneeList nodeCandidate做初始化
        const setType = this.form.setType;
        if ([1, 3].includes(setType)) {
          if (!this.form.nodeAssigneeList) this.form.nodeAssigneeList = [];
        } else if (setType === 4) {
          if (!Array.isArray(this.form.nodeCandidate?.assignees)) this.selectModeChange(this.form.selectMode);
        }
        this.drawer = true;
        this.form.directorMode = 1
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
          return ElMessage.error('请填写nodeKey');
        }
        switch (_form.setType) {
          case 1: {
            // 选择成员
            if (!_form.nodeAssigneeList || !_form.nodeAssigneeList.length) return this.$message.warning('请选择成员');
            break;
          }
          case 3: {
            // 选择角色
            if (!_form.nodeAssigneeList || !_form.nodeAssigneeList.length) return this.$message.warning('请选择角色');
            break;
          }
          case 4: {
            // 发起人自选
            const config = selectModeOptions_config[this.form.selectMode] || {}; // limit: {minSelected, maxSelected}
            const assignees = _form.nodeCandidate.assignees;
            if (assignees && assignees.length) {
              // // 自选一个人
              // if (_form.selectMode === 1) {
              // 	if (assignees.length && assignees.length > 1) return this.$message.warning('自选一个人,只能选一个')
              // } else {
              // 自选多人/自选角色 需要2人以上
              if (assignees.length && assignees.length < 2) return this.$message.warning(`${config.label},只能选两个以上`);
              // }
            }
          }
        }
        if (_form.actionUrl && _form.actionUrl.length) {
          // _form.actionUrl = _form.actionUrl[0]
          const { id, name } = _form.actionUrl[0];
          _form.actionUrl = `${id}:${name}`;
        } else {
          _form.actionUrl = undefined;
        }
        this.emit(_form);
        this.drawer = false;
      },
      delNode() {
        this.emit(this.nodeConfig.childNode);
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
        this.form.actionUrl.splice(index, 1);
      },
      selectHandle(type, assignees) {
        // type: 1人员, 3角色 5子表单
        this.select(type, { assignees });
      },
      selectHandle_nodeCandidate(nodeCandidate) {
        const limit = { minSelected: 2 }; // selectModeOptions_config[this.form.selectMode]?.limit || {} // {minSelected, maxSelected}
        // form.nodeCandidate: {type: 0(用户)|1(角色), assignees: {name, id}[]}
        // select type: 1人员, 3角色 5子表单
        this.select({ 0: 1, 1: 3 }[nodeCandidate.type], { ...nodeCandidate, ...limit });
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
      setTypeChange(setType) {
        // console.error(type, 'type, oldType', oldType)
        const oldType = this.form.setType;
        this.form.setType = setType;
        // 原数据
        if ([1, 3].includes(oldType)) {
          // 上次setType 为  1:选择成员 or 3:角色 对 nodeAssigneeList 重置
          this.form.nodeAssigneeList = [];
        } else if (oldType === 4) {
          // 4: 发起人自选 重置
          this.form.nodeCandidate = {
            assignees: [],
          };
        } else if ([5].includes(oldType)) {
          // 发起人自己 对 actionUrl 重置
          this.form.actionUrl = [];
        }
        // 新数据
        if ([1, 3].includes(setType)) {
          if (!this.form.nodeAssigneeList) this.form.nodeAssigneeList = [];
        } else if (setType === 4) {
          if (!Array.isArray(this.form.nodeCandidate?.assignees)) this.selectModeChange(this.form.selectMode);
        } else if (setType === 5) {
          if (!this.form.actionUrl) this.form.actionUrl = [];
        }
      },
      toText(nodeConfig) {
        // 人工审批
        const type = nodeConfig.setType;
        if (type === 1) {
          if (nodeConfig.nodeAssigneeList && nodeConfig.nodeAssigneeList.length > 0) {
            return nodeConfig.nodeAssigneeList.map((item) => item.name).join('、');
          } else {
            return false;
          }
        } else if (type === 2) {
          return nodeConfig.examineLevel === 1 ? '部门负责人' : `发起人的第${nodeConfig.examineLevel}级主管`;
        } else if (type === 3) {
          if (nodeConfig.nodeAssigneeList && nodeConfig.nodeAssigneeList.length > 0) {
            return '角色-' + nodeConfig.nodeAssigneeList.map((item) => item.name).join('、');
          } else {
            return false;
          }
        } else {
          const label = setTypeOptions_config[type] || '-';
          return label;
        } /*else if (type === 4) {
					return '发起人自选'
				} else if (type === 5) {
					return '发起人自己'
				} else if (type === 6) {
					return '连续多级主管'
				}*/
      },
      showFormEv() {
        this.templateId = this.form.actionUrl[0].id;
        this.visibleFormDetail = !this.visibleFormDetail;
      },
      handleInput() {
        let value = Number(this.form.term);
        // 如果输入的是非数字字符，重置 form.term 为空字符串
        if (isNaN(value)) {
          this.form.term = '';
        } else {
          if (value === 0) {
            this.form.term = '';
          } else {
            // 取整并保留正整数部分
            value = Math.floor(value);
            this.$set(this, 'form.term', value);
          }
        }
      },

      onChangeCheckbox(event) {
        if(!event) {
          this.form.workDay = 1
          this.form.workTime = '23:59'
        } else {
          this.form.workTime = '23:59'
        }
      },
    },
  };
</script>

<style lang="scss">
  // 审批类型
  .self-radio-group {
    margin-bottom: 8px;
    .el-radio-group {
      //padding: 1.5px;
      width: 100%;
      line-height: 30px;
      background-color: var(--el-fill-color-darker);
      border-radius: var(--el-border-radius-small);
      .el-radio-button {
        flex: 1;
      }
      .el-radio-button__inner {
        width: 100%;
      }
    }
  }

  // 审批人员类型
  .approver-wrapper {
    border: 1px solid #e4e5e7;
    border-radius: 6px;
    overflow: hidden;
    .header {
      padding: 0 16px;
      background: #f5f6f7;
      height: 36px;
      line-height: 36px;
      display: flex;
      justify-content: space-between;
      align-items: center;
      span {
        color: #1f2329;
        font-weight: 600;
      }
    }
    .main-content-radio {
      padding: 10px 16px;
      width: 100%;

      &.el-radio-group {
        display: flex;
        flex-wrap: wrap;
        .el-radio {
          width: 33.33%;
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
          color: #1f2329;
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
