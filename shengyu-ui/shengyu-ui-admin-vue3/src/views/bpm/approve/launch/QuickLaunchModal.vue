<template>
  <el-dialog
    :model-value="modelValue"
    :fullscreen="isFullscreen"
    width="680px"
    append-to-body
    destroy-on-close
    @update:model-value="(val) => emit('update:modelValue', val)"
  >
    <template #header>
      <div class="flex items-center justify-between pr-6">
        <span class="text-base font-medium">{{ $t('bpm.k0616') }}</span>
        <WindowZoomToggle v-model="isFullscreen" />
      </div>
    </template>
    <div class="mb-3">
      <el-input
        v-model="keyword"
        :placeholder="$t('bpm.k0708')"
        clearable
        :prefix-icon="Search"
      />
    </div>
    <div v-loading="loading" class="max-h-[420px] overflow-y-auto pr-1">
      <el-empty v-if="!filteredCategories.length" :description="$t('bpm.k0789')" />
      <div v-for="cat in filteredCategories" :key="cat.categoryId" class="mb-4">
        <div class="mb-2 text-[13px] font-semibold text-slate-600">{{ cat.categoryName }}</div>
        <div class="grid grid-cols-2 gap-2.5">
          <div
            v-for="proc in cat.processList"
            :key="proc.processId"
            class="flex cursor-pointer items-center gap-3 rounded-xl border border-slate-200 bg-white p-3 transition hover:border-indigo-500 hover:bg-indigo-50/40"
            @click="selectProcess(proc)"
          >
            <div class="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-indigo-50 text-indigo-600">
              <LeIcon class="text-[22px]" :icon-class="`${flowIconPrefix}${proc.processIcon}`" />
            </div>
            <div class="min-w-0 flex-1">
              <div class="truncate text-[13.5px] font-semibold text-slate-800">{{ proc.processName }}</div>
              <div class="truncate text-[12px] text-slate-400">{{ proc.remark || $t('bpm.k0952') }}</div>
            </div>
          </div>
        </div>
      </div>
    </div>
  </el-dialog>

  <ItemDrawer v-if="drawerVisible" v-model="drawerVisible" :record="selectedRecord" @update="handleLaunched" />
</template>

<script setup lang="ts">
  import { computed, ref, watch } from 'vue';
  import { Search } from '@element-plus/icons-vue';
  import model from '@/api/bpm/process';
  import { flowIconPrefix } from '@/utils/index';
  import ItemDrawer from './ItemDrawer.vue';
  import WindowZoomToggle from '@/components/flowComponents/scWorkflow/components/WindowZoomToggle.vue';

  const isFullscreen = ref(false);

  const props = defineProps<{ modelValue: boolean }>();
  const emit = defineEmits<{
    'update:modelValue': [val: boolean];
    launched: [];
  }>();

  const keyword = ref('');
  const loading = ref(false);
  const categories = ref<any[]>([]);
  const drawerVisible = ref(false);
  const selectedRecord = ref<any>({});

  const loadList = async () => {
    loading.value = true;
    try {
      const res = await model.launchProcessListApi();
      categories.value = Array.isArray(res) ? res : [];
    } finally {
      loading.value = false;
    }
  };

  watch(
    () => props.modelValue,
    (open) => {
      if (open) {
        keyword.value = '';
        loadList();
      }
    },
    { immediate: true }
  );

  const filteredCategories = computed(() => {
    const kw = keyword.value.trim().toLowerCase();
    return categories.value
      .map((cat) => ({
        ...cat,
        processList: (cat.processList || []).filter((p: any) => {
          if (!kw) return true;
          return (
            String(p.processName || '').toLowerCase().includes(kw) ||
            String(p.remark || '').toLowerCase().includes(kw)
          );
        }),
      }))
      .filter((cat) => cat.processList.length > 0);
  });

  const selectProcess = (proc: any) => {
    selectedRecord.value = proc;
    emit('update:modelValue', false);
    drawerVisible.value = true;
  };

  const handleLaunched = () => {
    emit('launched');
  };
</script>
