import { ref } from 'vue'
import BasicForm from './BasicForm.vue'

export { BasicForm }

export function useForm(formProps?: Record<string, any>) {
  const formRef = ref<any>(null)

  function register(instance: any) {
    formRef.value = instance
    if (formProps) {
      instance.setProps(formProps)
    }
  }

  const methods = {
    setProps: (props: Record<string, any>) => formRef.value?.setProps(props),
    resetFields: () => formRef.value?.resetFields(),
    setFieldsValue: (values: Record<string, any>) => formRef.value?.setFieldsValue(values),
    validate: () => formRef.value?.validate() || Promise.resolve({}),
    getFieldsValue: () => formRef.value?.getFieldsValue() || {},
    clearValidate: () => formRef.value?.clearValidate()
  }

  return [register, methods] as const
}
