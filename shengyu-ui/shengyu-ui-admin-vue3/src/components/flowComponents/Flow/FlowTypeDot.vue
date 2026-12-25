<template>
  <div class="assignee-container">
    <!-- 类型 -->
    <template v-if="type === TaskTypeEnum.TRANSFER">
      <el-avatar :size="36" color="#1989fa" style="background-color: #1989fa">
        <svg-icon color="#FFF" style="font-size: 20px" icon-class="flow-publish" class-name="svg-icon" />
      </el-avatar>
    </template>
    <template v-else-if="status === 1">
      <el-avatar :size="36" style="background-color: #3f73f6">
        <svg-icon color="#FFF" style="font-size: 32px" icon-class="flow-approval" class-name="svg-icon" />
      </el-avatar>
    </template>
    <template v-else>
      <flow-node-avatar :size="36" :show-name="false" :name="name" />
    </template>

    <!-- 状态 -->
    <div class="badge">
      <template  v-if="type == -1">
        <el-tooltip :content="$t('bpm.k0611')" placement="left">
          <svg-icon icon-class="in-progress" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 0">
        <el-tooltip :content="$t('bpm.k1167')" placement="left">
          <svg-icon icon-class="comment" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 1">
        <el-tooltip :content="$t('bpm.k0269')" placement="left">
          <svg-icon icon-class="approval" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 2">
        <el-tooltip :content="$t('bpm.k0653')" placement="left">
          <svg-icon icon-class="auto-copy" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 3">
        <el-tooltip :content="$t('bpm.k0239')" placement="left">
          <svg-icon icon-class="approval" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 4">
        <el-tooltip :content="$t('bpm.k1455')" placement="left">
          <svg-icon icon-class="reject" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 5">
        <el-tooltip :content="$t('bpm.k1156')" placement="left">
          <svg-icon icon-class="claim" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 6">
        <el-tooltip :content="$t('bpm.k1335')" placement="left">
          <svg-icon icon-class="transfer" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 7">
        <el-tooltip :content="$t('bpm.k0417')" placement="left">
          <svg-icon icon-class="delegate" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 8">
        <el-tooltip :content="$t('bpm.k1325')" placement="left">
          <svg-icon icon-class="auto-jump" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 9">
        <el-tooltip :content="$t('bpm.k0732')" placement="left">
          <svg-icon icon-class="reclaim" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 10">
        <el-tooltip :content="$t('bpm.k0355')" placement="left">
          <svg-icon icon-class="resume" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 15">
        <el-tooltip :content="$t('bpm.k0719')" placement="left">
          <svg-icon icon-class="cancel" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 16">
        <el-tooltip :content="$t('bpm.k0466')" placement="left">
          <svg-icon icon-class="terminate" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 17">
        <el-tooltip :content="$t('bpm.k1314')" placement="left">
          <svg-icon icon-class="timeout" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 18">
        <el-tooltip :content="$t('bpm.k0418')" placement="left">
          <svg-icon icon-class="delegate-return" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 19">
        <el-tooltip :content="$t('bpm.k1089')" placement="left">
          <svg-icon icon-class="auto-jump" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 20">
        <el-tooltip :content="$t('bpm.k1084')" placement="left">
          <svg-icon icon-class="auto-complete" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 21">
        <el-tooltip :content="$t('bpm.k1085')" placement="left">
          <svg-icon icon-class="auto-reject" />
        </el-tooltip>
      </template>
      <template v-else-if="type === 22">
        <el-tooltip :content="$t('bpm.k1305')" placement="left">
          <svg-icon icon-class="call-process" />
        </el-tooltip>
      </template>
      <template v-else-if="type == 500">
        <el-tooltip :content="$t('bpm.k0121')" placement="left">
          <svg-icon icon-class="comment" />
        </el-tooltip>
      </template>
      <template v-else-if="type == 501">
        <el-tooltip :content="$t('bpm.k0640')" placement="left">
          <svg-icon icon-class="auto-copy" />
        </el-tooltip>
      </template>
      <template v-else-if="type == 502">
        <el-tooltip :content="$t('bpm.k1420')" placement="left">
          <svg-icon icon-class="claim" />
        </el-tooltip>
      </template>
      <template v-else-if="type == 503">
        <el-tooltip :content="$t('bpm.k1324')" placement="left">
          <svg-icon icon-class="auto-jump" />
        </el-tooltip>
      </template>
      <template v-else-if="type == 504">
        <el-tooltip :content="$t('bpm.k1455')" placement="left">
          <svg-icon icon-class="reject" />
        </el-tooltip>
      </template>
      <template v-else-if="type == 505">
        <el-tooltip :content="$t('bpm.k1428')" placement="left">
          <svg-icon icon-class="auto-jump" />
        </el-tooltip>
      </template>
      <template v-else-if="type == 506">
        <el-tooltip :content="$t('bpm.k0717')" placement="left">
          <svg-icon icon-class="cancel" />
        </el-tooltip>
      </template>
      <template v-else-if="type == 507">
        <el-tooltip :content="$t('bpm.k0638')" placement="left">
          <svg-icon icon-class="comment" />
        </el-tooltip>
      </template>
      <template v-else>
        <el-tooltip :content="$t('bpm.k1145')" placement="left">
          <svg-icon icon-class="in-progress" />
        </el-tooltip>
      </template>
    </div>
  </div>
</template>

<script setup lang="ts">
  import SvgIcon from '../SvgIcon/index.vue';
  import FlowNodeAvatar from './FlowNodeAvatar.vue';
  import { TaskTypeEnum } from './enums';

  defineProps({
    status: { type: Number, default: 0 },
    type: { type: Number, default: 0 },
    name: { type: String, default: '' },
  });
</script>

<style lang="scss" scoped>
  .assignee-container {
    position: relative;
    top: -5px;
    left: -13px;

    .badge {
      $BadgeSize: 18px;
      $BadgeOffset: -4px;
      position: absolute;
      width: $BadgeSize;
      height: $BadgeSize;
      display: flex;
      align-items: center;
      justify-content: center;
      bottom: $BadgeOffset;
      right: $BadgeOffset;
      z-index: 999;
      border: 2px solid #fff;
      background-color: #fff;
      border-radius: 50%;
      overflow: hidden;
    }

    .svg-icon {
      display: inline;
      font-size: 36px;
    }
  }
</style>
