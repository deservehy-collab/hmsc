package com.hmall.api.config;

import com.hmall.api.client.fallback.ItemClientFallback;
import com.hmall.api.client.fallback.PayClientFallback;
import com.hmall.common.utils.UserContext;
import feign.Logger;
import feign.RequestInterceptor;
import org.springframework.context.annotation.Bean;

/**
 * Feign 公共配置：所有模块通过 @EnableFeignClients(defaultConfiguration = DefaultFeignConfig.class) 生效
 */
public class DefaultFeignConfig {

    @Bean
    public Logger.Level feignLoggerLevel() {
        return Logger.Level.BASIC;
    }

    @Bean
    public ItemClientFallback itemClientFallback() {
        return new ItemClientFallback();
    }

    @Bean
    public PayClientFallback payClientFallback() {
        return new PayClientFallback();
    }

    /**
     * 微服务之间的调用不经过网关，这里把 ThreadLocal 中的登录用户
     * 放入 user-info 请求头，传递给下游微服务
     */
    @Bean
    public RequestInterceptor userInfoRequestInterceptor() {
        return template -> {
            // 获取登录用户信息
            Long userId = UserContext.getUser();
            if (userId == null) {
                // 如果为空则直接跳过
                return;
            }
            // 如果不为空则放入请求头中，传递给下游微服务
            template.header("user-info", userId.toString());
        };
    }
}
