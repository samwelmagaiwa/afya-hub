package tz.healthcare.modules.nursing.domain.model;

/** One item of a procedure and who supplies it. {@code kind}: EQUIPMENT, CONSUMABLE or MEDICATION. {@code responsible}: PROVIDER, PATIENT or FACILITY. */
public record ProcedureItem(String name, String kind, String responsible, String note) {
}
