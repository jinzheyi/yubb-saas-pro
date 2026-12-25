<template>
  <!-- 发起人 -->
  <promoter v-if="nodeConfig.type == 0" v-model="nodeConfig" :disabled="disabled"/>

  <!-- 审批人 -->
  <approver v-if="1 === nodeConfig.type" v-model="nodeConfig" :disabled="disabled"/>

  <!-- 抄送人 -->
  <send v-if="nodeConfig.type == 2" v-model="nodeConfig" :disabled="disabled"/>

  <!-- 分支 -->
  <branch v-if="nodeConfig.type == 4" v-model="nodeConfig" :disabled="disabled">
    <template #default="slot">
      <node-wrap v-if="slot.node" v-model="slot.node.childNode" :disabled="disabled"/>
    </template>
  </branch>

  <!-- 子流程 -->
  <sub-process v-if="nodeConfig.type == 5" v-model="nodeConfig" :disabled="disabled"/>

  <!-- 延时处理 -->
  <delay-process v-if="nodeConfig.type == 6" v-model="nodeConfig" :disabled="disabled"/>

  <!-- 触发器 -->
  <trigger v-if="nodeConfig.type == 7" v-model="nodeConfig" :disabled="disabled"/>

  <!-- 并行分支 -->
  <parallel-branch v-if="nodeConfig.type == 8" v-model="nodeConfig" :disabled="disabled">
    <template #default="slot">
      <node-wrap v-if="slot.node" v-model="slot.node.childNode" :disabled="disabled"/>
    </template>
  </parallel-branch>

  <!-- 包容分支 -->
  <merge-branch v-if="nodeConfig.type == 9" v-model="nodeConfig" :disabled="disabled">
    <template #default="slot">
      <node-wrap v-if="slot.node" v-model="slot.node.childNode" :disabled="disabled"/>
    </template>
  </merge-branch>
  <!-- 路由分支 -->
  <route-branch v-if="nodeConfig.type == 23" v-model="nodeConfig" :disabled="disabled">
    <template #default="slot">
      <node-wrap v-if="slot.node" v-model="slot.node.childNode" :disabled="disabled"/>
    </template>
  </route-branch>
  <!-- 自动通过 -->
  <passBranch v-if="nodeConfig.type === 30" v-model="nodeConfig" :disabled="disabled"/>
  <!-- 自动拒绝 -->
  <rejectBranch v-if="nodeConfig.type === 31" v-model="nodeConfig" :disabled="disabled"/>
  <!-- 结束分支 -->
  <div v-if="nodeConfig.type === -1" class="node-wrap" :modelValue="nodeConfig">
    <div class="node-wrap-box node-wrap-box--disabled end-node" :class="[`node-wrap-box--${nodeConfig.local_status}`]">
      <div class="title" style="background: var(--el-color-info)">
        <span class="title_label">{{ nodeConfig.nodeName }}</span>
      </div>
      <div class="content">
        <span>{{ $t('bpm.k0909') }}</span>
      </div>
    </div>
  </div>

  <node-wrap v-if="nodeConfig.childNode" v-model="nodeConfig.childNode" :disabled="disabled"/>
</template>

<script>
  import approver from './nodes/approver.vue';
  import promoter from './nodes/promoter.vue';
  import branch from './nodes/branch.vue';
  import parallelBranch from './nodes/parallelBranch.vue';
  import mergeBranch from './nodes/mergeBranch.vue';
  import send from './nodes/send.vue';
  import delayProcess from './nodes/delayProcess.vue';
  import trigger from './nodes/trigger.vue';
  import subProcess from './nodes/subProcess.vue';
  import routeBranch from './nodes/routeBranch.vue';
  import passBranch from './nodes/passBranch.vue';
  import rejectBranch from './nodes/rejectBranch.vue';

  export default {
    components: {
      approver,
      promoter,
      branch,
      send,
      delayProcess,
      trigger,
      subProcess,
      parallelBranch,
      mergeBranch,
      routeBranch,
      passBranch,
      rejectBranch,
    },
    props: {
      modelValue: { type: Object, default: () => {} },
      disabled: {
        type: Boolean,
        default: false,
      },
    },
    data() {
      return {
        nodeConfig: this.modelValue,
      };
    },
    watch: {
      modelValue(val) {
        this.nodeConfig = val;
      },
      nodeConfig(val) {
        this.$emit('update:modelValue', val);
      },
    },
    methods: {},
  };
</script>

<style></style>
