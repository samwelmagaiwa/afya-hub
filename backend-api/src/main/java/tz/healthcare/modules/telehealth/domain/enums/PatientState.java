package tz.healthcare.modules.telehealth.domain.enums;

/** Where the patient is. Only an admitted patient may be given a join token (threat model T4). */
public enum PatientState {
	ABSENT, WAITING, ADMITTED
}
