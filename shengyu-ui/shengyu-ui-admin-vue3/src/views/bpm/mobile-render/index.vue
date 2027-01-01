<template>
  <div ref="rootRef" class="bpm-mobile-render-root" :class="{ 'is-readonly': isReadOnly }">
    <div v-if="!initialized" class="bpm-mobile-render-loading">
      <el-skeleton :rows="6" animated />
    </div>
    <div v-show="initialized" class="self-Everright-formEditor bpm-mobile-render-body">
      <van-config-provider :theme="isDarkTheme ? 'dark' : 'light'">
        <er-form-preview
          ref="EReditorRef"
          :layout-type="previewLayoutType"
          :is-show-complete-button="false"
          :file-upload-u-r-i="uploadFileApi"
        />
      </van-config-provider>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, nextTick, provide, onMounted, onBeforeUnmount } from 'vue';
import { erFormPreview } from '@/components/flowComponents/packages/formEditor';
import {
  setDataSourceRuntimeContext,
  clearDataSourceRuntimeContext
} from '@/components/flowComponents/packages/hooks/use-options-source';
import { useAppStore } from '@/store/modules/app';
import { useUserStoreWithOut } from '@/store/modules/user';
import { clearDictOptionsCache } from '@/api/bpm/system/dict';
import { clearUserContextCache } from '@/api/bpm/signature';

defineOptions({ name: 'BpmMobileRender' });

const rootRef = ref<HTMLElement | null>(null);
const EReditorRef = ref<any>(null);
const initialized = ref(false);
const isReadOnly = ref(false);
const isDarkTheme = ref(false);
const previewLayoutType = ref<1 | 2>(1);
const approvalRecords = ref<any[]>([]);

// 为节点意见组件 (ApprovalOpinion) 提供同源审批记录上下文
provide('bpmApprovalRecords', approvalRecords);

const defaultUploadFileApi = `${import.meta.env.VITE_BASE_URL || ''}${import.meta.env.VITE_API_URL || '/admin-api'}/infra/file/upload`;
const uploadFileApi = ref(defaultUploadFileApi);

const postToFlutter = (payload: Record<string, any>) => {
  try {
    const bridge = (window as any).BpmFormBridge;
    if (bridge && typeof bridge.postMessage === 'function') {
      bridge.postMessage(JSON.stringify(payload));
    }
  } catch (e) {
    console.warn('[BpmMobileRender] postToFlutter failed', e);
  }
};

const applyTheme = (theme?: string) => {
  const isDark = theme === 'dark';
  isDarkTheme.value = isDark;
  try {
    const appStore = useAppStore();
    appStore.setIsDark(isDark);
  } catch {}
  document.documentElement.classList.toggle('dark', isDark);
};

const applyAuth = (payload: any) => {
  const tenantIdStr = payload?.tenantId != null ? String(payload.tenantId).trim() : '';
  const apiBaseUrl =
    payload?.apiBaseUrl && typeof payload.apiBaseUrl === 'string'
      ? payload.apiBaseUrl.trim().replace(/\/+$/, '')
      : '';
  // 仅写入内存态 __BPM_MOBILE_AUTH__（绝不写入 refreshToken 或污染 localStorage）
  (window as any).__BPM_MOBILE_AUTH__ = {
    apiBaseUrl,
    accessToken: payload?.accessToken ? String(payload.accessToken) : '',
    tenantId: tenantIdStr,
    userId: payload?.userId != null ? String(payload.userId) : ''
  };
  if (payload?.userInfo && typeof payload.userInfo === 'object') {
    try {
      const userStore = useUserStoreWithOut();
      if (userStore) {
        (userStore as any).$patch({ user: payload.userInfo });
      }
    } catch {}
  }
};

const applyFieldPermissions = (structure: any, fieldPermissions: any, readOnly: boolean) => {
  if (!structure || typeof structure !== 'object') return structure;
  const clone = JSON.parse(JSON.stringify(structure));
  const permissionMap = new Map<string, any>();
  if (Array.isArray(fieldPermissions)) {
    fieldPermissions.forEach((item: any) => {
      if (item && item.id != null) {
        permissionMap.set(String(item.id), item);
      }
    });
  } else if (fieldPermissions && typeof fieldPermissions === 'object') {
    Object.entries(fieldPermissions).forEach(([k, v]: [string, any]) => {
      if (v && typeof v === 'object') {
        permissionMap.set(String(v.id ?? k), { id: v.id ?? k, ...v });
      } else {
        permissionMap.set(String(k), { id: k, opera: String(v ?? '1') });
      }
    });
  }
  const hiddenIds = new Set<string>();
  permissionMap.forEach((item, id) => {
    if (String(item.opera) === '2') hiddenIds.add(id);
  });

  const patchField = (field: any) => {
    if (!field || typeof field !== 'object') return true;
    const fid = field.id != null ? String(field.id) : (field.key != null ? String(field.key) : '');
    const matched = fid ? permissionMap.get(fid) : undefined;
    if (readOnly) {
      field.options = field.options || {};
      field.options.disabled = true;
      return !hiddenIds.has(fid);
    }
    if (!matched) return true;
    const opera = String(matched.opera ?? '');
    if (opera === '2') return false;
    field.opera = opera;
    field.options = field.options || {};
    if (opera === '0' || opera === '1') {
      field.options.disabled = opera === '0';
    }
    if (matched.required === true && opera === '1') {
      field.options.required = true;
    }
    return true;
  };

  if (Array.isArray(clone.fields)) {
    clone.fields = clone.fields.filter(patchField).map((field: any) => {
      if (field && Array.isArray(field.columns)) {
        field.columns = field.columns.filter(patchField);
      }
      return field;
    });
  }
  const filterLayoutNodes = (nodes: any[]): any[] =>
    (Array.isArray(nodes) ? nodes : []).filter((node: any) => {
      if (!node || typeof node !== 'object') return true;
      const nid = node.id != null ? String(node.id) : '';
      if (nid && hiddenIds.has(nid)) return false;
      patchField(node);
      ['list', 'rows', 'columns', 'children'].forEach((k) => {
        if (Array.isArray(node[k])) {
          node[k] = filterLayoutNodes(node[k]);
        }
      });
      return true;
    });
  if (Array.isArray(clone.list)) {
    clone.list = filterLayoutNodes(clone.list);
  }
  if (clone.layout && typeof clone.layout === 'object') {
    if (Array.isArray(clone.layout.pc)) {
      clone.layout.pc = filterLayoutNodes(clone.layout.pc);
    }
    if (Array.isArray(clone.layout.mobile)) {
      clone.layout.mobile = filterLayoutNodes(clone.layout.mobile);
    }
  }
  return clone;
};

const normalizeMobileAssetOrigin = (rawUrl: string, apiBaseUrl?: string): string => {
  if (!rawUrl || typeof rawUrl !== 'string' || !apiBaseUrl) return rawUrl;
  const trimmed = rawUrl.trim();
  if (!/^https?:\/\//i.test(trimmed)) return rawUrl;
  try {
    const targetBase = new URL(apiBaseUrl);
    const parsed = new URL(trimmed);
    const host = parsed.hostname.toLowerCase();
    if (host === '127.0.0.1' || host === 'localhost' || host.endsWith('.local')) {
      parsed.protocol = targetBase.protocol;
      parsed.hostname = targetBase.hostname;
      parsed.port = targetBase.port;
      return parsed.toString();
    }
  } catch {}
  return rawUrl;
};

const normalizeMobileFormUrls = (val: any, apiBaseUrl?: string): any => {
  if (!apiBaseUrl || val == null) return val;
  if (typeof val === 'string') return normalizeMobileAssetOrigin(val, apiBaseUrl);
  if (Array.isArray(val)) return val.map((item) => normalizeMobileFormUrls(item, apiBaseUrl));
  if (typeof val === 'object') {
    const out: Record<string, any> = {};
    for (const [k, v] of Object.entries(val)) {
      out[k] = normalizeMobileFormUrls(v, apiBaseUrl);
    }
    return out;
  }
  return val;
};

const normalizeHistoryRecords = (records: any[], apiBaseUrl?: string) => {
  if (!Array.isArray(records)) return [];
  return records.map((rec: any) => {
    const opinion = rec?.opinion ?? rec?.content?.opinion ?? '';
    const rawSigUrl = rec?.signatureUrl ?? rec?.content?.signatureUrl ?? '';
    const signatureUrl = normalizeMobileAssetOrigin(rawSigUrl, apiBaseUrl);
    return {
      nodeName: rec?.nodeName || '',
      createBy: rec?.operatorName || rec?.createBy || '',
      createTime: rec?.operateTime || rec?.createTime || '',
      content: {
        opinion,
        signatureUrl
      }
    };
  });
};

const emitHeight = () => {
  if (!rootRef.value) return;
  const h = Math.ceil(rootRef.value.scrollHeight || rootRef.value.offsetHeight || 0);
  if (h > 0) {
    postToFlutter({ type: 'height', height: h });
  }
};

let resizeObserver: ResizeObserver | null = null;

const init = async (payload: any) => {
  try {
    if (payload?.apiBaseUrl && typeof payload.apiBaseUrl === 'string') {
      const trimmed = payload.apiBaseUrl.trim().replace(/\/+$/, '');
      if (trimmed) {
        uploadFileApi.value = `${trimmed}/infra/file/upload`;
      }
    }
    applyTheme(payload?.theme);
    applyAuth(payload);
    isReadOnly.value = Boolean(payload?.readOnly);

    if (payload?.processInstanceId) {
      setDataSourceRuntimeContext({ processInstanceId: String(payload.processInstanceId) });
    } else {
      clearDataSourceRuntimeContext();
    }

    approvalRecords.value = normalizeHistoryRecords(payload?.historyRecords || [], payload?.apiBaseUrl);

    let rawSchema: any = payload?.formConfigJson;
    if (typeof rawSchema === 'string') {
      try {
        rawSchema = JSON.parse(rawSchema);
      } catch {
        rawSchema = {};
      }
    }
    let formStructure = rawSchema?.formStructure || rawSchema || {};
    if (typeof formStructure === 'string') {
      try {
        formStructure = JSON.parse(formStructure);
      } catch {
        formStructure = {};
      }
    }

    const rawInitialFormData =
      payload?.formData && typeof payload.formData === 'object'
        ? { ...payload.formData }
        : (rawSchema?.formData && typeof rawSchema.formData === 'object' ? { ...rawSchema.formData } : {});
    const initialFormData = normalizeMobileFormUrls(rawInitialFormData, payload?.apiBaseUrl);

    const patchedStructure = applyFieldPermissions(
      formStructure,
      payload?.fieldPermissions || [],
      isReadOnly.value
    );

    // 支持设计器「同步设置电脑和移动端 (isSync)」开关：关闭同步且存在独立移动端布局时切换 layoutType=2
    const isMobileViewport = window.innerWidth < 768;
    const hasCustomMobileLayout =
      patchedStructure?.config?.isSync === false &&
      Array.isArray(patchedStructure?.layout?.mobile) &&
      patchedStructure.layout.mobile.length > 0 &&
      Array.isArray(patchedStructure?.fields);
    previewLayoutType.value = isMobileViewport && hasCustomMobileLayout ? 2 : 1;

    // 发起态为 systemField 自动补全当前用户姓名/部门/岗位，确保 mobile.vue 与提交数据均不缺失
    if (!isReadOnly.value && payload?.userInfo && Array.isArray(patchedStructure?.fields)) {
      const u = payload.userInfo;
      patchedStructure.fields.forEach((f: any) => {
        if (f?.type === 'systemField' && f.key && (initialFormData[f.key] == null || initialFormData[f.key] === '')) {
          const st = String(f.options?.sysType || f.options?.systemType || '').toLowerCase();
          if (st.includes('dept')) initialFormData[f.key] = u.deptName || '';
          else if (st.includes('post')) initialFormData[f.key] = u.postName || '';
          else if (st.includes('mobile')) initialFormData[f.key] = u.mobile || '';
          else if (st.includes('date')) {
            const d = new Date();
            initialFormData[f.key] = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
          } else {
            initialFormData[f.key] = u.nickname || '';
          }
        }
      });
    }

    initialized.value = true;
    await nextTick();
    let retries = 0;
    const applySetData = () => {
      if (EReditorRef.value?.setData) {
        EReditorRef.value.switchPlatform?.(isMobileViewport ? 'mobile' : 'pc');
        EReditorRef.value.setData(patchedStructure, initialFormData);
        requestAnimationFrame(() => emitHeight());
      } else if (retries < 20) {
        retries += 1;
        requestAnimationFrame(applySetData);
      } else {
        postToFlutter({ type: 'initError', message: '表单渲染引擎组件挂载超时' });
      }
    };
    applySetData();
  } catch (e: any) {
    postToFlutter({ type: 'initError', message: e?.message || '表单初始化失败' });
  }
};

const reset = () => {
  initialized.value = false;
  isReadOnly.value = false;
  approvalRecords.value = [];
  clearDataSourceRuntimeContext();
  clearDictOptionsCache();
  clearUserContextCache();
  delete (window as any).__BPM_MOBILE_AUTH__;
  if (EReditorRef.value?.setData) {
    try {
      EReditorRef.value.setData({ fields: [], list: [] }, {});
    } catch {}
  }
};

const validateAndExport = async () => {
  const editor = EReditorRef.value;
  if (!editor) {
    return { valid: false, message: '表单尚未初始化完成' };
  }
  try {
    const formRef = editor.getSelfFormRef?.();
    if (formRef && typeof formRef.validate === 'function') {
      const isVantForm = previewLayoutType.value === 2 || window.innerWidth < 768 || formRef.$el?.classList?.contains('van-form');
      const formValid = await new Promise<boolean>((resolve) => {
        // 兼容 Element Plus (回调模式) 与 Vant4 van-form (无参 Promise 模式)
        if (isVantForm) {
          Promise.resolve(formRef.validate())
            .then(() => resolve(true))
            .catch(() => resolve(false));
        } else {
          formRef.validate((valid: boolean) => resolve(Boolean(valid)));
        }
      });
      if (!formValid) {
        return { valid: false, message: '请检查并完善必填表单项' };
      }
    }
    if (typeof editor.validateLogic === 'function') {
      const logicRes = editor.validateLogic();
      if (logicRes && logicRes.valid === false) {
        return {
          valid: false,
          message: logicRes.messages?.[0] || '表单逻辑校验未通过'
        };
      }
    }
    if (typeof editor.validateEnhance === 'function') {
      const enhanceRes = await editor.validateEnhance();
      if (enhanceRes && enhanceRes.valid === false) {
        return {
          valid: false,
          message: enhanceRes.message || '自定义提交前校验未通过'
        };
      }
    }
    const formData = editor.getData ? editor.getData() : {};
    return { valid: true, formData };
  } catch (e: any) {
    return { valid: false, message: e?.message || '表单校验失败' };
  }
};

const validateAndExportAsync = async (reqId: string) => {
  const res = await validateAndExport();
  postToFlutter({
    type: 'validateResult',
    reqId,
    ...res
  });
};

const exportData = () => {
  try {
    const formData = EReditorRef.value?.getData ? EReditorRef.value.getData() : {};
    return { formData };
  } catch {
    return { formData: {} };
  }
};

let fieldChangeTimer: ReturnType<typeof setTimeout> | null = null;
const scheduleFieldChangeEmit = () => {
  if (!initialized.value || isReadOnly.value) return;
  if (fieldChangeTimer) clearTimeout(fieldChangeTimer);
  fieldChangeTimer = setTimeout(() => {
    try {
      const formData = EReditorRef.value?.getData ? EReditorRef.value.getData() : {};
      postToFlutter({ type: 'fieldChange', formData });
    } catch {}
  }, 180);
};

const handleFocusIn = (e: FocusEvent) => {
  const target = e.target as HTMLElement | null;
  if (!target || typeof target.getBoundingClientRect !== 'function') return;
  if (!target.matches('input, textarea, select, [contenteditable="true"]')) return;
  const rect = target.getBoundingClientRect();
  postToFlutter({
    type: 'inputFocus',
    rectTop: Math.round(rect.top),
    rectBottom: Math.round(rect.bottom),
  });
};

/**
 * 轻量无损刷新内存态认证信息（Flutter 侧 401 刷新 Token 后调用，绝不重置表单或丢失当前用户输入）。
 */
const updateAuth = (authPayload: any) => {
  const prev = (window as any).__BPM_MOBILE_AUTH__ || {};
  (window as any).__BPM_MOBILE_AUTH__ = {
    ...prev,
    ...(authPayload?.apiBaseUrl ? { apiBaseUrl: String(authPayload.apiBaseUrl).trim().replace(/\/+$/, '') } : {}),
    ...(authPayload?.accessToken != null ? { accessToken: String(authPayload.accessToken) } : {}),
    ...(authPayload?.tenantId != null ? { tenantId: String(authPayload.tenantId).trim() } : {}),
    ...(authPayload?.userId != null ? { userId: String(authPayload.userId) } : {}),
  };
};

const pendingDateTimePicks = new Map<string, (val: any) => void>();

const pickDateTimeNative = (payload: {
  mode: string;
  value?: any;
  linkWorkCalendar?: boolean;
  title?: string;
}): Promise<any> => {
  const bridge = (window as any).BpmFormBridge;
  if (!bridge || typeof bridge.postMessage !== 'function') {
    return Promise.resolve(undefined);
  }
  const reqId = `dt_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`;
  return new Promise((resolve) => {
    pendingDateTimePicks.set(reqId, resolve);
    postToFlutter({
      type: 'pickDateTime',
      reqId,
      mode: payload.mode,
      value: payload.value ?? null,
      linkWorkCalendar: payload.linkWorkCalendar !== false,
      title: payload.title || '',
    });
  });
};

const resolveDateTimePick = (reqId: string, result: any) => {
  const resolver = pendingDateTimePicks.get(reqId);
  if (resolver) {
    pendingDateTimePicks.delete(reqId);
    resolver(result);
  }
};

onMounted(() => {
  (window as any).__BPM_PICK_DATETIME__ = pickDateTimeNative;
  (window as any).__BPM_HOST__ = {
    init,
    updateAuth,
    reset,
    setTheme: applyTheme,
    validateAndExport,
    validateAndExportAsync,
    exportData,
    resolveDateTimePick
  };
  if (rootRef.value) {
    if (typeof ResizeObserver !== 'undefined') {
      resizeObserver = new ResizeObserver(() => emitHeight());
      resizeObserver.observe(rootRef.value);
    }
    rootRef.value.addEventListener('input', scheduleFieldChangeEmit, true);
    rootRef.value.addEventListener('change', scheduleFieldChangeEmit, true);
    rootRef.value.addEventListener('focusin', handleFocusIn, true);
  }
  postToFlutter({ type: 'ready' });
});

onBeforeUnmount(() => {
  clearDataSourceRuntimeContext();
  if (fieldChangeTimer) {
    clearTimeout(fieldChangeTimer);
    fieldChangeTimer = null;
  }
  if (rootRef.value) {
    rootRef.value.removeEventListener('input', scheduleFieldChangeEmit, true);
    rootRef.value.removeEventListener('change', scheduleFieldChangeEmit, true);
    rootRef.value.removeEventListener('focusin', handleFocusIn, true);
  }
  if (resizeObserver) {
    resizeObserver.disconnect();
    resizeObserver = null;
  }
  pendingDateTimePicks.clear();
  delete (window as any).__BPM_PICK_DATETIME__;
  delete (window as any).__BPM_HOST__;
  delete (window as any).__BPM_MOBILE_AUTH__;
});
</script>

<style scoped lang="scss">
.bpm-mobile-render-root {
  width: 100%;
  min-height: 120px;
  padding: 4px 2px 12px;
  box-sizing: border-box;
  background: transparent;
}

.bpm-mobile-render-loading {
  padding: 12px;
}

.bpm-mobile-render-body {
  width: 100%;
  overflow-x: hidden;

  :deep(.Everright-formEditor-selectElement) {
    box-shadow: none !important;
  }

  /* 移动端窄屏适配：外层公文表格及内联容器自动堆叠为清晰单列卡片，内部明细表保持横向滚动不挤扁 */
  @media (max-width: 767px) {
    :deep(.Everright-formEditor-InlineLayout > div) {
      flex-direction: column !important;
    }

    :deep(.er-paper-sheet),
    :deep(.Everright-formEditor-TableLayout),
    :deep(.Everright-formEditor-TableLayout table),
    :deep(.Everright-formEditor-TableLayout table > tbody) {
      width: 100% !important;
      min-width: 0 !important;
      display: block !important;
      border: none !important;
    }

    :deep(.Everright-formEditor-TableLayout table > tbody > tr) {
      display: flex !important;
      flex-direction: column !important;
      width: 100% !important;
      border-bottom: 1px solid var(--el-border-color-lighter);
      padding: 6px 0;
    }

    :deep(.Everright-formEditor-TableLayout table > tbody > tr > td) {
      display: block !important;
      width: 100% !important;
      min-width: 0 !important;
      border: none !important;
      padding: 4px 6px !important;
      text-align: left !important;
    }

    :deep(.Everright-formEditor-TableLayout table > tbody > tr > td:empty) {
      display: none !important;
    }

    :deep(.el-table) {
      overflow-x: auto !important;
      -webkit-overflow-scrolling: touch;
    }

    :deep(.el-table__inner-wrapper) {
      min-width: 760px !important;
    }

    :deep(.el-form-item) {
      margin-bottom: 10px !important;
    }
  }
}
</style>
