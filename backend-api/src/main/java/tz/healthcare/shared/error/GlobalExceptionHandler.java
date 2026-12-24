package tz.healthcare.shared.error;

import java.util.List;
import java.util.UUID;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.TypeMismatchException;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.AuthenticationException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.context.request.WebRequest;
import org.springframework.web.servlet.mvc.method.annotation.ResponseEntityExceptionHandler;

import jakarta.servlet.http.HttpServletRequest;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.error.DomainExceptions.Forbidden;
import tz.healthcare.shared.error.DomainExceptions.NotFound;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.error.DomainExceptions.TooManyRequests;
import tz.healthcare.shared.error.DomainExceptions.Unavailable;
import tz.healthcare.shared.security.DeniedRequestAudit;

/**
 * One error contract for the whole API (RFC 9457 problem details). Clients receive a generic message and
 * a reference; stack traces, SQL, paths and other internals stay in the server log only. Validation errors name
 * the invalid fields but never echo the submitted values.
 */
@RestControllerAdvice
public class GlobalExceptionHandler extends ResponseEntityExceptionHandler {

	private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

	private final AuditRecorder audit;

	GlobalExceptionHandler(AuditRecorder audit) {
		this.audit = audit;
	}

	@ExceptionHandler(NotFound.class)
	ProblemDetail notFound(NotFound ex) {
		return problem(HttpStatus.NOT_FOUND, "Not found", ex.getMessage());
	}

	@ExceptionHandler(TooManyRequests.class)
	ResponseEntity<ProblemDetail> tooManyRequests(TooManyRequests ex) {
		return ResponseEntity.status(HttpStatus.TOO_MANY_REQUESTS).header(HttpHeaders.RETRY_AFTER, String.valueOf(Math.max(1, ex.retryAfterSeconds())))
				.body(problem(HttpStatus.TOO_MANY_REQUESTS, "Too many requests", ex.getMessage()));
	}

	@ExceptionHandler(Unavailable.class)
	ProblemDetail unavailable(Unavailable ex) {
		return problem(HttpStatus.SERVICE_UNAVAILABLE, "Unavailable", ex.getMessage());
	}

	@ExceptionHandler(Conflict.class)
	ProblemDetail conflict(Conflict ex) {
		return problem(HttpStatus.CONFLICT, "Conflict", ex.getMessage());
	}

	@ExceptionHandler(RuleViolation.class)
	ProblemDetail ruleViolation(RuleViolation ex) {
		return problem(HttpStatus.UNPROCESSABLE_CONTENT, "Rule violation", ex.getMessage());
	}

	/**
	 * A rule-based refusal (for example a reviewer deciding their own application). Like a refusal by the security
	 * layer it is a security event, so it is recorded; a failing audit store never turns the refusal into an allow.
	 */
	@ExceptionHandler(Forbidden.class)
	ProblemDetail forbidden(Forbidden ex, HttpServletRequest request) {
		try {
			audit.record(DeniedRequestAudit.entry(request));
		}
		catch (RuntimeException auditFailure) {
			log.error("Could not record a refusal", auditFailure);
		}
		return problem(HttpStatus.FORBIDDEN, "Forbidden", ex.getMessage());
	}

	@Override
	protected ResponseEntity<Object> handleMethodArgumentNotValid(MethodArgumentNotValidException ex,
			HttpHeaders headers, HttpStatusCode status, WebRequest request) {
		List<String> fields = ex.getBindingResult().getFieldErrors().stream().map(e -> e.getField()).distinct().toList();
		ProblemDetail problem = problem(HttpStatus.BAD_REQUEST, "Invalid request", "The request is not valid.");
		problem.setProperty("fields", fields);
		return ResponseEntity.badRequest().body(problem);
	}

	/**
	 * A path, query or header value of the wrong type (a date that is not a date, an id that is not a UUID). Spring's
	 * default message repeats the submitted value; this one names only the parameter.
	 */
	@Override
	protected ResponseEntity<Object> handleTypeMismatch(TypeMismatchException ex, HttpHeaders headers,
			HttpStatusCode status, WebRequest request) {
		ProblemDetail problem = problem(HttpStatus.BAD_REQUEST, "Invalid request", "The request is not valid.");
		String name = ex.getPropertyName();
		problem.setProperty("fields", name == null ? List.of() : List.of(name));
		return ResponseEntity.badRequest().body(problem);
	}

	@ExceptionHandler(Exception.class)
	ProblemDetail handleUnexpected(Exception ex) throws Exception {
		// Authentication and authorization failures belong to the security filter chain (401 / 403).
		if (ex instanceof AccessDeniedException || ex instanceof AuthenticationException) {
			throw ex;
		}
		String reference = UUID.randomUUID().toString();
		log.error("Unhandled error, reference={}", reference, ex);
		ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.INTERNAL_SERVER_ERROR,
				"An unexpected error occurred.");
		problem.setTitle("Internal error");
		problem.setProperty("reference", reference);
		return problem;
	}

	private static ProblemDetail problem(HttpStatus status, String title, String detail) {
		ProblemDetail problem = ProblemDetail.forStatusAndDetail(status, detail);
		problem.setTitle(title);
		return problem;
	}
}
