package tz.healthcare.modules.telehealth.infrastructure.integration;

import org.springframework.beans.factory.ObjectProvider;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import tz.healthcare.modules.telehealth.application.port.VideoProvider;

@Configuration
@EnableConfigurationProperties(AgoraProperties.class)
class VideoProviderConfiguration {

	@Bean
	VideoProvider videoProvider(AgoraProperties properties, ObjectProvider<AgoraTokenSigner> signer) {
		if (!properties.enabled()) {
			return new DisabledVideoProvider();
		}
		AgoraTokenSigner installed = signer.getIfAvailable();
		if (installed == null) {
			throw new IllegalStateException("Video visits are on, but no Agora token builder is installed (ADR-007)");
		}
		return new AgoraVideoProvider(properties, installed);
	}
}
