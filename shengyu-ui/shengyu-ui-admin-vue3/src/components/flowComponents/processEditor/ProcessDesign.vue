<template>
  <div class="process-design-shell">
    <div v-if="allowJsonImport" style="z-index: 999" class="fixed top-44 right-48">
      <el-button type="primary" @click="openDrawerEv">{{ $t('bpm.k0842') }}</el-button>
    </div>

    <div class="mb-2 flex shrink-0 items-center gap-2">
      <el-button size="small" :type="validationErrors.length ? 'warning' : 'success'" plain @click="showHealth = !showHealth">
        {{ validationErrors.length ? $t('bpm.healthCheckPending', { count: validationErrors.length }) : $t('bpm.k0880') }}
      </el-button>
      <span class="text-xs text-[var(--el-text-color-secondary)]">{{ $t('bpm.k0855') }}</span>
    </div>
    <el-alert v-if="showHealth && validationErrors.length" type="warning" :closable="false" class="mb-2">
      <div v-for="(err, idx) in validationErrors" :key="idx" class="text-[12px] leading-5">· {{ err }}</div>
    </el-alert>

    <ScWorkflow
      :modelValue="modelValue"
      :processForm="normalizedProcessForm"
      :businessForm="normalizedBusinessForm"
      @update:modelValue="(val) => emit('update:modelValue', val)"
    />

    <el-dialog
      v-if="allowJsonImport && drawer"
      v-model="drawer"
      class="le-dialog"
      size="600px"
      :append-to-body="true"
      :title="$t('bpm.k0843')"
      destroy-on-close
    >
      <MonacoEditor v-model="jsonFormat" height="400px" />
      <template #footer>
        <el-button type="primary" @click="copyJson">{{ $t('bpm.k0386') }}</el-button>
        <el-button @click="sureImportJson">{{ $t('bpm.k0487') }}</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="ProcessDesign" lang="ts">
  import { computed, ref } from 'vue';
  import { ElMessage, ElMessageBox } from 'element-plus';
  import ScWorkflow from '@/components/flowComponents/scWorkflow/index.vue';
  import MonacoEditor from '@/components/flowComponents/MonacoEditor/index.vue';
  import { copyText } from '@/utils';
  import { validateProcessModel } from '@/components/flowComponents/scWorkflow/utils/validateModel.js';
import { bt } from '@/utils/bpmI18n'

  const props = defineProps({
    modelValue: {
      type: Object,
      default: () => ({}),
    },
    processForm: {
      type: [Object, String],
      default: () => ({}),
    },
    businessForm: {
      type: [Object, String],
      default: () => ({}),
    },
    allowJsonImport: {
      type: Boolean,
      default: false,
    },
  });

  const emit = defineEmits(['update:modelValue']);

  const showHealth = ref(false);
  const drawer = ref(false);
  const jsonFormat = ref<any>('');

  const validationErrors = computed(() => validateProcessModel(props.modelValue) || []);

  const normalizedProcessForm = computed(() => {
    if (!props.processForm) return {};
    if (typeof props.processForm === 'string') {
      try {
        return JSON.parse(props.processForm);
      } catch {
        return {};
      }
    }
    return props.processForm;
  });

  const normalizedBusinessForm = computed(() => {
    if (!props.businessForm) return {};
    if (typeof props.businessForm === 'string') {
      try {
        return JSON.parse(props.businessForm);
      } catch {
        return {};
      }
    }
    return props.businessForm;
  });

  const openDrawerEv = () => {
    jsonFormat.value = JSON.stringify(props.modelValue || {}, null, '  ');
    drawer.value = !drawer.value;
  };

  const copyJson = async () => {
    if (!jsonFormat.value) {
      return ElMessage.warning(bt('bpm.k0589'));
    }
    let json: any = jsonFormat.value;
    try {
      json = typeof jsonFormat.value === 'string' ? JSON.parse(jsonFormat.value) : jsonFormat.value;
    } catch {
      // 保留原始文本复制
    }
    copyText(JSON.stringify(json));
  };

  const sureImportJson = () => {
    ElMessageBox.confirm(bt('bpm.k1003'), bt('bpm.k0700'), {
      callback: (action) => {
        if (action === 'confirm') {
          try {
            const parsed = typeof jsonFormat.value === 'string' ? JSON.parse(jsonFormat.value || '{}') : jsonFormat.value;
            emit('update:modelValue', parsed);
            drawer.value = false;
          } catch {
            ElMessage.error(bt('bpm.k0023'));
          }
        }
      },
    }).catch(() => {});
  };
</script>

<style lang="scss">
  .process-design-shell {
    display: flex;
    flex-direction: column;
    flex: 1;
    min-height: 0;
    height: 100%;
    overflow: hidden;
    padding: 8px 14px 0;
    box-sizing: border-box;

    > .sc-workflow-design {
      flex: 1;
      min-height: 0;
      overflow: auto;
    }
  }
</style>
