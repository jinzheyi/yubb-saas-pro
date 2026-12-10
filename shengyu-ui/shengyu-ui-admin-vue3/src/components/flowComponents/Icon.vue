<template>
	<el-icon v-if="mappedComponent" :color="color || undefined" class="le-icon">
		<component :is="mappedComponent" />
	</el-icon>
	<svg v-else class="le-icon" aria-hidden="true">
		<use :xlink:href="`#${iconClass}`" :fill="color" />
	</svg>
</template>

<script lang="ts" setup name="LeIcon">
import { computed, type Component } from 'vue'
import {
	Refresh,
	FullScreen,
	Aim,
	Setting,
	Edit,
	EditPen,
	Delete,
	Unlock,
	Connection,
	CopyDocument,
	CircleClose,
	QuestionFilled,
	Operation,
	Bell,
	Promotion,
	Notification,
	Collection,
	CircleCheck
} from '@element-plus/icons-vue'
defineOptions({ name: 'LeIcon' })
const props = defineProps({
	iconClass: {
		type: String,
		required: true
	},
	color: {
		type: String,
		default: ''
	}
})

const leIconMap: Record<string, Component> = {
	'le-refresh': Refresh,
	'le-fangda': FullScreen,
	'le-fangda1': FullScreen,
	'le-suoxiao': Aim,
	'le-suoxiao1': Aim,
	'le-hide_column': Setting,
	'le-setting': Setting,
	'le-text-size': Edit,
	'le-question': QuestionFilled,
	'icon-processInfo-mage--edit': EditPen,
	'icon-processInfo-iconoir--trash': Delete,
	'icon-processInfo-heroicons--lock-open': Unlock,
	'icon-processInfo-hugeicons--git-merge': Connection,
	'icon-processInfo-lucide--copy': CopyDocument,
	'icon-processInfo-solar--forbidden-circle-broken': CircleClose,
	'icon-processInfo-lingdang': Bell,
	'icon-processInfo-tuiguangzhong': Promotion,
	'icon-processInfo-horn': Notification,
	'icon-processInfo-lingqu': Collection,
	'icon-processInfo-wanjie': CircleCheck
}

const mappedComponent = computed(() => {
	if (!props.iconClass) return null
	if (leIconMap[props.iconClass]) {
		return leIconMap[props.iconClass]
	}
	if (props.iconClass.startsWith('le-')) {
		return Operation
	}
	return null
})
</script>
