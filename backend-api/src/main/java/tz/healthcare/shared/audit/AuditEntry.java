package tz.healthcare.shared.audit;

import java.util.LinkedHashMap;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Pattern;

/**
 * One security-relevant fact: who did what to which resource, with what outcome (HCP-ARCH-003 section 31.10,
 * HCP-CLIN-002 section 23). Details are a small allowlist of short text values: no free text from clients, no
 * tokens, no clinical narrative, no identifiers of people. Values are cleaned of control characters so a
 * client cannot forge log lines.
 */
public record AuditEntry(String action, AuditOutcome outcome, UUID actorUserId, String resourceType,
		String resourceId, String purpose, Map<String, String> details) {

	private static final Pattern ACTION = Pattern.compile("^[A-Z][A-Z0-9_]{2,63}$");
	private static final Pattern KEY = Pattern.compile("^[a-z][a-zA-Z0-9]{0,31}$");
	private static final int MAX_DETAILS = 10;
	private static final int MAX_VALUE = 200;

	public AuditEntry {
		if (action == null || !ACTION.matcher(action).matches()) {
			throw new IllegalArgumentException("Invalid audit action");
		}
		if (outcome == null) {
			throw new IllegalArgumentException("Audit outcome is required");
		}
		resourceType = clean(resourceType, 48);
		resourceId = clean(resourceId, 64);
		purpose = clean(purpose, 64);
		details = sanitize(details);
	}

	public static AuditEntry success(String action, UUID actor, String resourceType, String resourceId) {
		return new AuditEntry(action, AuditOutcome.SUCCESS, actor, resourceType, resourceId, null, Map.of());
	}

	public static AuditEntry of(String action, AuditOutcome outcome, UUID actor, String resourceType,
			String resourceId, Map<String, String> details) {
		return new AuditEntry(action, outcome, actor, resourceType, resourceId, null, details);
	}

	private static Map<String, String> sanitize(Map<String, String> raw) {
		Map<String, String> out = new LinkedHashMap<>();
		if (raw == null) {
			return out;
		}
		if (raw.size() > MAX_DETAILS) {
			throw new IllegalArgumentException("Too many audit details");
		}
		raw.forEach((k, v) -> {
			if (k == null || !KEY.matcher(k).matches()) {
				throw new IllegalArgumentException("Invalid audit detail key");
			}
			out.put(k, clean(v, MAX_VALUE));
		});
		return Map.copyOf(out);
	}

	private static String clean(String value, int max) {
		if (value == null) {
			return null;
		}
		StringBuilder sb = new StringBuilder(Math.min(value.length(), max));
		for (int i = 0; i < value.length() && sb.length() < max; i++) {
			char c = value.charAt(i);
			sb.append(Character.isISOControl(c) ? ' ' : c);
		}
		return sb.toString();
	}
}
