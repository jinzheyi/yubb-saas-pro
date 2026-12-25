<script lang="ts" setup>
import { useLocaleStore } from '@/store/modules/locale'
import { useLocale } from '@/hooks/web/useLocale'
import { propTypes } from '@/utils/propTypes'
import { useDesign } from '@/hooks/web/useDesign'

defineOptions({ name: 'LocaleDropdown' })

const { getPrefixCls } = useDesign()
const prefixCls = getPrefixCls('locale-dropdown')

defineProps({
  color: propTypes.string.def('')
})

const localeStore = useLocaleStore()
const langMap = computed(() => localeStore.getLocaleMap)
const currentLang = computed(() => localeStore.getCurrentLocale)

const setLang = async (lang: LocaleType) => {
  if (lang === unref(currentLang).lang) return
  const { changeLocale } = useLocale()
  await changeLocale(lang)
}
</script>

<template>
  <ElDropdown :class="prefixCls" trigger="click" @command="setLang">
    <span class="inline-flex items-center justify-center cursor-pointer outline-none">
      <Icon
        :class="$attrs.class"
        :color="color"
        :size="18"
        class="!p-0"
        icon="ion:language-sharp"
      />
    </span>
    <template #dropdown>
      <ElDropdownMenu>
        <ElDropdownItem
          v-for="item in langMap"
          :key="item.lang"
          :command="item.lang"
          :class="{ 'font-600 text-[var(--el-color-primary)]': currentLang.lang === item.lang }"
        >
          <span class="inline-flex items-center justify-between w-full gap-12px">
            <span>{{ item.name }}</span>
            <Icon v-if="currentLang.lang === item.lang" icon="ep:check" :size="14" />
          </span>
        </ElDropdownItem>
      </ElDropdownMenu>
    </template>
  </ElDropdown>
</template>
