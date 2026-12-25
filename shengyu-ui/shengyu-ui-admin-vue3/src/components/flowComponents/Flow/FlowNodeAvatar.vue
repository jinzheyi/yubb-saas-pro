<template>
  <div class="avatar" :style="AvatarStyle">
    <el-avatar v-if="resolvedAvatar && !slots.avatar" :size="size" class="icon icon--photo" :src="resolvedAvatar" />
    <el-avatar
      v-else-if="!slots.avatar"
      :size="size"
      class="icon icon--initial"
      :style="initialBadgeStyle"
    >
      <template v-if="name">
        {{ name?.charAt(0) || '-' }}
      </template>
      <UserFilled v-else />
    </el-avatar>
    <el-avatar v-else :size="size" class="icon icon--slot">
      <slot name="avatar"></slot>
    </el-avatar>
    <div v-if="showName" class="name" :style="NameStyle" :title="name">{{ name }}</div>
  </div>
</template>

<script setup>
  import { computed, onBeforeMount, useSlots } from 'vue';
  import { UserFilled } from '@element-plus/icons-vue';
  import { ensureUserAvatarsLoaded, lookupUserAvatar } from './userAvatarCache';

  const slots = useSlots();

  const props = defineProps({
    size: { type: Number, default: 24 },
    id: { type: [String, Number], default: '' },
    name: { type: String, default: '' },
    avatar: { type: String, default: '' },
    showName: { type: Boolean, default: true },
  });

  const SOFT_PALETTES = [
    { bg: '#eef2ff', color: '#4f46e5' }, // 柔靛蓝
    { bg: '#e0f2fe', color: '#0369a1' }, // 柔天蓝
    { bg: '#ecfdf5', color: '#047857' }, // 柔翠绿
    { bg: '#fef3c7', color: '#b45309' }, // 柔琥珀
    { bg: '#f3e8ff', color: '#7e22ce' }, // 柔丁香
    { bg: '#f1f5f9', color: '#475569' }, // 柔石板灰
  ];

  const resolvedAvatar = computed(() => props.avatar || lookupUserAvatar(props.id, props.name));

  const initialBadgeStyle = computed(() => {
    const str = String(props.name || props.id || 'A');
    let hash = 0;
    for (let i = 0; i < str.length; i++) {
      hash = (hash * 31 + str.charCodeAt(i)) >>> 0;
    }
    const palette = SOFT_PALETTES[hash % SOFT_PALETTES.length];
    return {
      backgroundColor: palette.bg,
      color: palette.color,
      border: '1px solid rgba(15, 23, 42, 0.06)',
      fontWeight: 600,
    };
  });

  const AvatarStyle = computed(() => {
    const padding = props.showName ? 4 : 0;
    return {
      height: props.size + padding * 2 + 'px',
      borderRadius: (props.size + padding * 2) / 2 + 'px',
      padding: props.showName ? '3px 10px 3px 4px' : '0px',
    };
  });

  const NameStyle = computed(() => ({
    fontSize: Math.max(12, Math.round(props.size / 2 + 1)) + 'px',
  }));

  onBeforeMount(() => {
    if (!props.avatar) {
      ensureUserAvatarsLoaded();
    }
  });
</script>

<style lang="scss" scoped>
  .avatar {
    background: var(--el-fill-color-light);
    border: 1px solid var(--el-border-color);
    color: var(--el-text-color-primary);
    display: inline-flex;
    align-items: center;
    width: fit-content;
    gap: 6px;

    .icon {
      overflow: hidden;
      flex-shrink: 0;

      &--photo {
        background: transparent;
      }

      &--slot {
        background: #eef2ff;
        color: #4f46e5;
      }
    }

    .name {
      max-width: 110px;
      overflow: hidden;
      white-space: nowrap;
      text-overflow: ellipsis;
      color: var(--el-text-color-primary);
    }
  }
</style>
