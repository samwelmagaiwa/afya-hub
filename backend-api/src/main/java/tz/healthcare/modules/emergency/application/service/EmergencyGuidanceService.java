package tz.healthcare.modules.emergency.application.service;

import java.util.List;
import java.util.regex.Pattern;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;
import org.springframework.core.env.Environment;
import org.springframework.core.env.Profiles;
import org.springframework.stereotype.Service;

import tz.healthcare.modules.emergency.application.dto.EmergencyGuidanceView;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/**
 * Serves fixed emergency guidance. It makes no clinical judgement and holds no user data: the text is part of the
 * application, the same for everyone, and needs no database, queue or identity provider, so it keeps working when
 * those fail. The platform is not an emergency dispatch service and the text says so.
 *
 * <p>The wording has not yet been approved by clinical governance, so the response says so unless
 * {@code afya.emergency.content-approved} is set, and the application refuses to start in production without that
 * approval (HCP-CLIN-002 section 9: emergency content needs clinical sign-off before it is shown).
 */
@Service
@EnableConfigurationProperties(EmergencyGuidanceService.Properties.class)
public class EmergencyGuidanceService {

	private static final Pattern NUMBER_FORMAT = Pattern.compile("^\\+?[0-9]{3,15}$");

	@ConfigurationProperties(prefix = "afya.emergency")
	public record Properties(@DefaultValue("false") boolean contentApproved, String number) {
	}

	private final boolean approved;
	private final String number;

	public EmergencyGuidanceService(Properties properties, Environment environment) {
		this.approved = properties.contentApproved();
		String configured = properties.number() == null || properties.number().isBlank() ? null
				: properties.number().strip();
		if (configured != null && !NUMBER_FORMAT.matcher(configured).matches()) {
			throw new IllegalStateException("afya.emergency.number is not a valid phone number");
		}
		this.number = configured;
		if (environment.acceptsProfiles(Profiles.of("prod")) && !approved) {
			throw new IllegalStateException(
					"Emergency guidance has not been approved by clinical governance (afya.emergency.content-approved)");
		}
	}

	public EmergencyGuidanceView guidance(String language) {
		String reviewStatus = approved ? "APPROVED" : "PENDING_CLINICAL_APPROVAL";
		return switch (language == null ? "sw" : language) {
			case "sw" -> new EmergencyGuidanceView("sw", reviewStatus, "Dharura ya kiafya",
					"Ikiwa unahisi hali yako au ya mtu mwingine ni ya hatari, usisubiri. Nenda kituo cha afya kilicho karibu nawe mara moja au wasiliana na huduma za dharura.",
					List.of("Nenda kituo cha afya kilicho karibu nawe.",
							"Mwombe mtu aliye karibu akusaidie au akupeleke.",
							"Usitumie huduma hii kuomba miadi wakati wa dharura."),
					number, "Huduma hii si huduma ya dharura wala ya kupeleka gari la wagonjwa.");
			case "en" -> new EmergencyGuidanceView("en", reviewStatus, "Medical emergency",
					"If you think you or someone else is in danger, do not wait. Go to the nearest health facility now or contact the emergency services.",
					List.of("Go to the nearest health facility.", "Ask someone nearby to help you or take you there.",
							"Do not use this service to book an appointment in an emergency."),
					number, "This service is not an emergency dispatch or ambulance service.");
			default -> throw new RuleViolation("The language is not supported.");
		};
	}
}
