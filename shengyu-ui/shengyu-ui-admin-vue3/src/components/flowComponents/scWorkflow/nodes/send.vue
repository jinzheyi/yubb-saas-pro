<!--抄送节点-->
<template>
  <div class="node-wrap">
    <div class="node-wrap-box" :class="[disabled ? 'node-wrap-box--disabled' : '', `node-wrap-box--${nodeConfig.local_status}`]">
      <div class="title" style="background: var(--el-color-primary)">
        <el-icon class="icon"><promotion /></el-icon>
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
        <span v-else class="placeholder">请选择人员</span>
      </div>
    </div>
    <add-node v-model="nodeConfig.childNode" :disabled="disabled"/>
    <el-drawer v-model="drawer" title="抄送人设置" destroy-on-close append-to-body :size="isFullscreen ? '100%' : 640" class="aDrawer">
      <template #header>
        <div class="node-wrap-drawer__title flex items-center">
          <label v-show="!isEditTitle" @click="editTitle('nodeTitle')"
            >{{ form.nodeName }}<el-icon class="node-wrap-drawer__title-edit"><edit /></el-icon
          ></label>
          <el-input v-show="isEditTitle" ref="nodeTitle" v-model="form.nodeName" clearable class="w-40" @blur="saveTitle" @keyup.enter="saveTitle"/>
          <div class="ml-auto">
            <WindowZoomToggle v-model="isFullscreen" />
          </div>
        </div>
      </template>
      <el-container>
        <el-main>
          <el-form label-position="top">
            <el-form-item label="抄送人类型">
              <el-radio-group v-model="form.setType" @change="onSetTypeChange">
                <el-radio :label="1">指定成员</el-radio>
                <el-radio :label="3">角色</el-radio>
                <el-radio :label="7">部门</el-radio>
              </el-radio-group>
            </el-form-item>
            <el-form-item v-if="form.setType === 1" label="选择要抄送的人员">
              <el-button type="primary" icon="plus" round @click="selectHandle(1, form.nodeAssigneeList)">选择人员</el-button>
              <div class="tags-list">
                <el-tag v-for="(user, index) in form.nodeAssigneeList" :key="user.id" closable @close="delUser(index)">{{ user.name }}</el-tag>
              </div>
            </el-form-item>
            <el-form-item v-else-if="form.setType === 3" label="选择要抄送的角色">
              <el-button type="primary" icon="plus" round @click="selectHandle(3, form.nodeAssigneeList)">选择角色</el-button>
              <div class="text-xs text-slate-400 mt-1">保存后按角色下全部成员展开为抄送人</div>
              <div class="tags-list">
                <el-tag v-for="(role, index) in form.nodeAssigneeList" :key="role.id" type="info" closable @close="delUser(index)">{{ role.name }}</el-tag>
              </div>
            </el-form-item>
            <el-form-item v-else label="选择要抄送的部门">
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
              <div class="text-xs text-slate-400 mt-1">保存后按部门下全部成员展开为抄送人</div>
            </el-form-item>
            <el-form-item label="">
              <el-checkbox v-model="form.allowSelection" label="允许发起人自选抄送人"/>
              <el-checkbox v-model="form.remind" label="审批提醒"/>
              <el-checkbox v-model="form.ccSubmit" label="抄送人需要提交"/>
            </el-form-item>
          </el-form>
        </el-main>
        <el-footer>
          <el-button type="primary" @click="save">保存</el-button>
          <el-button @click="drawer = false">取消</el-button>
        </el-footer>
      </el-container>
    </el-drawer>
  </div>
</template>

<script>
  import { confirmDeleteNode } from '../utils/confirm.js';
  import addNode from './addNode.vue';
  import WindowZoomToggle from '../components/WindowZoomToggle.vue';
  import { ElMessage } from 'element-plus'
  import { generateNodeKey } from '../utils/extendConfig.js';
  import { getSimpleDeptList } from '@/api/system/dept';

  export default {
    components: {
      addNode,
      WindowZoomToggle,
    },
    inject: ['select'],
    props: {
      modelValue: { type: Object, default: () => {} },
      disabled: {
        type: Boolean,
        default: false,
      },
    },
    data() {
      return {
        isFullscreen: false,
        nodeConfig: {},
        drawer: false,
        isEditTitle: false,
        form: {},
        deptOptions: [],
      };
    },
    watch: {
      modelValue() {
        this.nodeConfig = this.modelValue;
      },
    },
    mounted() {
      this.nodeConfig = this.modelValue;
    },
    methods: {
      show() {
        if (this.disabled) return;
        this.form = JSON.parse(JSON.stringify(this.nodeConfig));
        if (!Array.isArray(this.form.nodeAssigneeList)) {
          this.form.nodeAssigneeList = [];
        }
        if (![1, 3, 7].includes(this.form.setType)) {
          this.form.setType = 1;
        }
        if (this.form.setType === 7) {
          this.loadDeptOptions();
        }
        this.drawer = true;
      },
      loadDeptOptions() {
        if (this.deptOptions.length) return;
        getSimpleDeptList()
          .then((list) => {
            this.deptOptions = Array.isArray(list) ? list : [];
          })
          .catch(() => {});
      },
      onSetTypeChange(type) {
        this.form.nodeAssigneeList = [];
        if (type === 7) {
          this.loadDeptOptions();
        }
      },
      onDeptChange(ids) {
        const selected = Array.isArray(ids) ? ids : [];
        this.form.nodeAssigneeList = selected.map((id) => {
          const matched = this.deptOptions.find((d) => String(d.id) === String(id));
          return { id: String(id), name: matched?.name || String(id) };
        });
      },
      editTitle(refName) {
        if (this.disabled) return;
        this.isEditTitle = true;
        this.$nextTick(() => {
          if (this.$refs[refName]) {
            this.$refs[refName].focus();
          }
        });
      },
      saveTitle() {
        const title = this.drawer ? this.form.nodeName : this.nodeConfig.nodeName;
        if (!title) {
          return ElMessage.warning('标题不能为空');
        }
        this.isEditTitle = false;
      },
      save() {
        if (![1, 3, 7].includes(this.form.setType)) {
          this.form.setType = 1;
        }
        if (!this.form.nodeAssigneeList || !this.form.nodeAssigneeList.length) {
          if (this.form.setType === 3) return ElMessage.warning('请先选择要抄送的角色');
          if (this.form.setType === 7) return ElMessage.warning('请先选择要抄送的部门');
          if (!this.form.allowSelection) return ElMessage.warning('请先选择要抄送的人员，或勾选允许发起人自选抄送人');
        }
        if (!this.form.nodeKey) {
          this.form.nodeKey = generateNodeKey(this.form.type);
        }
        this.$emit('update:modelValue', this.form);
        this.drawer = false;
      },
      delNode() {
        confirmDeleteNode(() => this.$emit('update:modelValue', this.nodeConfig.childNode));
      },
      delUser(index) {
        this.form.nodeAssigneeList.splice(index, 1);
      },
      selectHandle(type, assignees) {
        this.select(type, { assignees });
      },
      toText(nodeConfig) {
        if (nodeConfig.nodeAssigneeList && nodeConfig.nodeAssigneeList.length > 0) {
          const names = nodeConfig.nodeAssigneeList.map((item) => item.name).join('、');
          if (nodeConfig.setType === 3) return `角色-${names}`;
          if (nodeConfig.setType === 7) return `部门-${names}`;
          return names;
        } else {
          if (nodeConfig.allowSelection) {
            return '发起人自选';
          } else {
            return false;
          }
        }
      },
    },
  };
</script>

<style></style>
