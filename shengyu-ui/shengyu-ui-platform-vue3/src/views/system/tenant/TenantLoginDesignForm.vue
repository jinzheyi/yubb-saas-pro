<template>
  <Dialog v-model="dialogVisible" :title="`租户登录页低代码装修与安全策略 - ${tenantName}`" width="1180px">
    <div v-loading="loading" class="grid grid-cols-1 lg:grid-cols-12 gap-20px">
      <!-- 左侧：低代码配置面板 -->
      <div class="lg:col-span-6">
        <el-tabs v-model="activeTab">
          <el-tab-pane :label="$t('v.k0238')" name="security">
            <el-form :model="formData" label-width="175px" size="default">
              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0200') }}
                    <el-tooltip
                      :content="$t('v.k0305')"
                      placement="right"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-switch v-model="formData.overrideGlobal" />
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0205') }}
                    <el-tooltip
                      :content="$t('v.k0084')"
                      placement="top"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-switch v-model="formData.captchaEnable" :disabled="!formData.overrideGlobal" />
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0541') }}
                    <el-tooltip
                      :content="$t('v.k0534')"
                      placement="top"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-radio-group v-model="formData.primaryLoginMode" :disabled="!formData.overrideGlobal">
                  <el-radio value="email">{{ $t('v.k0780') }}</el-radio>
                  <el-radio value="mobile">{{ $t('v.k0524') }}</el-radio>
                </el-radio-group>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0507') }}
                    <el-tooltip
                      :content="$t('v.k0178')"
                      placement="top"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <div class="flex flex-wrap gap-12px">
                  <el-checkbox v-model="formData.enableEmailLogin" :disabled="!formData.overrideGlobal">{{ $t('v.k0780') }}</el-checkbox>
                  <el-checkbox v-model="formData.enableSmsLogin" :disabled="!formData.overrideGlobal">{{ $t('v.k0523') }}</el-checkbox>
                  <el-checkbox v-model="formData.enableQrLogin" :disabled="!formData.overrideGlobal">{{ $t('v.k0015') }}</el-checkbox>
                  <el-checkbox v-model="formData.enableSocialLogin" :disabled="!formData.overrideGlobal">{{ $t('v.k0058') }}</el-checkbox>
                </div>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0336') }}
                    <el-tooltip
                      :content="$t('v.k0533')"
                      placement="top"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-radio-group v-model="formData.resetPasswordMode" :disabled="!formData.overrideGlobal">
                  <el-radio value="email">{{ $t('v.k0782') }}</el-radio>
                  <el-radio value="mobile">{{ $t('v.k0524') }}</el-radio>
                </el-radio-group>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0571') }}
                    <el-tooltip
                      :content="$t('v.k0203')"
                      placement="top"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-radio-group v-model="formData.registerMode" :disabled="!formData.overrideGlobal">
                  <el-radio value="email">{{ $t('v.k0782') }}</el-radio>
                  <el-radio value="mobile">{{ $t('v.k0524') }}</el-radio>
                </el-radio-group>
              </el-form-item>
            </el-form>
          </el-tab-pane>

          <el-tab-pane :label="$t('v.k0089')" name="style">
            <el-alert
              v-if="!formData.overrideGlobal"
              type="info"
              :closable="false"
              show-icon
              class="mb-12px"
            >
              <template #title>
                {{ $t('v.k0314') }}
                <el-button link type="primary" @click="enableCustomStyleNow">{{ $t('ui.enableCustomBranding') }}</el-button>
              </template>
            </el-alert>
            <el-form :model="formData" label-width="155px" size="default">
              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0199') }}
                    <el-tooltip
                      :content="$t('v.k0304')"
                      placement="right"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-switch v-model="formData.customStyleEnable" :disabled="!formData.overrideGlobal" />
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0803') }}
                    <el-tooltip
                      :content="$t('v.k0555')"
                      placement="top"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-radio-group v-model="formData.layoutStyle" :disabled="!formData.overrideGlobal || !formData.customStyleEnable">
                  <el-radio-button value="classic-split">{{ $t('v.k0554') }}</el-radio-button>
                  <el-radio-button value="centered-glass">{{ $t('v.k0263') }}</el-radio-button>
                  <el-radio-button value="minimal-tech">{{ $t('v.k0449') }}</el-radio-button>
                </el-radio-group>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0548') }}
                    <el-tooltip :content="$t('v.k0415')" placement="top">
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-input v-model="formData.systemTitle" :placeholder="$t('v.k0099')" clearable :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0086') }}
                    <el-tooltip :content="$t('v.k0377')" placement="top">
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <div class="w-full space-y-6px">
                  <el-input v-model="formData.logoUrl" :placeholder="$t('v.k0206')" clearable :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                  <UploadImg v-model="formData.logoUrl" height="72px" width="72px" :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                </div>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0509') }}
                    <el-tooltip :content="$t('v.k0376')" placement="top">
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <div class="w-full space-y-6px">
                  <el-input v-model="formData.backgroundUrl" :placeholder="$t('v.k0568')" clearable :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                  <UploadImg v-model="formData.backgroundUrl" height="84px" width="160px" :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                </div>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0807') }}
                    <el-tooltip :content="$t('v.k0436')" placement="top">
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <div class="w-full space-y-6px">
                  <div class="flex flex-wrap gap-6px">
                    <el-tag
                      v-for="preset in BG_PRESETS"
                      :key="preset.label"
                      class="cursor-pointer"
                      @click="applyBgPreset(preset.value)"
                    >
                      {{ preset.label }}
                    </el-tag>
                  </div>
                  <el-input v-model="formData.backgroundColor" :placeholder="$t('v.k0017')" :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                </div>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0082') }}
                    <el-tooltip :content="$t('v.k0508')" placement="top">
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <div class="flex items-center gap-10px">
                  <el-color-picker v-model="formData.primaryColor" :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                  <el-input v-model="formData.primaryColor" style="width: 140px" :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                </div>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0161') }}
                    <el-tooltip :content="$t('v.k0264')" placement="top">
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <div class="w-full grid grid-cols-2 gap-12px">
                  <div>
                    <div class="text-12px text-gray-500">透明度：{{ formData.cardOpacity }}%</div>
                    <el-slider v-model="formData.cardOpacity" :min="50" :max="100" :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                  </div>
                  <div>
                    <div class="text-12px text-gray-500">毛玻璃模糊：{{ formData.cardBlur }}px</div>
                    <el-slider v-model="formData.cardBlur" :min="0" :max="24" :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                  </div>
                </div>
              </el-form-item>

              <el-form-item :label="$t('v.k0081')">
                <el-input v-model="formData.welcomeTitle" :placeholder="$t('v.k0102')" clearable :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
              </el-form-item>

              <el-form-item :label="$t('v.k0464')">
                <el-input v-model="formData.welcomeSubtitle" :placeholder="$t('v.k0101')" clearable :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
              </el-form-item>

              <el-form-item :label="$t('v.k0802')">
                <el-input v-model="formData.footerText" :placeholder="$t('v.k0100')" clearable :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
              </el-form-item>
            </el-form>
          </el-tab-pane>

          <el-tab-pane :label="$t('v.k0574')" name="domain-guide">
            <el-form label-width="115px" size="default" class="mb-12px">
              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    {{ $t('v.k0556') }}
                    <el-tooltip
                      :content="$t('v.k0215')"
                      placement="right"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-input
                  v-model="tenantWebsite"
                  :placeholder="$t('v.k0687')"
                  clearable
                />
                <div v-if="normalizedWebsitePreview" class="text-12px text-gray-500 mt-4px">
                  {{ $t('v.k0104') }}<el-tag size="small" type="success">{{ normalizedWebsitePreview }}</el-tag>
                </div>
              </el-form-item>
            </el-form>
            <el-alert type="warning" :closable="false" show-icon class="mb-12px">
              <template #title>{{ $t('v.k0249') }}</template>
            </el-alert>
            <ol class="text-13px leading-7 pl-18px space-y-6px text-gray-700 dark:text-gray-300">
              <li>
                <strong>{{ $t('v.k0216') }}</strong>{{ $t('v.k0816') }} <code>oa.customer.com</code>），<strong>{{ $t('v.k0075') }} <code>https://</code>{{ $t('v.k0054') }}</strong>{{ $t('v.k0813') }}
              </li>
              <li>
                <strong>{{ $t('v.k0019') }}</strong>{{ $t('v.k0820') }} <code>oa.customer.com</code> {{ $t('v.k0113') }} <strong>CNAME</strong> {{ $t('v.k0343') }} <code>saas.shengyukj.top</code> {{ $t('v.k0324') }} <strong>{{ $t('v.k0021') }}</strong>。
              </li>
              <li>
                <strong>{{ $t('v.k0013') }}</strong>{{ $t('v.k0819') }} <code>VITE_BASE_URL</code> {{ $t('v.k0612') }} <code>apisaas.shengyukj.top</code>{{ $t('v.k0815') }}
              </li>
              <li>
                <strong>{{ $t('v.k0131') }}</strong>{{ $t('v.k0817') }} <code>saas.shengyukj.top</code> {{ $t('v.k0558') }}
              </li>
              <li>
                <strong>{{ $t('v.k0118') }}</strong>{{ $t('v.k0818') }} <code>?tenantId={{ tenantId }}</code> {{ $t('v.k0167') }}
              </li>
            </ol>
          </el-tab-pane>
        </el-tabs>
      </div>

      <!-- 右侧：实时所见即所得预览 -->
      <div class="lg:col-span-6 flex flex-col">
        <div class="flex items-center justify-between mb-8px">
          <span class="font-bold text-14px">实时所见即所得预览（{{ previewStyleLabel }}）</span>
          <div class="flex items-center gap-8px">
            <el-tag size="small" :type="formData.captchaEnable ? 'success' : 'info'">
              验证码：{{ formData.overrideGlobal ? (formData.captchaEnable ? '开启' : '关闭') : '继承全局' }}
            </el-tag>
            <el-button size="small" link type="primary" @click="openRealPreview">
              {{ $t('v.k0401') }}
            </el-button>
          </div>
        </div>

        <div class="sy-preview-canvas rounded-12px overflow-hidden border border-gray-200 flex-1 min-h-480px relative flex" :style="previewCanvasStyle">
          <!-- 经典左右分栏预览 -->
          <template v-if="formData.layoutStyle === 'classic-split' || !formData.customStyleEnable">
            <div class="w-1/2 p-20px flex flex-col justify-between text-white relative" :style="leftSplitStyle">
              <div class="flex items-center gap-8px">
                <img v-if="formData.customStyleEnable && formData.logoUrl" :src="formData.logoUrl" class="h-28px w-28px rounded-4px object-contain bg-white/90 p-2px" />
                <div v-else class="h-28px w-28px rounded-6px bg-white/20 flex items-center justify-center font-bold text-12px">SY</div>
                <span class="font-bold text-14px">{{ effectiveTitle }}</span>
              </div>
              <div>
                <div class="text-18px font-bold mb-6px">{{ effectiveWelcome }}</div>
                <div class="text-12px opacity-85 leading-5">{{ effectiveSubtitle }}</div>
              </div>
              <div class="text-11px opacity-70">{{ formData.footerText || '圣钰 SaaS Pro · 多租户协同底座' }}</div>
            </div>
            <div class="w-1/2 bg-white p-24px flex flex-col justify-center">
              <div class="text-16px font-bold text-gray-800 mb-14px text-center">{{ $t('v.k0747') }}</div>
              <div class="space-y-10px">
                <div class="h-30px rounded-4px border border-gray-200 px-10px flex items-center text-12px text-gray-400">{{ $t('v.k0779') }}</div>
                <div class="h-30px rounded-4px border border-gray-200 px-10px flex items-center text-12px text-gray-400">{{ $t('v.k0255') }}</div>
                <div
                  class="h-32px rounded-4px flex items-center justify-center text-white text-13px font-bold"
                  :style="{ backgroundColor: effectivePrimary }"
                >
                  {{ $t('v.k0506') }}
                </div>
                <div class="flex justify-between text-11px text-gray-500 pt-4px">
                  <span v-if="formData.enableSmsLogin">{{ $t('v.k0326') }}</span>
                  <span v-if="formData.enableQrLogin">{{ $t('v.k0332') }}</span>
                  <span v-if="formData.enableSocialLogin">{{ $t('v.k0058') }}</span>
                </div>
              </div>
            </div>
          </template>

          <!-- 居中毛玻璃 / 极简深色科技预览 -->
          <template v-else>
            <div class="w-full h-full flex flex-col items-center justify-between p-24px relative">
              <div class="w-full flex items-center justify-between text-white">
                <div class="flex items-center gap-8px">
                  <img v-if="formData.logoUrl" :src="formData.logoUrl" class="h-28px w-28px rounded-4px object-contain bg-white/90 p-2px" />
                  <span class="font-bold text-14px drop-shadow">{{ effectiveTitle }}</span>
                </div>
                <span class="text-11px opacity-80">{{ effectiveWelcome }}</span>
              </div>

              <div class="w-300px rounded-12px p-22px shadow-xl border" :style="previewCardStyle">
                <div class="text-16px font-bold mb-4px text-center" :class="formData.layoutStyle === 'minimal-tech' ? 'text-white' : 'text-gray-800'">
                  {{ effectiveTitle }}
                </div>
                <div class="text-11px mb-14px text-center" :class="formData.layoutStyle === 'minimal-tech' ? 'text-gray-300' : 'text-gray-500'">
                  {{ effectiveSubtitle }}
                </div>
                <div class="space-y-10px">
                  <div class="h-30px rounded-6px border px-10px flex items-center text-12px" :class="formData.layoutStyle === 'minimal-tech' ? 'border-white/20 text-gray-300 bg-white/5' : 'border-gray-200 text-gray-400 bg-white/80'">
                    {{ $t('v.k0779') }}
                  </div>
                  <div class="h-30px rounded-6px border px-10px flex items-center text-12px" :class="formData.layoutStyle === 'minimal-tech' ? 'border-white/20 text-gray-300 bg-white/5' : 'border-gray-200 text-gray-400 bg-white/80'">
                    {{ $t('v.k0255') }}
                  </div>
                  <div
                    class="h-32px rounded-6px flex items-center justify-center text-white text-13px font-bold"
                    :style="{ backgroundColor: effectivePrimary }"
                  >
                    {{ $t('v.k0506') }}
                  </div>
                </div>
              </div>

              <div class="text-11px text-white/75">{{ formData.footerText || 'Powered by 圣钰 SaaS Pro' }}</div>
            </div>
          </template>
        </div>
      </div>
    </div>

    <template #footer>
      <el-button @click="resetDefault">{{ $t('v.k0321') }}</el-button>
      <el-button @click="dialogVisible = false">{{ $t('v.k0173') }}</el-button>
      <el-button type="primary" :loading="saving" @click="submitForm">{{ $t('v.k0106') }}</el-button>
    </template>
  </Dialog>
</template>

<script lang="ts" setup>
import * as TenantApi from '@/api/system/tenant'
import type { TenantLoginConfigVO } from '@/api/system/tenantLoginConfig'

defineOptions({ name: 'TenantLoginDesignForm' })

const message = useMessage()
const dialogVisible = ref(false)
const loading = ref(false)
const saving = ref(false)
const activeTab = ref('security')
const tenantId = ref<number>(0)
const tenantName = ref('')
const tenantWebsite = ref('')

const BG_PRESETS = [
  { label: '深空靛蓝', value: 'linear-gradient(135deg, #0f172a 0%, #1e293b 48%, #312e81 100%)' },
  { label: '海湾青蓝', value: 'linear-gradient(135deg, #0f2027 0%, #203a43 50%, #2c5364 100%)' },
  { label: '商务科技紫', value: 'linear-gradient(135deg, #1e1b4b 0%, #3730a3 55%, #4f46e5 100%)' },
  { label: '晨曦极简灰', value: 'linear-gradient(135deg, #1f2937 0%, #374151 50%, #4b5563 100%)' }
]

const defaultConfig = (): TenantLoginConfigVO => ({
  overrideGlobal: false,
  captchaEnable: true,
  primaryLoginMode: 'email',
  enableEmailLogin: true,
  enableSmsLogin: false,
  enableQrLogin: true,
  enableSocialLogin: true,
  resetPasswordMode: 'email',
  registerMode: 'email',
  customStyleEnable: false,
  layoutStyle: 'classic-split',
  systemTitle: '',
  logoUrl: '',
  backgroundUrl: '',
  backgroundColor: 'linear-gradient(135deg, #0f172a 0%, #1e293b 48%, #312e81 100%)',
  primaryColor: '#409EFF',
  cardOpacity: 94,
  cardBlur: 14,
  welcomeTitle: '',
  welcomeSubtitle: '',
  footerText: ''
})

const formData = ref<TenantLoginConfigVO>(defaultConfig())

const effectiveTitle = computed(() =>
  (formData.value.customStyleEnable && formData.value.systemTitle) || tenantName.value || '圣钰 SaaS Pro'
)
const effectiveWelcome = computed(() =>
  (formData.value.customStyleEnable && formData.value.welcomeTitle) || '欢迎使用企业协同工作台'
)
const effectiveSubtitle = computed(() =>
  (formData.value.customStyleEnable && formData.value.welcomeSubtitle) || '统一组织架构 · 智能审批 · 安全即时通讯'
)
const effectivePrimary = computed(() =>
  (formData.value.customStyleEnable && formData.value.primaryColor) || '#409EFF'
)

const previewStyleLabel = computed(() => {
  if (!formData.value.customStyleEnable) return '默认系统风格'
  if (formData.value.layoutStyle === 'centered-glass') return '居中毛玻璃'
  if (formData.value.layoutStyle === 'minimal-tech') return '极简深色科技'
  return '经典左右分栏'
})

const bgCss = computed(() => {
  if (formData.value.customStyleEnable && formData.value.backgroundUrl) {
    return {
      backgroundImage: `url(${formData.value.backgroundUrl})`,
      backgroundSize: 'cover',
      backgroundPosition: 'center'
    }
  }
  return {
    background: formData.value.backgroundColor || 'linear-gradient(135deg, #0f172a 0%, #312e81 100%)'
  }
})

const previewCanvasStyle = computed(() => {
  if (formData.value.layoutStyle === 'classic-split' || !formData.value.customStyleEnable) {
    return {}
  }
  return bgCss.value
})

const leftSplitStyle = computed(() => bgCss.value)

const previewCardStyle = computed(() => {
  const alpha = (formData.value.cardOpacity ?? 94) / 100
  const blur = formData.value.cardBlur ?? 14
  if (formData.value.layoutStyle === 'minimal-tech') {
    return {
      backgroundColor: `rgba(15, 23, 42, ${alpha})`,
      backdropFilter: `blur(${blur}px)`,
      borderColor: 'rgba(255, 255, 255, 0.16)'
    }
  }
  return {
    backgroundColor: `rgba(255, 255, 255, ${alpha})`,
    backdropFilter: `blur(${blur}px)`,
    borderColor: 'rgba(255, 255, 255, 0.45)'
  }
})

const applyBgPreset = (val: string) => {
  if (!formData.value.overrideGlobal || !formData.value.customStyleEnable) return
  formData.value.backgroundColor = val
  formData.value.backgroundUrl = ''
}

const enableCustomStyleNow = () => {
  formData.value.overrideGlobal = true
  formData.value.customStyleEnable = true
}

const normalizedWebsitePreview = computed(() => {
  if (!tenantWebsite.value || !tenantWebsite.value.trim()) return ''
  let host = tenantWebsite.value.trim().toLowerCase()
  host = host.replace(/^https?:\/\//, '').split('/')[0].split(':')[0].trim()
  return host
})

const emit = defineEmits(['success'])

const open = async (row: { id: number; name: string; website?: string }) => {
  tenantId.value = row.id
  tenantName.value = row.name
  tenantWebsite.value = row.website || ''
  activeTab.value = 'security'
  dialogVisible.value = true
  loading.value = true
  try {
    const [configRes, tenantRes] = await Promise.all([
      TenantApi.getTenantScopedLoginConfig(row.id),
      TenantApi.getTenant(row.id).catch(() => null)
    ])
    formData.value = { ...defaultConfig(), ...(configRes || {}) }
    if (tenantRes && typeof tenantRes.website === 'string') {
      tenantWebsite.value = tenantRes.website
    }
  } finally {
    loading.value = false
  }
}

const resetDefault = () => {
  formData.value = defaultConfig()
}

const openRealPreview = () => {
  const isLocal = window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
  const fallbackBase = isLocal ? 'http://localhost:5174' : 'https://saas.shengyukj.top'
  const domain = normalizedWebsitePreview.value
  const baseUrl = domain && !domain.includes('127.0.0.1') && !isLocal
    ? `https://${domain}`
    : fallbackBase
  window.open(`${baseUrl.replace(/\/+$/, '')}/login?tenantId=${tenantId.value}&preview=1`, '_blank')
}

const submitForm = async () => {
  saving.value = true
  try {
    await TenantApi.updateTenantScopedLoginConfig(
      tenantId.value,
      formData.value,
      normalizedWebsitePreview.value,
      true
    )
    message.success('租户登录页、绑定域名与安全配置保存成功')
    dialogVisible.value = false
    emit('success')
  } finally {
    saving.value = false
  }
}

defineExpose({ open })
</script>
