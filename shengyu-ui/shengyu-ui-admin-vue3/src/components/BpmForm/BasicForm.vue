<template>
  <el-form
    ref="elFormRef"
    :model="formModel"
    :rules="rules"
    :label-width="(formProps.labelWidth || 120) + 'px'"
  >
    <el-form-item
      v-for="item in schemas"
      :key="item.field"
      :label="item.label"
      :prop="item.field"
    >
      <el-select
        v-if="item.component === 'Select' || item.component === 'JSelectUserByDept'"
        v-model="formModel[item.field]"
        clearable
        filterable
        :disabled="!!getCompProps(item).disabled"
        style="width: 100%"
        :placeholder="getCompProps(item).placeholder || '请选择' + item.label"
      >
        <el-option
          v-for="opt in getFieldOptions(item)"
          :key="opt.value"
          :label="opt.label"
          :value="opt.value"
        />
      </el-select>

      <el-radio-group
        v-else-if="item.component === 'RadioGroup'"
        v-model="formModel[item.field]"
        :disabled="!!getCompProps(item).disabled"
      >
        <el-radio
          v-for="opt in getFieldOptions(item)"
          :key="opt.value"
          :label="opt.value"
        >
          {{ opt.label }}
        </el-radio>
      </el-radio-group>

      <el-date-picker
        v-else-if="item.component === 'DatePicker'"
        v-model="formModel[item.field]"
        type="datetime"
        value-format="YYYY-MM-DD HH:mm:ss"
        :disabled="!!getCompProps(item).disabled"
        style="width: 100%"
        :placeholder="getCompProps(item).placeholder || '请选择' + item.label"
      />

      <el-switch
        v-else-if="item.component === 'Switch'"
        v-model="formModel[item.field]"
        :disabled="!!getCompProps(item).disabled"
        :active-value="1"
        :inactive-value="0"
      />

      <el-input-number
        v-else-if="item.component === 'InputNumber'"
        v-model="formModel[item.field]"
        :disabled="!!getCompProps(item).disabled"
        style="width: 100%"
      />

      <el-input
        v-else
        v-model="formModel[item.field]"
        :disabled="!!getCompProps(item).disabled"
        :type="item.component === 'InputTextArea' ? 'textarea' : 'text'"
        :placeholder="getCompProps(item).placeholder || '请输入' + item.label"
      />
    </el-form-item>
  </el-form>
</template>

<script lang="ts" setup>
import { computed, onMounted, reactive, ref } from 'vue'
import userApi from '@/api/bpm/system/user'

const emit = defineEmits(['register'])

const elFormRef = ref<any>(null)
const formProps = ref<Record<string, any>>({})
const formModel = reactive<Record<string, any>>({})
const userOptions = ref<Array<{ label: string; value: any }>>([])

const schemas = computed(() =>
  (formProps.value.schemas || []).filter((s: any) => {
    if (typeof s.show === 'function') {
      return s.show({ values: formModel, model: formModel, field: s.field }) !== false
    }
    return s.show !== false
  })
)

const rules = computed(() => {
  const map: Record<string, any[]> = {}
  for (const s of schemas.value) {
    const fieldRules: any[] = []
    if (s.required) {
      fieldRules.push({ required: true, message: `请填写${s.label}`, trigger: 'change' })
    }
    if (Array.isArray(s.rules)) {
      fieldRules.push(...s.rules)
    } else if (s.rules && typeof s.rules === 'object') {
      fieldRules.push(s.rules)
    }
    if (fieldRules.length > 0) {
      map[s.field] = fieldRules
    }
  }
  return map
})

function getCompProps(item: any) {
  if (typeof item.componentProps === 'function') {
    return item.componentProps({ formModel }) || {}
  }
  return item.componentProps || {}
}

function getFieldOptions(item: any) {
  const compProps = getCompProps(item)
  if (Array.isArray(compProps.options)) return compProps.options
  if (item.component === 'JSelectUserByDept') return userOptions.value
  return []
}

async function ensureUserOptions() {
  if (userOptions.value.length > 0) return
  try {
    const res: any = await userApi.userPageApi({ page: 1, pageSize: 100 })
    userOptions.value = (res?.records || []).map((u: any) => ({
      label: u.realName || u.nickname || u.username,
      value: String(u.id)
    }))
  } catch {
    userOptions.value = []
  }
}

const instance = {
  setProps(props: Record<string, any>) {
    formProps.value = { ...formProps.value, ...props }
    for (const s of props.schemas || []) {
      if (s.defaultValue !== undefined && formModel[s.field] === undefined) {
        formModel[s.field] = s.defaultValue
      }
    }
    if ((props.schemas || []).some((s: any) => s.component === 'JSelectUserByDept')) {
      ensureUserOptions()
    }
  },
  resetFields() {
    Object.keys(formModel).forEach((k) => {
      delete formModel[k]
    })
    for (const s of formProps.value.schemas || []) {
      if (s.defaultValue !== undefined) {
        formModel[s.field] = s.defaultValue
      }
    }
    elFormRef.value?.clearValidate?.()
  },
  setFieldsValue(values: Record<string, any>) {
    Object.assign(formModel, values || {})
  },
  async validate() {
    if (elFormRef.value?.validate) {
      await elFormRef.value.validate()
    }
    return { ...formModel }
  },
  getFieldsValue() {
    return { ...formModel }
  },
  clearValidate() {
    elFormRef.value?.clearValidate?.()
  }
}

onMounted(() => {
  emit('register', instance)
})
</script>
