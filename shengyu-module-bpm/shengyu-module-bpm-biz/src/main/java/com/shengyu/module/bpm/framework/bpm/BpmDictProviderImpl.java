package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.core.spi.BpmDictItem;
import com.shengyu.framework.bpm.core.spi.BpmDictProvider;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.stereotype.Component;

import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * 流程字典数据提供者实现（适配平台字典表 platform_dict_data，解除 core 对字典表的硬编码）
 */
@Slf4j
@Component
public class BpmDictProviderImpl implements BpmDictProvider {

    @Autowired(required = false)
    private NamedParameterJdbcTemplate namedParameterJdbcTemplate;

    @Override
    public List<BpmDictItem> listDictItems(String dictType) {
        if (namedParameterJdbcTemplate == null || dictType == null || dictType.trim().isEmpty()) {
            return Collections.emptyList();
        }
        String sql = "SELECT label, value, color_type AS colorType, sort FROM platform_dict_data "
                + "WHERE dict_type = :dictType AND status = 0 AND deleted = 0 ORDER BY sort ASC";
        List<Map<String, Object>> rows = namedParameterJdbcTemplate.queryForList(
                sql, Collections.singletonMap("dictType", dictType.trim()));
        return rows.stream().map(row -> new BpmDictItem(
                        row.get("label") == null ? null : String.valueOf(row.get("label")),
                        row.get("value") == null ? null : String.valueOf(row.get("value")),
                        row.get("colorType") == null ? null : String.valueOf(row.get("colorType")),
                        row.get("sort") instanceof Number ? ((Number) row.get("sort")).intValue() : null))
                .collect(Collectors.toList());
    }
}
