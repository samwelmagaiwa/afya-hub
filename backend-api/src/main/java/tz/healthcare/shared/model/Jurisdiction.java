package tz.healthcare.shared.model;

import com.fasterxml.jackson.annotation.JsonValue;

/**
 * Mainland Tanzania and Zanzibar keep separate regulatory and facility mappings (HCP-CLIN-002 section 2); nothing
 * may assume that a Mainland rule applies in Zanzibar.
 */
public enum Jurisdiction {
	TZ_MAINLAND("TZ-MAINLAND"),
	TZ_ZANZIBAR("TZ-ZANZIBAR");

	private final String code;

	Jurisdiction(String code) {
		this.code = code;
	}

	@JsonValue
	public String code() {
		return code;
	}

	public static Jurisdiction fromCode(String code) {
		for (Jurisdiction j : values()) {
			if (j.code.equals(code)) {
				return j;
			}
		}
		throw new IllegalArgumentException("Unknown jurisdiction");
	}
}
