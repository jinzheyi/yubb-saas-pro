import { defineStore } from 'pinia'
import { store } from '@/store'
import { useCache } from '@/hooks/web/useCache'

const { wsCache } = useCache()
const LOCK_INFO_KEY = 'PLATFORM_LOCK_INFO'

interface lockInfo {
  isLock?: boolean
  password?: string
}

interface LockState {
  lockInfo: lockInfo
}

export const useLockStore = defineStore('lock', {
  state: (): LockState => {
    return {
      lockInfo: wsCache.get(LOCK_INFO_KEY) || {}
    }
  },
  getters: {
    getLockInfo(): lockInfo {
      return this.lockInfo
    }
  },
  actions: {
    setLockInfo(lockInfo: lockInfo) {
      this.lockInfo = lockInfo
      wsCache.set(LOCK_INFO_KEY, lockInfo)
    },
    resetLockInfo() {
      this.lockInfo = {}
      wsCache.delete(LOCK_INFO_KEY)
    },
    unLock(password: string) {
      if (this.lockInfo?.password === password) {
        this.resetLockInfo()
        return true
      } else {
        return false
      }
    }
  }
})

export const useLockStoreWithOut = () => {
  return useLockStore(store)
}
