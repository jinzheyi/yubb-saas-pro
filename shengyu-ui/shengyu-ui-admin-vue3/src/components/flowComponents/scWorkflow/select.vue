<template>
  <el-dialog
    v-model="dialogVisible"
    class="le-dialog"
    :title="curTitle"
    :width="[1, 5].indexOf(type) !== -1 ? 800 : 500"
    destroy-on-close
    append-to-body
    @closed="$emit('closed')"
  >
    <template v-if="[1, 3].includes(type)">
      <template v-if="nodeCandidates.length">
        <div class="sc-user-select sc-user-select-role">
          <div class="sc-user-select__left" style="flex: 1">
            <div class="sc-user-select__select">
              <div class="sc-user-select__tree">
                <el-scrollbar>
                  <el-tree
                    ref="nodeCandidatesTree"
                    class="menu"
                    :data="nodeCandidates"
                    :node-key="nodeCandidatesProps.key"
                    :props="nodeCandidatesProps"
                    show-checkbox
                    check-strictly
                    check-on-click-node
                    :expand-on-click-node="false"
                    :default-checked-keys="selectedIds"
                    @check-change="assigneesClick"
                  />
                </el-scrollbar>
              </div>
            </div>
          </div>
          <div class="sc-user-select__toicon">
            <el-icon><ArrowRight /></el-icon>
          </div>
          <div class="sc-user-select__selected">
            <header>{{ $t('bpm.selectedCount', { count: selected.length }) }}</header>
            <ul style="padding: 0; margin: 0">
              <el-scrollbar>
                <li v-for="(item, index) in selected" :key="item.id">
                  <span class="name">
                    <span class="truncate">{{ item.name || '-' }}</span>
                  </span>
                  <span class="actions">
                    <el-button v-if="index !== 0" icon="ArrowUp" circle size="small" @click="sortItem(index, 'up')" />
                    <el-button v-if="index !== selected.length - 1" icon="ArrowDown" circle size="small" @click="sortItem(index, 'down')" />
                    <el-button type="danger" icon="Delete" circle size="small" @click="deleteSelected(index)" />
                  </span>
                </li>
              </el-scrollbar>
            </ul>
          </div>
        </div>
      </template>
      <template v-else>
        <template v-if="type === 1">
          <div class="sc-user-select">
            <div class="sc-user-select__left">
              <div class="sc-user-select__search">
                <el-input v-model="username" prefix-icon="Search" :placeholder="$t('bpm.k0709')" @keyup.enter="search">
                  <template #append>
                    <el-button icon="Search" @click="search"/>
                  </template>
                </el-input>
              </div>
              <div class="sc-user-select__select">
                <div v-loading="showGrouploading" class="sc-user-select__tree">
                  <el-scrollbar>
                    <el-tree
                      ref="groupTree"
                      class="menu"
                      :data="group"
                      :node-key="groupProps.key"
                      :props="groupProps"
                      highlight-current
                      :expand-on-click-node="false"
                      :current-node-key="groupId"
                      @node-click="groupClick"
                    />
                  </el-scrollbar>
                </div>
                <div v-loading="showUserloading" class="sc-user-select__user">
                  <div class="sc-user-select__user__list">
                    <el-scrollbar ref="userScrollbar">
                      <el-tree
                        ref="userTree"
                        class="menu"
                        :data="user"
                        :node-key="userProps.key"
                        :props="userProps"
                        :default-checked-keys="selectedIds"
                        show-checkbox
                        check-on-click-node
                        @check-change="userClick"
                      />
                    </el-scrollbar>
                  </div>
                  <footer>
                    <el-pagination
                      v-model:currentPage="currentPage"
                      background
                      layout="prev,next"
                      small
                      :total="total"
                      :page-size="pageSize"
                      @current-change="paginationChange"
                    />
                  </footer>
                </div>
              </div>
            </div>
            <div class="sc-user-select__toicon">
              <el-icon><arrow-right /></el-icon>
            </div>
            <div class="sc-user-select__selected">
              <header>{{ $t('bpm.selectedCount', { count: selected.length }) }}</header>
              <ul style="margin: 0; padding: 0">
                <el-scrollbar>
                  <li v-for="(item, index) in selected" :key="item.id">
                    <span class="name">
                      <el-avatar class="shrink-0" size="small">{{ item.name?.substring(0, 1) }}</el-avatar>
                      <span class="truncate">{{ item.name || '--' }}</span>
                    </span>
                    <span class="actions">
                      <el-button v-if="index !== 0" icon="ArrowUp" circle size="small" @click="sortItem(index, 'up')" />
                      <el-button v-if="index !== selected.length - 1" icon="ArrowDown" circle size="small" @click="sortItem(index, 'down')" />
                      <el-button type="danger" icon="Delete" circle size="small" @click="deleteSelected(index)" />
                    </span>
                  </li>
                </el-scrollbar>
              </ul>
            </div>
          </div>
        </template>

        <template v-else-if="type === 3">
          <div class="sc-user-select sc-user-select-role">
            <div class="sc-user-select__left">
              <div class="sc-user-select__select">
                <div v-loading="showGrouploading" class="sc-user-select__tree">
                  <el-scrollbar>
                    <el-tree
                      ref="groupTree"
                      class="menu"
                      :data="role"
                      :node-key="roleProps.key"
                      :props="roleProps"
                      show-checkbox
                      check-strictly
                      check-on-click-node
                      :expand-on-click-node="false"
                      :default-checked-keys="selectedIds"
                      @check-change="roleClick"
                    />
                  </el-scrollbar>
                </div>
              </div>
            </div>
            <div class="sc-user-select__toicon">
              <el-icon><ArrowRight /></el-icon>
            </div>
            <div class="sc-user-select__selected">
              <header>{{ $t('bpm.selectedCount', { count: selected.length }) }}</header>
              <ul style="padding: 0; margin: 0">
                <el-scrollbar>
                  <li v-for="(item, index) in selected" :key="item.id">
                    <span class="name">
                      <span class="truncate">{{ item.name || '-' }}</span>
                    </span>
                    <span class="actions">
                      <el-button v-if="index !== 0" icon="ArrowUp" circle size="small" @click="sortItem(index, 'up')" />
                      <el-button v-if="index !== selected.length - 1" icon="ArrowDown" circle size="small" @click="sortItem(index, 'down')" />
                      <el-button type="danger" icon="Delete" circle size="small" @click="deleteSelected(index)" />
                    </span>
                  </li>
                </el-scrollbar>
              </ul>
            </div>
          </div>
        </template>
      </template>
    </template>

    <template v-else-if="type === 5">
      <div class="sc-user-select">
        <div class="sc-user-select__left">
          <div class="sc-user-select__search">
            <el-input v-model="keyword" prefix-icon="Search" :placeholder="$t('bpm.k0715')">
              <template #append>
                <el-button icon="Search" @click="searchTemplate"/>
              </template>
            </el-input>
          </div>
          <div class="sc-user-select__select">
            <div class="sc-user-select__tree">
              <el-scrollbar>
                <el-tree
                  ref="formCategoryTreeRef"
                  class="menu"
                  :data="formCategoryTree"
                  :node-key="formCategoryProps.key"
                  :props="formCategoryProps"
                  highlight-current
                  :expand-on-click-node="false"
                  :current-node-key="formCategoryId"
                  @node-click="formCategoryClick"
                />
              </el-scrollbar>
            </div>
            <div class="sc-user-select__user">
              <div class="sc-user-select__user__list">
                <el-scrollbar ref="formTemplateScrollbar">
                  <el-tree
                    ref="formTemplateTree"
                    class="menu"
                    :data="formTemplate"
                    :node-key="formTemplateProps.key"
                    :props="formTemplateProps"
                    :default-checked-keys="selectedIds"
                    show-checkbox
                    check-on-click-node
                    @check-change="formTemplateClick"
                  />
                </el-scrollbar>
              </div>
              <footer>
                <el-pagination
                  v-model:currentPage="currentPage"
                  background
                  layout="prev,next"
                  small
                  :total="total"
                  :page-size="pageSize"
                  @current-change="paginationChange"
                />
              </footer>
            </div>
          </div>
        </div>
        <div class="sc-user-select__toicon">
          <el-icon><arrow-right /></el-icon>
        </div>
        <div class="sc-user-select__selected">
          <header>{{ $t('bpm.selectedCount', { count: selected.length }) }}</header>
          <ul style="margin: 0; padding: 0">
            <el-scrollbar>
              <li v-for="(item, index) in selected" :key="item.id">
                <span class="name">
                  <el-avatar size="small">{{ item.name?.substring(0, 1) }}</el-avatar>
                  <span class="truncate">{{ item.name || '-' }}</span>
                </span>
                <span class="actions">
                  <el-button type="danger" icon="Delete" circle size="small" @click="deleteSelected(index)" />
                </span>
              </li>
            </el-scrollbar>
          </ul>
        </div>
      </div>
    </template>

    <template #footer>
      <el-button @click="dialogVisible = false">{{ $t('bpm.k0290') }}</el-button>
      <el-button type="primary" @click="save">{{ $t('bpm.k0998') }}</el-button>
    </template>
  </el-dialog>
</template>

<script>
  import config from '@/config/workflow';
  import department from '@/api/bpm/system/department';
  import user from '@/api/bpm/system/user';
  import role from '@/api/bpm/system/role';
  import formCategory from '@/api/bpm/formcategory';
  import formtemplate from '@/api/bpm/formtemplate';
  import { ElMessage } from 'element-plus';
  import LeText from '@/components/flowComponents/Text.vue';

  export default {
    props: {
      modelValue: { type: Boolean, default: false },
      minSelected: { type: Number, default: 0 },
      maxSelected: { type: Number, default: 999999 },
      bid: { type: String, default: '' },
      // 候选数据列表
      candidateAssignees: {
        type: Array, // as {name, id}[]
      },
    },
    data() {
      return {
        groupProps: {
          key: 'id',
          label: 'title',
          children: 'children',
        },
        userProps: {
          key: 'id',
          label: 'realName',
        },
        roleProps: {
          key: 'id',
          label: 'name',
          children: 'children',
        },
        nodeCandidatesProps: {
          key: 'id',
          label: 'name',
        },
        formCategoryProps: {
          key: 'id',
          label: 'name',
          children: 'children',
        },
        formTemplateProps: {
          key: 'id',
          label: 'name',
        },
        dialogVisible: false,
        showGrouploading: false,
        showUserloading: false,
        keyword: '',
        username: '',
        groupId: '',
        pageSize: config.user.pageSize,
        total: 0,
        currentPage: 1,
        group: [],
        user: [],

        role: [],
        type: 1, // 1: 用户 3: 角色 5: 子表单
        selected: [],
        value: [],

        // 表单分类
        formCategoryTree: [],
        formCategoryId: '',
        formTemplate: [],
      };
    },
    computed: {
      selectedIds() {
        return this.selected.map((t) => t.id);
      },
      curTitle() {
        return {
          1: this.$t('bpm.k1372'),
          3: this.$t('bpm.k0822'),
          5: this.$t('bpm.k0689'),
        }[this.type];
      },
      nodeCandidates() {
        return this.candidateAssignees || [];
      },
    },
    mounted() {},
    methods: {
      //打开赋值
      open(type, data) {
        // 1: 用户 3: 角色 5: 子表单
        this.type = type;
        this.value = JSON.parse(JSON.stringify(data || []));
        this.selected = JSON.parse(JSON.stringify(data || []));
        this.dialogVisible = true;
        // 人员/角色 且有候选数据列表 不做数据查询
        if ([1, 3].includes(this.type) && this.nodeCandidates.length) {
          return;
        }
        if (this.type === 1) {
          this.getGroup();
          this.getUser();
        } else if (this.type === 3) {
          this.getRole();
        } else if (this.type === 5) {
          this.getFormCategoryListTreeListEv();
          this.getFormTemplateListEv();
        }
      },
      //获取组织
      async getGroup() {
        this.showGrouploading = true;
        var res = await department.queryDepartTreeSync({ status: 1 });
        this.showGrouploading = false;
        const tree = Array.isArray(res) ? res : [];
        if (this.bid) {
          const findById = (nodes) => {
            for (const n of nodes || []) {
              if (String(n.id) === String(this.bid)) return n;
              if (Array.isArray(n.children) && n.children.length) {
                const found = findById(n.children);
                if (found) return found;
              }
            }
            return null;
          };
          const matched = findById(tree);
          this.group = matched ? [matched] : tree;
          if (this.group.length) {
            this.groupClick(this.group[0]);
          }
        } else {
          this.group = tree;
        }
      },
      //获取用户
      async getUser() {
        this.showUserloading = true;
        var params = {
          data: {
            realName: this.username || null,
            departmentId: this.groupId || null,
          },
          page: this.currentPage,
          pageSize: this.pageSize,
        };
        var res = await user.userPageApi(params);
        this.showUserloading = false;
        this.user = res.records;
        this.total = res.total || 0;
        this.$refs.userScrollbar.setScrollTop(0);
      },
      //获取角色
      async getRole() {
        this.showGrouploading = true;
        var res = await role.rolePageApi({ page: 1, pageSize: 999 });
        this.showGrouploading = false;
        this.role = res?.records;
      },
      //组织点击
      groupClick(data) {
        this.keyword = '';
        this.currentPage = 1;
        this.groupId = data.id;
        this.getUser();
      },
      //用户点击
      userClick(data, checked) {
        if (checked) {
          if (!this.selected.some((item) => String(item.id) === String(data.id))) {
            this.selected.push({
              id: data.id,
              name: data.realName,
            });
          }
        } else {
          this.selected = this.selected.filter((item) => String(item.id) !== String(data.id));
        }
      },
      //表单模板点击
      formTemplateClick(data, checked) {
        if (checked) {
          if (!this.selected.some((item) => String(item.id) === String(data.id))) {
            this.selected.push({
              id: data.id,
              name: data.name,
            });
          }
        } else {
          this.selected = this.selected.filter((item) => String(item.id) !== String(data.id));
        }
      },
      //用户分页点击
      paginationChange() {
        if (this.type === 1) {
          this.getUser();
        } else if (this.type === 5) {
          this.getFormTemplateListEv();
        }
      },
      //用户搜索
      search() {
        this.groupId = '';
        this.$refs.groupTree.setCurrentKey(this.groupId);
        this.currentPage = 1;
        this.getUser();
      },
      // 表单模板搜索
      searchTemplate() {
        this.formCategoryId = '';
        this.$refs.formCategoryTreeRef.setCurrentKey(this.formCategoryId);
        this.currentPage = 1;
        this.getFormTemplateListEv();
      },
      // 顺序调整
      sortItem(index, type) {
        const _list = this.selected;
        const cur = _list[index];
        let nextIdx = index + 1;
        if (type === 'up') {
          nextIdx = index - 1;
        }
        _list[index] = _list[nextIdx];
        _list[nextIdx] = cur;
      },
      //删除已选
      deleteSelected(index) {
        this.selected.splice(index, 1);
        if ([1, 3].includes(this.type)) {
          // 选择 候选数据
          let refKey = 'nodeCandidatesTree';
          if (!this.nodeCandidates.length) {
            // 选择人 | 角色
            refKey = this.type === 1 ? 'userTree' : 'groupTree';
          }
          this.$refs[refKey].setCheckedKeys(this.selectedIds);
        } else if (this.type === 5) {
          this.$refs.formTemplateTree.setCheckedKeys(this.selectedIds);
        }
      },
      //角色点击
      roleClick(data, checked) {
        if (checked) {
          if (!this.selected.some((item) => String(item.id) === String(data.id))) {
            this.selected.push({
              id: data.id,
              name: data.name,
            });
          }
        } else {
          this.selected = this.selected.filter((item) => String(item.id) !== String(data.id));
        }
      },
      //角色点击
      assigneesClick(data, checked) {
        if (checked) {
          if (!this.selected.some((item) => String(item.id) === String(data.id))) {
            this.selected.push({
              id: data.id,
              name: data.name,
            });
          }
        } else {
          this.selected = this.selected.filter((item) => String(item.id) !== String(data.id));
        }
      },
      //提交保存
      save() {
        this.value.splice(0, this.value.length);
        this.selected.map((item) => {
          this.value.push(item);
        });
        // 最小限制
        const minSelected = this.minSelected;
        // 最大限制
        const maxSelected = this.type === 5 ? 3 : this.maxSelected;
        const selected_l = this.selected.length;
        if (selected_l < minSelected) {
          return ElMessage.warning(`选中的数据个数不能小于${minSelected}条`);
        }
        if (selected_l > maxSelected) {
          return ElMessage.warning(`选中的数据个数不能大于${maxSelected}条`);
        }
        this.$emit('update:selected', this.value);
        this.dialogVisible = false;
      },
      // 获取表单分类树结构
      async getFormCategoryListTreeListEv() {
        let data = await formCategory.formCategoryListTreeApi({});
        this.formCategoryTree = [{ id: '', name: '所有', children: data }];
      },
      // 分类点击
      formCategoryClick(data) {
        this.keyword = '';
        this.currentPage = 1;
        this.formCategoryId = data.id;
        this.getFormTemplateListEv();
      },
      // 获取表单分类下的表单模板
      async getFormTemplateListEv() {
        var params = {
          data: {
            name: this.keyword || null,
            formCategoryId: this.formCategoryId || null,
          },
          page: this.currentPage,
          pageSize: this.pageSize,
        };
        const data = await formtemplate.formTemplateSimpleListApi(params);
        this.formTemplate = data.records;
        this.total = data.total || 0;
        this.$refs.formTemplateScrollbar.setScrollTop(0);
      },
    },
  };
</script>

<style scoped>
  .sc-user-select {
    display: flex;
    justify-content: center;
  }
  .sc-user-select__left {
    width: 500px;
  }
  .sc-user-select__right {
    flex: 1;
  }

  .sc-user-select__search {
    padding-bottom: 10px;
  }

  .sc-user-select__select {
    display: flex;
    border: 1px solid var(--el-border-color-light);
    background: var(--el-bg-color);
  }
  .sc-user-select__tree {
    width: 600px;
    height: 300px;
    border-right: 1px solid var(--el-border-color-light);
  }
  .sc-user-select__user {
    width: 400px;
    height: 300px;
    display: flex;
    flex-direction: column;
  }
  .sc-user-select__user__list {
    flex: 1;
    overflow: auto;
  }
  .sc-user-select__user footer {
    height: 36px;
    padding-top: 5px;
    border-top: 1px solid var(--el-border-color-light);
  }

  .sc-user-select__toicon {
    display: flex;
    justify-content: center;
    align-items: center;
    margin: 0 10px;
  }
  .sc-user-select__toicon i {
    display: flex;
    justify-content: center;
    align-items: center;
    background: #ccc;
    width: 20px;
    height: 20px;
    text-align: center;
    line-height: 20px;
    border-radius: 50%;
    color: #fff;
  }

  .sc-user-select__selected {
    height: 345px;
    width: 240px;
    border: 1px solid var(--el-border-color-light);
    background: var(--el-bg-color);
  }
  .sc-user-select__selected header {
    height: 43px;
    line-height: 43px;
    border-bottom: 1px solid var(--el-border-color-light);
    padding: 0 15px;
    font-size: 12px;
  }
  .sc-user-select__selected ul {
    height: 300px;
    overflow: auto;
  }
  .sc-user-select__selected li {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 5px 5px 5px 15px;
    height: 38px;
  }
  .sc-user-select__selected li .name {
    display: flex;
    align-items: center;
  }
  .sc-user-select__selected li .name .el-avatar {
    background: var(--el-color-primary);
    margin-right: 6px;
  }
  .sc-user-select__selected li .name label {
  }
  .sc-user-select__selected li .actions {
  }
  .sc-user-select__selected li:hover {
    background: var(--el-color-primary-light-9);
  }
  /*.sc-user-select__selected li:hover .actions {
	display: inline-block;
}*/

  .sc-user-select-role .sc-user-select__left {
    width: 200px;
  }
  .sc-user-select-role .sc-user-select__tree {
    border: none;
    height: 343px;
  }
  .sc-user-select-role .sc-user-select__selected {
  }

  [data-theme='dark'] .sc-user-select__selected li:hover {
    background: rgba(0, 0, 0, 0.2);
  }
  [data-theme='dark'] .sc-user-select__toicon i {
    background: #383838;
  }
</style>
