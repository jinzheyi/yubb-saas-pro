<template>
  <div class="vertical-step-container">
    <div class="title">
      <div class="title-time"> 累积流转时长: {{ totalDuration }}</div>
      <div class="title-content"> {{ title }}</div>
    </div>
    <div v-for="(step, index) in approvalSteps" :key="index" class="step-item" :class="{ 'last-item': index === approvalSteps.length - 1 }">
      <!-- 左侧时间 -->
      <div class="time-column">
        <div class="time">{{ step.time }}</div>
      </div>

      <!-- 中间步骤线和点 -->
      <div class="step-indicator">
        <div class="step-dot"></div>
        <!-- :class="getStatusClass(step.status)" -->
        <div class="step-line" v-if="index !== approvalSteps.length - 1"></div>
        <!-- :class="getLineClass(step.status)" -->
      </div>

      <!-- 右侧内容 -->
      <div class="content-column">
        <!-- 使用作用域插槽，允许自定义step内容 -->
        <slot name="step-content" :step="step" :index="index" :shouldCustomize="false">
          <!-- 默认内容 -->
          <div class="step-title" v-if="step.type == 2">
            {{'系统自动' + step.cc}}
          </div>
          <div class="step-title" v-else>
            {{ step.title == '结束'  ? step.title + ' ' + step.subtitle : step.title ? step.title + ': ' + step.subtitle + ' ' + step.cc : step.subtitle + ' ' + step.cc }}
          </div>
          <div class="step-subtitle">{{ step.title == '结束' ? '' : '审批结果:' }} {{ step.deleteReason }}</div>
          <div class="step-desc">{{ step.title == '结束' ? '' : '审批意见:' }} {{ step.desc }}</div>
        </slot>
      </div>
    </div>
    <el-button type="primary" class="goProcessDetails" v-if="showGoProcessDetails" @click="goProcessDetails">流程详情</el-button>
  </div>
</template>

<script setup>
  import { defineProps, computed, onMounted, ref } from 'vue';
  import dayjs from 'dayjs';
  import duration from 'dayjs/plugin/duration';
  import { useRouter } from 'vue-router';
  import { flInstance } from '@/api/common/api';
  import { millisecondsToMinutesAndSeconds } from '@/utils';
  import { formatTimestamp } from '@/utils/datetime';
  const TypeMap = {};
  const router = useRouter();

  dayjs.extend(duration);

  const props = defineProps({
    steps: {
      type: Array,
      required: true,
      validator: (value) => {
        return value.every((step) => {
          return 'time' in step && 'title' in step;
        });
      },
      default: () => [
        {
          time: '2023-10-01 09:00',
          title: '提交申请',
          subtitle: '申请人：张三',
          desc: '已提交采购申请',
        },
      ],
    },
    title: {
      type: String,
      default: '审批流程',
    },
    busInstId: {
      type: String,
      default: '',
    },
    showGoProcessDetails: {
      type: Boolean,
      default: true,
    },
  });

  const totalDuration = ref('');

  const approvalSteps = computed(() => {
    return props.steps.map((item) => {
      // 询价这边替换逻辑
      if (item.status && item.status === 'end') {
        return item;
      }
      let cc = '';
      if (item.type == '2' || item.type == '501') {
        item.content.nodeUserList.forEach((e, index) => {
          cc = cc + ' ' + e.name;
        });
        cc = '抄送给:' + cc;
      } else {
        cc = '';
      }
      return {
        time: item.local_timestamp || (typeof item.createTime === 'number' || /^\d{10,}$/.test(String(item.createTime || '')) ? formatTimestamp(Number(item.createTime)) : item.createTime),
        endTime: typeof item.endTime === 'number' || /^\d{10,}$/.test(String(item.endTime || '')) ? formatTimestamp(Number(item.endTime)) : item.endTime,
        title: item.taskName,
        subtitle: item.type == '-1' ? item.content?.nodeUserList?.map(e => e.name) || '' : item.createBy || '',
        desc: item.taskName == '发起人' ? '提交申请' : item.content?.opinion ? item.content.opinion : '',
        deleteReason: TypeMap[item.type],
        cc: cc,
        type: item.type,
      };
    });
  })

  const goProcessDetails = () => {
    if (props.busInstId) {
      router.push({ path: '/approvalDetail', query: { instanceId: props.busInstId } });
    }
  };
  function convertMilliseconds(milliseconds) {
    const totalSeconds = Math.floor(milliseconds / 1000);
    const seconds = totalSeconds % 60;
    const minutes = Math.floor(totalSeconds / 60) % 60;
    const hours = Math.floor(totalSeconds / 3600) % 24;
    const days = Math.floor(totalSeconds / 86400);

    let result = '';

    if (days > 0) {
      result += `${days}天 `;
    }
    if (hours > 0) {
      result += `${hours}小时 `;
    }
    if (minutes > 0) {
      result += `${minutes}分钟 `;
    }
    if (seconds > 0 || result === '') {
      result += `${seconds}秒`;
    }
    return result.trim();
  }
  onMounted(() => {
    if(props.busInstId) {
      flInstance(props.busInstId).then((res) => {
        if (res.duration) {
          totalDuration.value = convertMilliseconds(res.duration);
        }
      });
    }
    console.log(1111,props.steps);
    
    console.log(1111,approvalSteps.value);
    
  });
</script>

<style scoped>
  .vertical-step-container {
    font-family: Arial, sans-serif;
    padding: 10px 0;
    position: relative;
  }

  .title {
    display: flex;
    height: 50px;
  }
  .title-time {
    width: 150px;
    text-align: left;
    height: 30px;
  }
  .title-content {
    margin-left: 40px;
    color: #4899d0;
    border: 1px solid #4899d0;
    height: 30px;
    padding: 5px;
  }
  .step-item {
    display: flex;
    position: relative;
    margin-bottom: 8px;
  }

  .time-column {
    width: 150px;
    text-align: left;
    padding-right: 16px;
  }

  .time {
    color: #666;
    font-size: 12px;
    line-height: 20px;
  }

  .step-indicator {
    display: flex;
    flex-direction: column;
    align-items: center;
    width: 24px;
  }

  .step-dot {
    width: 12px;
    height: 12px;
    border-radius: 50%;
    /* background-color: v-bind('colors.waiting'); */
    background-color: #4899d0;
    border: 2px solid #fff;
    box-sizing: border-box;
    z-index: 1;
  }

  /* .active-dot {
  background-color: v-bind('colors.finished');
  border-color: #e6f7ff;
} */

  /* .processing-dot {
  background-color: v-bind('colors.processing');
  border-color: #fffbe6;
} */

  /* .error-dot {
  background-color: v-bind('colors.error');
  border-color: #fff2f0;
} */

  .step-line {
    flex: 1;
    width: 1px;
    /* background-color: v-bind('colors.waiting'); */
    background-color: #4899d0;
    margin: 4px 0;
  }

  .active-line {
    /* background-color: v-bind('colors.finished'); */
  }

  .processing-line {
    /* background-color: v-bind('colors.processing'); */
  }

  .content-column {
    flex: 1;
    padding-left: 16px;
    padding-bottom: 20px;
  }

  .step-title {
    font-weight: bold;
    font-size: 14px;
    margin-bottom: 4px;
  }

  .step-subtitle {
    color: #666;
    font-size: 14px;
    margin-bottom: 2px;
  }

  .step-desc {
    color: #999;
    font-size: 14px;
  }

  .last-item .step-line {
    display: none;
  }
  .goProcessDetails {
    position: absolute;
    top: 10px;
    right: 50px;
  }
</style>
