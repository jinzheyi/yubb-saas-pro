package com.shengyu.module.system.service.register;

/** App 端邮箱所有权验证。 */
public interface AppEmailVerificationService {

    String SCENE_REGISTER = "REGISTER";
    String SCENE_RESET_PASSWORD = "RESET_PASSWORD";

    void sendCode(String email);

    void sendCode(String email, String scene);

    void verifyCode(String email, String code);

    void verifyCode(String email, String code, String scene);
}
