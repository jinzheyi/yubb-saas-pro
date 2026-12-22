<template>
  <Dialog v-model="dialogVisible" :title="`租户登录页低代码装修与安全策略 - ${tenantName}`" width="1180px">
    <div v-loading="loading" class="grid grid-cols-1 lg:grid-cols-12 gap-20px">
      <!-- 左侧：低代码配置面板 -->
      <div class="lg:col-span-6">
        <el-tabs v-model="activeTab">
          <el-tab-pane label="安全与登录策略" name="security">
            <el-form :model="formData" label-width="175px" size="default">
              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    启用租户独立覆写
                    <el-tooltip
                      content="开启后，该租户将使用以下独立的安全策略与登录页风格；关闭则继承平台全局「租户默认登录配置」。"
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
                    图形滑动验证码
                    <el-tooltip
                      content="仅控制当前租户 Web 登录时是否要求图形滑动验证码，完全独立于平台端（platform_config），互不影响。"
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
                    第一主登录方式
                    <el-tooltip
                      content="租户打开登录页时默认高亮的首屏登录Tab（email 邮箱账号密码 / mobile 手机短信验证码）。"
                      placement="top"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-radio-group v-model="formData.primaryLoginMode" :disabled="!formData.overrideGlobal">
                  <el-radio value="email">邮箱密码</el-radio>
                  <el-radio value="mobile">短信验证码</el-radio>
                </el-radio-group>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    登录入口开关
                    <el-tooltip
                      content="可按客户要求精细控制允许展示的登录入口：账号密码、手机短信、钰信 App 扫码、三方 OAuth 登录。"
                      placement="top"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <div class="flex flex-wrap gap-12px">
                  <el-checkbox v-model="formData.enableEmailLogin" :disabled="!formData.overrideGlobal">邮箱密码</el-checkbox>
                  <el-checkbox v-model="formData.enableSmsLogin" :disabled="!formData.overrideGlobal">短信登录</el-checkbox>
                  <el-checkbox v-model="formData.enableQrLogin" :disabled="!formData.overrideGlobal">App 扫码</el-checkbox>
                  <el-checkbox v-model="formData.enableSocialLogin" :disabled="!formData.overrideGlobal">三方登录</el-checkbox>
                </div>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    找回密码通道
                    <el-tooltip
                      content="租户员工自助找回密码时使用的验证码渠道：email（邮箱验证码，零成本）或 mobile（短信验证码）。"
                      placement="top"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-radio-group v-model="formData.resetPasswordMode" :disabled="!formData.overrideGlobal">
                  <el-radio value="email">邮箱验证码</el-radio>
                  <el-radio value="mobile">短信验证码</el-radio>
                </el-radio-group>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    自助注册通道
                    <el-tooltip
                      content="员工或新用户在该租户登录页自助注册时使用的验证通道。"
                      placement="top"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-radio-group v-model="formData.registerMode" :disabled="!formData.overrideGlobal">
                  <el-radio value="email">邮箱验证码</el-radio>
                  <el-radio value="mobile">短信验证码</el-radio>
                </el-radio-group>
              </el-form-item>
            </el-form>
          </el-tab-pane>

          <el-tab-pane label="低代码风格装修" name="style">
            <el-alert
              v-if="!formData.overrideGlobal"
              type="info"
              :closable="false"
              show-icon
              class="mb-12px"
            >
              <template #title>
                当前未开启「启用租户独立覆写」，风格配置处于只读状态。
                <el-button link type="primary" @click="enableCustomStyleNow">一键开启独立装修</el-button>
              </template>
            </el-alert>
            <el-form :model="formData" label-width="155px" size="default">
              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    启用白标风格
                    <el-tooltip
                      content="开启后，访客通过该租户绑定域名（或携带 ?tenantId= 预览链接）访问时，将呈现下方低代码设计的专属品牌登录页。"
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
                    页面布局模板
                    <el-tooltip
                      content="经典左右分栏：左侧品牌展示 + 右侧表单；居中毛玻璃：全屏背景图 + 半透明磨砂卡片；极简深色科技：深邃渐变 + 高对比卡片。"
                      placement="top"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-radio-group v-model="formData.layoutStyle" :disabled="!formData.overrideGlobal || !formData.customStyleEnable">
                  <el-radio-button value="classic-split">经典左右分栏</el-radio-button>
                  <el-radio-button value="centered-glass">居中毛玻璃</el-radio-button>
                  <el-radio-button value="minimal-tech">极简深色科技</el-radio-button>
                </el-radio-group>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    系统显示名称
                    <el-tooltip content="显示在登录页左上角及浏览器标签上的品牌名称（留空则显示租户名）。" placement="top">
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-input v-model="formData.systemTitle" placeholder="例如：XX 集团数字化工作台" clearable :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    企业 Logo
                    <el-tooltip content="支持直接上传图片或粘贴透明背景 PNG/SVG URL，建议尺寸 128×128。" placement="top">
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <div class="w-full space-y-6px">
                  <el-input v-model="formData.logoUrl" placeholder="图片 URL 或点击下方上传" clearable :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                  <UploadImg v-model="formData.logoUrl" height="72px" width="72px" :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                </div>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    登录页背景图
                    <el-tooltip content="支持上传高清背景图（建议 1920×1080）或粘贴外链；留空时将使用下方的背景色/渐变方案。" placement="top">
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <div class="w-full space-y-6px">
                  <el-input v-model="formData.backgroundUrl" placeholder="背景图 URL（留空使用渐变色）" clearable :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                  <UploadImg v-model="formData.backgroundUrl" height="84px" width="160px" :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                </div>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    预设渐变 / 底色
                    <el-tooltip content="未上传背景图时的页面底色，支持十六进制纯色或 CSS linear-gradient 渐变，可一键点击下方预设。" placement="top">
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
                  <el-input v-model="formData.backgroundColor" placeholder="CSS 颜色或渐变" :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
                </div>
              </el-form-item>

              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    主题主色
                    <el-tooltip content="登录按钮、链接与焦点框的主色调，动态写入 --el-color-primary。" placement="top">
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
                    卡片透明度 / 模糊
                    <el-tooltip content="居中毛玻璃或科技卡片模式下，调节表单卡片的不透明度（50%~100%）与 backdrop-filter 磨砂模糊度（0~24px）。" placement="top">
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

              <el-form-item label="主欢迎语">
                <el-input v-model="formData.welcomeTitle" placeholder="例如：欢迎登录数字协同门户" clearable :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
              </el-form-item>

              <el-form-item label="欢迎副标题">
                <el-input v-model="formData.welcomeSubtitle" placeholder="例如：安全、高效、全链路可控的企业工作台" clearable :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
              </el-form-item>

              <el-form-item label="页脚版权/备案">
                <el-input v-model="formData.footerText" placeholder="例如：© 2026 XX科技有限公司 · 沪ICP备xxxxxxx号" clearable :disabled="!formData.overrideGlobal || !formData.customStyleEnable" />
              </el-form-item>
            </el-form>
          </el-tab-pane>

          <el-tab-pane label="自定义域名与注意点" name="domain-guide">
            <el-form label-width="115px" size="default" class="mb-12px">
              <el-form-item>
                <template #label>
                  <span class="inline-flex items-center gap-4px">
                    绑定域名
                    <el-tooltip
                      content="填写纯域名即可（如 oa.customer.com），不要带 https:// 或结尾斜杠；留空表示解绑。保存后将同步更新租户主表中的绑定域名。"
                      placement="right"
                    >
                      <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
                    </el-tooltip>
                  </span>
                </template>
                <el-input
                  v-model="tenantWebsite"
                  placeholder="请输入纯域名，例如 oa.customer.com（留空则仅通过 ?tenantId= 预览）"
                  clearable
                />
                <div v-if="normalizedWebsitePreview" class="text-12px text-gray-500 mt-4px">
                  保存后将生效域名：<el-tag size="small" type="success">{{ normalizedWebsitePreview }}</el-tag>
                </div>
              </el-form-item>
            </el-form>
            <el-alert type="warning" :closable="false" show-icon class="mb-12px">
              <template #title>客户使用独立白标域名访问前，务必核对以下 5 项配置</template>
            </el-alert>
            <ol class="text-13px leading-7 pl-18px space-y-6px text-gray-700 dark:text-gray-300">
              <li>
                <strong>填写规范（纯主机名）</strong>：上方「绑定域名」（或「租户编辑 → 绑定域名」）中只填纯域名（如 <code>oa.customer.com</code>），<strong>不要带 <code>https://</code>、结尾斜杠或端口号</strong>（后端已做自动清洗与唯一性校验）。
              </li>
              <li>
                <strong>DNS CNAME 解析</strong>：让客户将自己的独立域名 <code>oa.customer.com</code> 做 <strong>CNAME</strong> 指向你的前端托管入口（如 <code>saas.shengyukj.top</code> 或 Cloudflare Pages / Nginx 网关），并同时在 Cloudflare Pages 或宿主机 Nginx 绑定该自定义域名及申请 <strong>HTTPS 证书</strong>。
              </li>
              <li>
                <strong>API 跨域与 Nginx 透传</strong>：租户前端通过 <code>VITE_BASE_URL</code> 请求统一后端 <code>apisaas.shengyukj.top</code>，如新增客户独立域名且后端未放行通配 CORS，请在 Nginx / Spring Security CORS 白名单允许对应 Origin。
              </li>
              <li>
                <strong>共享域名防串号</strong>：不要把公共入口 <code>saas.shengyukj.top</code> 绑定给某一个商业租户，否则所有打开公共演示域名的人都会命中该租户的专属皮肤和验证码设置。
              </li>
              <li>
                <strong>免域名实时预览</strong>：尚未解析域名时，可直接点击右侧下方「新窗口预览」，通过 <code>?tenantId={{ tenantId }}</code> 参数直接预览该租户的登录页效果与独立验证码策略。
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
              新窗口预览 ↗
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
              <div class="text-16px font-bold text-gray-800 mb-14px text-center">账号登录</div>
              <div class="space-y-10px">
                <div class="h-30px rounded-4px border border-gray-200 px-10px flex items-center text-12px text-gray-400">邮箱 / 账号</div>
                <div class="h-30px rounded-4px border border-gray-200 px-10px flex items-center text-12px text-gray-400">密码</div>
                <div
                  class="h-32px rounded-4px flex items-center justify-center text-white text-13px font-bold"
                  :style="{ backgroundColor: effectivePrimary }"
                >
                  登 录
                </div>
                <div class="flex justify-between text-11px text-gray-500 pt-4px">
                  <span v-if="formData.enableSmsLogin">手机登录</span>
                  <span v-if="formData.enableQrLogin">扫码登录</span>
                  <span v-if="formData.enableSocialLogin">三方登录</span>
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
                    邮箱 / 账号
                  </div>
                  <div class="h-30px rounded-6px border px-10px flex items-center text-12px" :class="formData.layoutStyle === 'minimal-tech' ? 'border-white/20 text-gray-300 bg-white/5' : 'border-gray-200 text-gray-400 bg-white/80'">
                    密码
                  </div>
                  <div
                    class="h-32px rounded-6px flex items-center justify-center text-white text-13px font-bold"
                    :style="{ backgroundColor: effectivePrimary }"
                  >
                    登 录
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
      <el-button @click="resetDefault">恢复默认</el-button>
      <el-button @click="dialogVisible = false">取 消</el-button>
      <el-button type="primary" :loading="saving" @click="submitForm">保存并实时生效</el-button>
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
