package tz.healthcare.shared.api;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Authenticated connectivity probe used by clients and smoke tests. It returns no data about the
 * caller or the system.
 */
@RestController
@PreAuthorize("isAuthenticated()")
@RequestMapping("/api/v1/system")
public class SystemController {

	@GetMapping("/ping")
	public PingResponse ping() {
		return new PingResponse("UP");
	}

	public record PingResponse(String status) {
	}
}
