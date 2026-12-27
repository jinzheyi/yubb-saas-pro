package com.shengyu.module.infra.framework.file.config;

import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.file.core.validate.FileUploadProperties;
import com.shengyu.framework.file.core.validate.FileUploadValidator;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.util.Arrays;
import java.util.HashSet;

import static org.junit.jupiter.api.Assertions.*;

/**
 * SEC-08 文件上传安全校验测试
 */
class FileUploadValidatorTest {

    private FileUploadProperties properties;
    private FileUploadValidator validator;

    @BeforeEach
    void setUp() {
        properties = new FileUploadProperties();
        validator = new FileUploadValidator(properties);
    }

    @Test
    void rejectsEmptyContent() {
        assertThrows(ServiceException.class, () -> validator.validate(new byte[0], "a.pdf"));
        assertThrows(ServiceException.class, () -> validator.validate((byte[]) null, "a.pdf"));
    }

    @Test
    void rejectsOversizedFile() {
        properties.setMaxSize(10L);
        assertThrows(ServiceException.class, () -> validator.validate(new byte[11], "a.pdf"));
        assertDoesNotThrow(() -> validator.validate(new byte[10], "a.pdf"));
        assertThrows(ServiceException.class, () -> validator.validate(11L, "a.pdf"));
        assertDoesNotThrow(() -> validator.validate(10L, "a.pdf"));
    }

    @Test
    void rejectsDangerousExtensionsCaseInsensitive() {
        assertThrows(ServiceException.class, () -> validator.validate(new byte[]{1}, "virus.EXE"));
        assertThrows(ServiceException.class, () -> validator.validate(new byte[]{1}, "shell.JSP"));
        assertDoesNotThrow(() -> validator.validate(new byte[]{1}, "report.PDF"));
    }

    @Test
    void enforcesAllowedExtensionWhitelist() {
        properties.setAllowedExtensions(new HashSet<>(Arrays.asList("png", "jpg", "pdf")));
        assertDoesNotThrow(() -> validator.validate(new byte[]{1}, "a.png"));
        assertThrows(ServiceException.class, () -> validator.validate(new byte[]{1}, "a.doc"));
        assertThrows(ServiceException.class, () -> validator.validate(new byte[]{1}, "noext"));
        assertThrows(ServiceException.class, () -> validator.validate(new byte[]{1}, null));
    }

    @Test
    void blacklistTakesPriorityOverWhitelist() {
        properties.setAllowedExtensions(new HashSet<>(Arrays.asList("exe", "pdf")));
        assertThrows(ServiceException.class, () -> validator.validate(new byte[]{1}, "a.exe"));
        assertDoesNotThrow(() -> validator.validate(new byte[]{1}, "a.pdf"));
    }
}
