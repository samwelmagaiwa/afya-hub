package tz.healthcare.modules.identity.application.dto;

import java.util.List;
import java.util.UUID;

/** An account as shown to its owner or to a platform administrator. No credentials, no contact details. */
public record UserView(UUID id, String status, List<String> roles) {
}
