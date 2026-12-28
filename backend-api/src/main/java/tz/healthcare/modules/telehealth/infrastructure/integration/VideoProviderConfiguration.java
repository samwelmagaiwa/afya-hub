package tz.healthcare.modules.telehealth.infrastructure.integration;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import tz.healthcare.modules.telehealth.application.port.VideoProvider;

@Configuration
@EnableConfigurationProperties(AgoraProperties.class)
class VideoProviderConfiguration {

	@Bean
	VideoProvider videoProvider(AgoraProperties properties) {
		return properties.enabled() ? new AgoraVideoProvider(properties) : new DisabledVideoProvider();
	}
}
