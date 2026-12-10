<template>
  <div class="flex-column-page-wrap pageWrap">
    <!-- 快捷入口 -->
    <el-row :gutter="10">
      <el-col :span="6" :xs="24" class="mb-[10px]">
        <div class="left-item-box box">
          <div class="launch-todo" @click="jumpOtherPage('待审批')">
            <el-row :gutter="5">
              <el-col :span="12" class="mt-icon">
                <div class="flex flex-align-pack-center h-full">
                  <LeIcon icon-class="icon-processInfo-lingdang" />
                </div>
              </el-col>
              <el-col :span="12">
                <div class="flex flex-col items-center">
                  <div class="mt-title text-overflow_ellipsis_line_1">待审批的</div>
                  <div class="mt-value leading-[38px]">{{ countNum }}</div>
                </div>
              </el-col>
            </el-row>
          </div>
        </div>
      </el-col>
      <el-col :span="18" :xs="24" class="mb-[10px]">
        <div class="right-item-box box">
          <el-row>
            <el-col :span="6">
              <div class="app-task" @click="jumpOtherPage('我的申请')">
                <LeIcon class="app-task-icon" icon-class="icon-processInfo-tuiguangzhong" />
                <div class="app-task-title">我申请的</div>
              </div>
            </el-col>
            <el-col :span="6">
              <div class="app-task" @click="jumpOtherPage('我收到的')">
                <!--									<div class="app-task-icon">
									<img style="width: 30px; height: 30px" src="@/assets/icons/processInfo/horn.svg" />
								</div>-->
                <LeIcon class="app-task-icon" icon-class="icon-processInfo-horn" />

                <div class="app-task-title">我收到的</div>
              </div>
            </el-col>
            <el-col :span="6">
              <div class="app-task" @click="jumpOtherPage('认领任务')">
                <LeIcon class="app-task-icon" icon-class="icon-processInfo-lingqu" />

                <div class="app-task-title">认领任务</div>
              </div>
            </el-col>
            <el-col :span="6">
              <div class="app-task" @click="jumpOtherPage('已审批')">
                <LeIcon class="app-task-icon" icon-class="icon-processInfo-wanjie" />

                <div class="app-task-title">已审批的</div>
              </div>
            </el-col>
          </el-row>
        </div>
      </el-col>
    </el-row>

    <!-- 审批列表 -->
    <el-card class="box-card flex-column-page-wrap" shadow="never">
      <el-scrollbar>
        <el-collapse v-model="activeNames" @change="handleChange">
          <el-collapse-item v-for="item in startList" :key="item.categoryId" :title="item.categoryName" :name="item.categoryName">
            <template #title>
              <div class="common_title">
                {{ item.categoryName }}
              </div>
            </template>
            <el-row class="task-item" :gutter="16">
              <el-col v-for="process in item.processList" :key="process.processId" :xs="24" :sm="12" :md="8" :lg="6" :xl="4" class="mb-4">
                <div class="card-in hover:shadow-md transition-all duration-300" @click="testEv(process)">
                  <LeIcon class="flow-icon text-[50px] text-primary mr-2" :icon-class="`${flowIconPrefix}${process.processIcon}`" />
                  <div class="space space-vertical flex-grow overflow-hidden">
                    <div class="space-item">
                      <div class="first-edi font-medium truncate text-[16px]" :title="process.processName">
                        {{ process.processName }}
                      </div>
                    </div>
                    <div class="space-item">
                      <div class="text-sm text-gray-600 truncate" :title="process.processKey">
                        {{ process.processKey }}
                      </div>
                    </div>
                  </div>
                </div>
              </el-col>
            </el-row>
          </el-collapse-item>
        </el-collapse>
      </el-scrollbar>
    </el-card>
    <ItemDrawer v-if="drawerVisible" v-model="drawerVisible" :record="record" />
  </div>
</template>

<script setup name="flow_modal">
  import router from '@/router';
  import { ref, onMounted } from 'vue';
  import ItemDrawer from './ItemDrawer.vue';
  const input = ref('');
  const activeNames = ref(['1']);
  import model from '@/api/bpm/process';
  import { countTaskApi } from '@/api/bpm/processTask';
  import { flowIconPrefix /*, getAssetsFile*/ } from '@/utils/index';
  const startList = ref([]);
  const drawerVisible = ref(false);
  const record = ref({});
  const countNum = ref(0);
  const handleChange = (val) => {
    console.log(val);
  };

  // 列表
  const listEv = async () => {
    try {
      const res = await model.launchProcessListApi();
      startList.value = res || [];
      activeNames.value = startList.value.map((v) => v.categoryName);
    } catch (e) {
      console.error(e);
    }
  };

  // 我的待办数量
  const getCountTask = async () => {
    try {
      const count = await countTaskApi();
      countNum.value = count || 0;
    } catch (e) {
      console.error(e);
    }
  };

  // 跳转页面
  const jumpOtherPage = (item) => {
    const obj = {
      待审批: '/bpm/pending-approval',
      我的申请: '/bpm/my-application',
      我收到的: '/bpm/my-received',
      认领任务: '/bpm/pending-approval',
      已审批: '/bpm/approved',
    };
    router.push(obj[item]);
  };

  const testEv = (process) => {
    record.value = process;
    drawerVisible.value = true;
  };
  onMounted(() => {
    listEv();
    getCountTask();
  });
</script>

<style scoped lang="scss">
  .pageWrap {
    //height: 100%;
    //overflow-x: scroll;
    background: var(--el-bg-color-page);
    .box {
      padding: 15px;
      background: var(--el-bg-color);
    }
  }
  .card-in {
    border-radius: 8px;
    background: var(--component-background);
    display: flex;
    align-items: center;
    padding: 10px;
    cursor: pointer;
    border: 1px solid var(--el-border-color-light);

    &:hover {
      border-color: var(--el-color-primary);
    }

    .flow-icon {
      flex-shrink: 0;
    }

    .space-vertical {
      display: flex;
      flex-direction: column;
    }
  }

  .mt-icon {
    text-align: center;
    line-height: 80px;
    font-size: 42px;
    color: var(--el-color-primary);
  }
  .launch-todo {
    cursor: pointer;
    border-radius: 4px;
    &:hover {
      //background-color: #f5f4f3;
      background-color: var(--el-color-info-light-9);
    }
    .mt-title {
      font-size: 18px;
      padding: 18px 0 0;
    }
    .mt-value {
      font-size: 32px;
      font-weight: 700;
    }
  }
  .app-task {
    cursor: pointer;
    border-radius: 10px;
    text-align: center;
    padding-bottom: 6px;
    //padding: 0 0 6px;
    &:hover {
      //background-color: #f5f4f3;
      //background-color: var(--el-bg-color-overlay);
      background-color: var(--el-color-info-light-9);
    }
    &-icon {
      display: inline-block;
      font-size: 32px;
      color: var(--el-color-primary);
      margin: 11px 0 10px;
    }
    &-title {
      font-size: 16px;
    }
  }

  /*.task-item {
	display: grid;
	grid-template-columns: 1fr 1fr 1fr 1fr 1fr;
}*/
  :deep(.box-card) {
    //margin-bottom: 10px;
    .el-card__body {
      flex: 1;
      overflow-y: auto;
    }
  }
</style>
