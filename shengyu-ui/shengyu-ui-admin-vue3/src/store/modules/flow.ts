/*
 * @Description: 
 * @Author: 
 * @Date: 2025-09-17 09:37:04
 */
import { defineStore } from 'pinia';

const initialState = () => {
  return {
    processType: '', // child: 子流程，main: 主流程 business: 业务流程，model：流程模型
    storeInfoName: '',
    processId: '',
    processKey: '', // 唯一标识
    processName: '', // 流程定义名称
    processIcon: 'approval', // 流程图标
    categoryId: '', // 流程组分类ID
    remark: '', // 备注说明
    createTime: '', // 创建时间
    useScope: 0, // 使用范围 0，全员 1，指定人员（业务关联） 2，均不可提交
    formId: undefined, //业务审批 表单Id
    processPermissionList: [], // 流程定义权限
    cacheSwitch: false, // 缓存开关
    modelContent: '', // 流程模型定义JSON内容
    processForm: '{}', // 流程定义表单
    businessForm: {},
    oaFlowTodo: {//流程待办流转
      allowOaMessage: false,
      oaMessageTemplate: '',
    },
    oaTodoMessage: {//流程待办
      allowOaMessage: false,
      oaMessageTitle: '',
      oaMessageTemplate: '',
      oaCode: ''
    },
    oaRejectMessage: {//流程拒绝
      allowOaMessage: false,
      oaMessageTitle: '',
      oaMessageTemplate: '',
      oaCode: ''
    },
    oaArchiveMessage: {//流程归档
      allowOaMessage: false,
      oaMessageTitle: '',
      oaMessageTemplate: '',
      oaCode: ''
    },
    oaCcMessage: {//流程抄送
      allowOaMessage: false,
      oaMessageTitle: '',
      oaMessageTemplate: '',
     
      oaCode: ''
    },
    oaTransferMessage: {//流程转办
      allowOaMessage: false,
      oaMessageTitle: '',
      oaMessageTemplate: '',
  
      oaCode: ''
    },
    processSetting: {
      allowRevocation: true, // 允许撤销审批中的申请
      allowRevocationDay: true, // 允许撤销指定天内通过的审批
      allowUpdateDay: true, // 允许修改指定天内通过的审批
      allowDelegate: true, // 允许代他人提交
      allowBatchOperate: true, // 允许审批人批量处理
      secondOperatePrompt: true, // 开启秒批提示
      repeatOperateSkip: 3, // 重复审批跳过（3-不自动同意）
      appId: '',
      oaAppId: '',
      oaSysCode: '',
      oaMessageFlow: {
        
      }
    }, //流程定义配置
  };
};
// 审核条目
export const useFlowStore = defineStore({
  id: 'flow',
  state: initialState,
  getters: {
   
  },
  actions: {
    initState(title: string) {
      console.log('init materialInfoStore');
      this.storeInfoName = title || '流程审核';
    },
    // 数据重置
    reset() {
      Object.assign(this, initialState());
    },
    // 表单信息
    setProcessForm(value: any) {
      this.processForm = value;
    },
    // 流程设计
    setModelContent(value: any) {
      this.modelContent = value;
    },
    // 流程设置
    setProcessSetting(value: any) {
      this.processSetting = value;
    },
    setProcessType(value: string) {
      this.processType = value;
    },
    setMessage(oaMessageFlow:any) {
      console.log('oaMessageFlow1111',oaMessageFlow);
      if(!oaMessageFlow) {
        return
      }
      this.processSetting.appId = oaMessageFlow.appId
      this.processSetting.oaAppId = oaMessageFlow.oaAppId
      this.processSetting.oaSysCode = oaMessageFlow.oaSysCode
      this.processSetting.oaPcRoute = oaMessageFlow.oaPcRoute
      this.processSetting.oaMobileRoute = oaMessageFlow.oaMobileRoute

      this.oaFlowTodo = oaMessageFlow.oaFlowTodo
      this.oaTodoMessage = oaMessageFlow.oaTodoMessage
      this.oaRejectMessage = oaMessageFlow.oaRejectMessage
      this.oaArchiveMessage = oaMessageFlow.oaArchiveMessage
      this.oaCcMessage = oaMessageFlow.oaCcMessage
      this.oaTransferMessage = oaMessageFlow.oaTransferMessage
    },
    ensureDataStructure() {
      const defaultOaMessageFlow = {
        oaFlowTodo: {
          allowOaMessage: false,
          oaMessageTemplate: '',
        },
        oaTodoMessage: {
          allowOaMessage: false,
          oaMessageTitle: '',
          oaMessageTemplate: '',
          oaCode: ''
        },
        oaRejectMessage: {
          allowOaMessage: false,
          oaMessageTitle: '',
          oaMessageTemplate: '',
          oaCode: ''
        },
        oaArchiveMessage: {
          allowOaMessage: false,
          oaMessageTitle: '',
          oaMessageTemplate: '',
          oaCode: ''
        },
        oaCcMessage: {
          allowOaMessage: false,
          oaMessageTitle: '',
          oaMessageTemplate: '',
          oaCode: ''
        },
        oaTransferMessage: {
          allowOaMessage: false,
          oaMessageTitle: '',
          oaMessageTemplate: '',
          oaCode: ''
        }
      };
      
      if (!this.processSetting) {
        this.processSetting = initialState().processSetting;
      }
      if (!this.processSetting.oaMessageFlow) {
        this.processSetting.oaMessageFlow = Object.assign({}, defaultOaMessageFlow);
      } else {
        this.processSetting.oaMessageFlow = Object.assign({}, defaultOaMessageFlow, this.processSetting.oaMessageFlow);
      }
    }
  },
  persist: {
    key: 'flow-store',
    afterRestore: (context) => {
      context.store.ensureDataStructure();
    }
  }
});

export default useFlowStore;
