package tz.healthcare.modules.notification.presentation.rest;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import tz.healthcare.modules.notification.application.dto.NotificationDtos.InboxPage;
import tz.healthcare.modules.notification.application.service.NotificationService;

/**
 * The signed-in user's own inbox. There is no user id in any path or parameter: whose inbox this is comes from the
 * token, so one user cannot reach another's.
 */
@RestController
@RequestMapping("/api/v1/notifications")
@PreAuthorize("isAuthenticated()")
class NotificationController {

	private final NotificationService notifications;

	NotificationController(NotificationService notifications) {
		this.notifications = notifications;
	}

	@GetMapping
	InboxPage mine(@RequestParam(defaultValue = "false") boolean unreadOnly,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return notifications.mine(unreadOnly, size);
	}

	@PostMapping("/{id}/read")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	void read(@PathVariable UUID id) {
		notifications.markRead(id);
	}

	@PostMapping("/read-all")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	void readAll() {
		notifications.markAllRead();
	}
}
