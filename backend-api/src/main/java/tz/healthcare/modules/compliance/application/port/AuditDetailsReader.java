package tz.healthcare.modules.compliance.application.port;

import java.util.Map;

/** Outbound port: turns the stored canonical details text back into a map for display. */
public interface AuditDetailsReader {

	Map<String, String> read(String detailsJson);
}
