package tz.healthcare.shared.model;

/** How a service is delivered (HCP-PRD-001 section 9). */
public enum ServiceMode {
	/** The patient goes to the facility. */
	FACILITY,
	/** A professional or collector goes to the patient. The service area is not modelled yet. */
	HOME_VISIT,
	/** Remote consultation. */
	TELE_CONSULT
}
