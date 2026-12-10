import type { App } from 'vue'
import { Icon } from './Icon'
import { registerGlobComp } from '@/components/flowComponents/registerGlobComp'

export const setupGlobCom = (app: App<Element>): void => {
  app.component('Icon', Icon)
  registerGlobComp(app)
}
