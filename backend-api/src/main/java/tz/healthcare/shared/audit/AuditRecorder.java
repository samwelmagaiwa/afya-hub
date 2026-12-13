package tz.healthcare.shared.audit;

/**
 * Outbound port implemented by the compliance module. Modules call it from inside their own transaction, before
 * it commits: if recording fails the exception propagates and the change is rolled back, so no sensitive change
 * exists without its audit record.
 */
public interface AuditRecorder {

	void record(AuditEntry entry);
}
