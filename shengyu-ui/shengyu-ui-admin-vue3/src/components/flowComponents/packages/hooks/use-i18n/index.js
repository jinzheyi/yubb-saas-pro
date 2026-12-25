import { computed, inject } from 'vue';
import locale from '@/components/flowComponents/packages/formEditor/locale';
import utils from '@/components/flowComponents/packages/utils';
import { useLocaleStoreWithOut } from '@/store/modules/locale';

export const useI18n = (props) => {
  const ER = inject('Everright', { props });
  const localeStore = useLocaleStoreWithOut();
  const lang = computed(() => {
    const appLang = localeStore.getCurrentLocale?.lang;
    if (appLang) {
      return appLang === 'en' ? 'en' : 'zh-cn';
    }
    return ER?.props?.lang || 'zh-cn';
  });
  return {
    lang,
    t(path, options) {
      return utils.transferData(lang.value, path, locale, options);
    },
  };
};
