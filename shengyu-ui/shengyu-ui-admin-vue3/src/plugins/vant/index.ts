import type { App } from 'vue'
import Vant from 'vant'
import 'vant/lib/index.css'

export const setupVant = (app: App<Element>) => {
  app.use(Vant)
}
