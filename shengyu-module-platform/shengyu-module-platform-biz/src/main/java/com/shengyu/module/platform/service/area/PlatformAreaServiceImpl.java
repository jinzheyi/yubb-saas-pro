package com.shengyu.module.platform.service.area;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.ip.core.Area;
import com.shengyu.framework.ip.core.utils.AreaUtils;
import com.shengyu.module.platform.controller.platform.area.vo.AreaNodeRespVO;
import com.shengyu.module.platform.controller.platform.area.vo.AreaSaveReqVO;
import com.shengyu.module.platform.dal.dataobject.area.PlatformAreaDO;
import com.shengyu.module.platform.dal.mysql.area.PlatformAreaMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.validation.annotation.Validated;

import jakarta.annotation.Resource;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.stream.Collectors;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception;
import static com.shengyu.module.system.enums.ErrorCodeConstants.AREA_NAME_DUPLICATE;
import static com.shengyu.module.system.enums.ErrorCodeConstants.AREA_NOT_EXISTS;
import static com.shengyu.module.system.enums.ErrorCodeConstants.AREA_HAS_CHILDREN;
import static com.shengyu.module.system.enums.ErrorCodeConstants.AREA_LEVEL_MAX;

/**
 * 地区 Service 实现类（平台统一维护）
 *
 * 数据源：platform_area 表（DB 化）；表为空时回退 shengyu-core 静态数据。
 * 静态 id 空间与 DB 一致（种子来源于 area.csv），IP 定位引用不受维护影响。
 *
 * @author 圣钰科技
 */
@Service
@Validated
@Slf4j
public class PlatformAreaServiceImpl implements PlatformAreaService {

    @Resource
    private PlatformAreaMapper areaMapper;

    /**
     * 中国根节点编号，与 shengyu-core {@link Area} 常量一致
     */
    private static final int ID_CHINA = 1;

    /**
     * 地区类型上限：街道层级（5）。再往下不再允许新增（避免无限层级）
     */
    private static final int MAX_TYPE = 5;

    @Override
    public List<AreaNodeRespVO> getAreaTree() {
        List<AreaNodeRespVO> tree = getAreaTreeWithRoot();
        // 返回中国根节点的子树（省级及以下），与原有 /tree 语义保持一致
        AreaNodeRespVO china = tree.stream()
            .filter(node -> Objects.equals(node.getId(), ID_CHINA))
            .findFirst().orElse(null);
        return china != null && CollUtil.isNotEmpty(china.getChildren())
            ? china.getChildren() : tree;
    }

    @Override
    public List<AreaNodeRespVO> getAreaTreeWithRoot() {
        List<PlatformAreaDO> areas = areaMapper.selectList();
        // DB 空表时回退静态数据（新鲜部署尚未执行种子 SQL 的兜底）
        if (CollUtil.isEmpty(areas)) {
            log.warn("[getAreaTreeWithRoot] platform_area 表为空，回退 shengyu-core 静态地区数据（只读）");
            return buildStaticTree();
        }
        return buildTree(areas);
    }

    /**
     * 由 DB 行构建树（按 id 升序，行政区划编码天然有序）
     */
    private List<AreaNodeRespVO> buildTree(List<PlatformAreaDO> areas) {
        Map<Integer, List<PlatformAreaDO>> childrenMap = areas.stream()
            .collect(Collectors.groupingBy(PlatformAreaDO::getParentId));
        return buildChildren(ID_CHINA, childrenMap);
    }

    private List<AreaNodeRespVO> buildChildren(Integer parentId,
        Map<Integer, List<PlatformAreaDO>> childrenMap) {
        List<PlatformAreaDO> children = childrenMap.get(parentId);
        if (CollUtil.isEmpty(children)) {
            return null;
        }
        return children.stream()
            .sorted(Comparator.comparing(PlatformAreaDO::getId))
            .map(child -> {
                AreaNodeRespVO node = new AreaNodeRespVO();
                node.setId(child.getId());
                node.setName(child.getName());
                node.setType(child.getType());
                node.setChildren(buildChildren(child.getId(), childrenMap));
                return node;
            })
            .collect(Collectors.toList());
    }

    /**
     * 静态数据兜底树
     */
    private List<AreaNodeRespVO> buildStaticTree() {
        Area china = AreaUtils.getArea(ID_CHINA);
        if (china == null) {
            return new ArrayList<>();
        }
        return toStaticNodes(china.getChildren());
    }

    private List<AreaNodeRespVO> toStaticNodes(List<Area> children) {
        if (CollUtil.isEmpty(children)) {
            return null;
        }
        return children.stream()
            .map(child -> {
                AreaNodeRespVO node = new AreaNodeRespVO();
                node.setId(child.getId());
                node.setName(child.getName());
                node.setType(child.getType());
                node.setChildren(toStaticNodes(child.getChildren()));
                return node;
            })
            .collect(Collectors.toList());
    }

    @Override
    public Integer createArea(AreaSaveReqVO saveReqVO) {
        Integer parentId = saveReqVO.getParentId();
        // 上级必须存在（不允许创建平级国家，parent 只能是已有节点或中国）
        PlatformAreaDO parent = validateAreaExists(parentId);
        // 层级上限
        int childType = parent.getType() + 1;
        if (childType > MAX_TYPE) {
            throw exception(AREA_LEVEL_MAX);
        }
        // 同级名称唯一
        validateNameUnique(parentId, saveReqVO.getName(), null);
        // 分配 id：维护新增节点使用 90000000+ 号段，避开行政区划编码
        PlatformAreaDO area = new PlatformAreaDO();
        area.setId(areaMapper.selectNextGeneratedId());
        area.setParentId(parentId);
        area.setName(saveReqVO.getName().trim());
        area.setType(childType);
        areaMapper.insert(area);
        return area.getId();
    }

    @Override
    public void updateArea(AreaSaveReqVO saveReqVO) {
        PlatformAreaDO exists = validateAreaExists(saveReqVO.getId());
        validateNameUnique(exists.getParentId(), saveReqVO.getName(), saveReqVO.getId());
        PlatformAreaDO updateObj = new PlatformAreaDO();
        updateObj.setId(saveReqVO.getId());
        updateObj.setName(saveReqVO.getName().trim());
        areaMapper.updateById(updateObj);
    }

    @Override
    public void deleteArea(Integer id) {
        validateAreaExists(id);
        // 存在子节点时拒绝删除（内置节点与维护节点一致，防止悬空层级）
        if (areaMapper.selectCountByParentId(id) > 0) {
            throw exception(AREA_HAS_CHILDREN);
        }
        areaMapper.deleteById(id);
    }

    private PlatformAreaDO validateAreaExists(Integer id) {
        PlatformAreaDO area = id != null ? areaMapper.selectById(id) : null;
        if (area == null) {
            throw exception(AREA_NOT_EXISTS);
        }
        return area;
    }

    private void validateNameUnique(Integer parentId, String name, Integer excludeId) {
        if (StrUtil.isBlank(name)) {
            throw exception(AREA_NOT_EXISTS);
        }
        PlatformAreaDO same = areaMapper.selectByNameAndParentId(name.trim(), parentId);
        if (same != null && !Objects.equals(same.getId(), excludeId)) {
            throw exception(AREA_NAME_DUPLICATE, name.trim());
        }
    }

}
