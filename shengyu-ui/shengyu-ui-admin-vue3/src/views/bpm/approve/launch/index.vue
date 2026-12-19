<template>
  <div class="p-6 text-center text-slate-400 text-sm">正在跳转至流程办理...</div>
</template>

<script setup lang="ts">
  defineOptions({ name: 'BpmLaunch' })
  import { onMounted } from 'vue'
  import { useRouter } from 'vue-router'

  const router = useRouter()
  onMounted(() => {
    router.replace({ path: '/bpm/center', query: { tab: 'launch' } })
  })
</script>
