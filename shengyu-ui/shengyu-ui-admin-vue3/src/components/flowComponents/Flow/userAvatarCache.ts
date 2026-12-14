import { ref } from 'vue';
import { getSimpleUserList } from '@/api/system/user';
import { useUserStoreWithOut } from '@/store/modules/user';

const loaded = ref(false);
let pendingPromise: Promise<void> | null = null;
const byId = new Map<string, string>();
const byName = new Map<string, string>();

export function ensureUserAvatarsLoaded(): Promise<void> {
  if (loaded.value) return Promise.resolve();
  if (pendingPromise) return pendingPromise;
  pendingPromise = getSimpleUserList()
    .then((list: any) => {
      if (Array.isArray(list)) {
        list.forEach((u: any) => {
          if (u?.avatar) {
            if (u.id != null) byId.set(String(u.id), u.avatar);
            if (u.nickname) byName.set(String(u.nickname), u.avatar);
            if (u.username) byName.set(String(u.username), u.avatar);
          }
        });
      }
      loaded.value = true;
    })
    .catch(() => {
      loaded.value = true;
    })
    .finally(() => {
      pendingPromise = null;
    });
  return pendingPromise;
}

export function lookupUserAvatar(id?: string | number, name?: string): string {
  // 触发一次加载，loaded.value 会驱动调用方的 computed 自动更新
  void loaded.value;
  const userStore = useUserStoreWithOut();
  const current = userStore.getUser;
  if (current?.avatar) {
    if (id != null && String(id) === String(current.id)) return current.avatar;
    if (name && (name === current.nickname || name === current.username)) return current.avatar;
  }
  if (id != null && byId.has(String(id))) return byId.get(String(id)) || '';
  if (name && byName.has(name)) return byName.get(name) || '';
  return '';
}
