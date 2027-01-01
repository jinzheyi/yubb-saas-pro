import '@/plugins/unocss'
import '@/plugins/svgIcon'
import { setupI18n } from '@/plugins/vueI18n'
import { setupStore } from '@/store'
import { setupElementPlus } from '@/plugins/elementPlus'
import { setupVant } from '@/plugins/vant'
import { createSemiTheme } from 'advance-semi-theme/element'
import 'advance-semi-theme/element/styles'
import '@/styles/index.scss'
import VueDOMPurifyHTML from 'vue-dompurify-html'
import { createApp } from 'vue'
import BpmMobileRender from '@/views/bpm/mobile-render/index.vue'

const bootstrapMobileRender = async () => {
  const app = createApp(BpmMobileRender)
  await setupI18n(app)
  setupStore(app)
  setupElementPlus(app)
  setupVant(app)
  createSemiTheme({ app })
  app.use(VueDOMPurifyHTML)
  app.mount('#app')
}

bootstrapMobileRender()
