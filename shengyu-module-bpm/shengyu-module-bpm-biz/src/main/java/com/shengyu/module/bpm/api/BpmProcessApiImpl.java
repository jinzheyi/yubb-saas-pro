package com.shengyu.module.bpm.api;

import cn.hutool.core.bean.BeanUtil;
import com.shengyu.module.bpm.api.model.dto.ApiProcessInfoDTO;
import com.shengyu.module.bpm.api.model.dto.ApiProcessListDTO;
import com.shengyu.module.bpm.api.model.dto.ApiProcessStartDTO;
import com.shengyu.module.bpm.api.model.dto.ApiTaskApprovalDTO;
import com.shengyu.module.bpm.api.model.vo.ApiBpmInstanceVO;
import com.shengyu.module.bpm.api.model.vo.ApiFormTemplateVO;
import com.shengyu.module.bpm.api.model.vo.ApiProcessApprovalVO;
import com.shengyu.module.bpm.api.model.vo.ApiTaskApprovalVO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessInfoDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessListDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessStartDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskApprovalDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskApprovalVO;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessApproval;
import com.shengyu.module.bpm.framework.bpm.BpmHelper;
import com.shengyu.module.bpm.service.IBpmProcessApprovalService;
import com.shengyu.module.bpm.service.IBpmProcessService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;
import java.util.List;
import java.util.stream.Collectors;

/**
 * 圣钰 BPM 内部 API 实现
 *
 * @author 圣钰科技
 */
@Service
public class BpmProcessApiImpl implements BpmProcessApi {

    @Resource
    private IBpmProcessService bpmProcessService;
    @Resource
    private IBpmProcessTaskService bpmProcessTaskService;
    @Resource
    private IBpmProcessApprovalService bpmProcessApprovalService;

    @Override
    public Long launchProcess(ApiProcessStartDTO dto) {
        ProcessStartDTO startDTO = BeanUtil.copyProperties(dto, ProcessStartDTO.class);
        return bpmProcessService.launchProcess(startDTO, BpmHelper.getBpmCreator(), false);
    }

    @Override
    public ApiTaskApprovalVO getApprovalInfo(ApiProcessInfoDTO dto) {
        ProcessInfoDTO infoDTO = BeanUtil.copyProperties(dto, ProcessInfoDTO.class);
        TaskApprovalVO vo = bpmProcessTaskService.approvalInfo(infoDTO);
        ApiTaskApprovalVO apiVO = BeanUtil.copyProperties(vo, ApiTaskApprovalVO.class);
        if (vo.getFormTemplate() != null) {
            apiVO.setFormTemplate(BeanUtil.copyProperties(vo.getFormTemplate(), ApiFormTemplateVO.class));
        }
        if (vo.getProcessApprovals() != null) {
            apiVO.setProcessApprovals(vo.getProcessApprovals().stream()
                    .map(a -> BeanUtil.copyProperties(a, ApiProcessApprovalVO.class))
                    .collect(Collectors.toList()));
        }
        return apiVO;
    }

    @Override
    public List<ApiProcessApprovalVO> getProcessApprovals(ApiProcessInfoDTO dto) {
        if (com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getLoginUser() != null
                && bpmProcessTaskService instanceof com.shengyu.module.bpm.service.impl.BpmProcessTaskServiceImpl impl) {
            impl.assertInstanceReadable(dto.getInstanceId());
        }
        List<BpmProcessApproval> list = bpmProcessApprovalService.listByInstanceId(dto.getInstanceId());
        return list.stream()
                .map(a -> BeanUtil.copyProperties(a, ApiProcessApprovalVO.class))
                .collect(Collectors.toList());
    }

    @Override
    public List<ApiBpmInstanceVO> getProcessList(ApiProcessListDTO dto) {
        ProcessListDTO listDTO = BeanUtil.copyProperties(dto, ProcessListDTO.class);
        return bpmProcessService.selectListInstance(listDTO).stream()
                .map(i -> BeanUtil.copyProperties(i, ApiBpmInstanceVO.class))
                .collect(Collectors.toList());
    }

    @Override
    public Boolean consent(ApiTaskApprovalDTO dto) {
        TaskApprovalDTO taskDTO = BeanUtil.copyProperties(dto, TaskApprovalDTO.class);
        return bpmProcessTaskService.consent(taskDTO, false);
    }

    @Override
    public Boolean rejection(ApiTaskApprovalDTO dto) {
        TaskApprovalDTO taskDTO = BeanUtil.copyProperties(dto, TaskApprovalDTO.class);
        return bpmProcessTaskService.rejection(taskDTO, false);
    }

    @Override
    public Boolean removeInstances(List<Long> instanceIds) {
        return bpmProcessService.removeProcessByInstanceIds(instanceIds, BpmHelper.getBpmCreator().getCreateId(), false);
    }
}
