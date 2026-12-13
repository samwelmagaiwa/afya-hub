package tz.healthcare.modules.compliance.infrastructure.persistence.adapter;

import java.util.Map;

import org.springframework.stereotype.Component;

import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;
import tz.healthcare.modules.compliance.application.port.AuditDetailsReader;

/** Reads the flat canonical details text written by the audit service. */
@Component
class JsonAuditDetailsReader implements AuditDetailsReader {

	private static final JsonMapper MAPPER = JsonMapper.builder().build();
	private static final TypeReference<Map<String, String>> FLAT = new TypeReference<>() {
	};

	@Override
	public Map<String, String> read(String detailsJson) {
		return MAPPER.readValue(detailsJson, FLAT);
	}
}
