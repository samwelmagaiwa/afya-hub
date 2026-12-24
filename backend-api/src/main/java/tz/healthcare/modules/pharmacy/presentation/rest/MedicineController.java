package tz.healthcare.modules.pharmacy.presentation.rest;

import java.time.LocalDate;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.AvailabilityList;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.MedicineList;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.NewMedicine;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.ReviewMedicineList;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.ReviewMedicineView;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.StockList;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.StockUpdate;
import tz.healthcare.modules.pharmacy.application.dto.MedicineDtos.StockView;
import tz.healthcare.modules.pharmacy.application.service.MedicineService;

/** The catalogue, a pharmacy's stock and medicine search. Who may do what is decided again in the service. */
@RestController
@RequestMapping("/api/v1")
@PreAuthorize("isAuthenticated()")
class MedicineController {

	record MedicineRequest(@NotBlank @Size(max = 120) String ingredient, @Size(max = 120) String brand,
			@NotBlank @Size(max = 60) String strength, @NotNull @Pattern(regexp = "^[A-Z]{1,16}$") String dosageForm,
			@Min(1) @Max(10000) int packSize, @NotBlank @Size(max = 24) String packUnit,
			@NotNull Boolean prescriptionRequired, @NotNull Boolean controlled, @NotNull Boolean restricted) {
	}

	record RecallRequest(@NotBlank @Size(max = 40) String batchNumber) {
	}

	record StockRequest(@NotNull UUID medicineId, @NotBlank @Size(max = 40) String batchNumber, @NotNull LocalDate expiryDate,
			@NotNull @Min(0) @Max(1000000) Integer quantity, @NotNull @Min(1) @Max(100000000) Integer unitPriceTzs) {
	}

	private final MedicineService medicines;

	MedicineController(MedicineService medicines) {
		this.medicines = medicines;
	}

	// ---- reviewers ----

	@PostMapping("/admin/medicines")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_AUTHOR')")
	@ResponseStatus(HttpStatus.CREATED)
	ReviewMedicineView create(@Valid @RequestBody MedicineRequest r) {
		return medicines.create(new NewMedicine(r.ingredient(), r.brand(), r.strength(), r.dosageForm(), r.packSize(),
				r.packUnit(), r.prescriptionRequired(), r.controlled(), r.restricted()));
	}

	@GetMapping("/admin/medicines")
	@PreAuthorize("hasAnyAuthority('SERVICE_CATALOGUE_AUTHOR', 'SERVICE_CATALOGUE_APPROVE')")
	ReviewMedicineList listForReview(@RequestParam(required = false) @Pattern(regexp = "^[A-Z]{1,16}$") String status,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return medicines.listForReview(status, size);
	}

	@PostMapping("/admin/medicines/{id}/approval")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_APPROVE')")
	ReviewMedicineView approve(@PathVariable UUID id) {
		return medicines.approve(id);
	}

	@PostMapping("/admin/medicines/{id}/withdrawal")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_APPROVE')")
	ReviewMedicineView withdraw(@PathVariable UUID id) {
		return medicines.withdraw(id);
	}

	@PostMapping("/admin/medicines/{id}/recalls")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_APPROVE')")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	void recall(@PathVariable UUID id, @Valid @RequestBody RecallRequest r) {
		medicines.recall(id, r.batchNumber());
	}

	// ---- a pharmacy's stock ----

	@PutMapping("/pharmacies/{facilityId}/stock")
	StockView setStock(@PathVariable UUID facilityId, @Valid @RequestBody StockRequest r) {
		return medicines.setStock(facilityId,
				new StockUpdate(r.medicineId(), r.batchNumber(), r.expiryDate(), r.quantity(), r.unitPriceTzs()));
	}

	@GetMapping("/pharmacies/{facilityId}/stock")
	StockList stock(@PathVariable UUID facilityId, @RequestParam(required = false) @Min(1) @Max(200) Integer size) {
		return medicines.stock(facilityId, size);
	}

	// ---- search ----

	@GetMapping("/medicines")
	MedicineList search(@RequestParam @Size(min = 3, max = 60) String q,
			@RequestParam(required = false) @Min(1) @Max(50) Integer size) {
		return medicines.search(q, size);
	}

	@GetMapping("/medicines/{id}/availability")
	AvailabilityList availability(@PathVariable UUID id,
			@RequestParam @DecimalMin("-90") @DecimalMax("90") double lat,
			@RequestParam @DecimalMin("-180") @DecimalMax("180") double lon,
			@RequestParam(required = false, name = "radius_km") @Min(1) @Max(50) Integer radiusKm) {
		return medicines.availability(id, lat, lon, radiusKm);
	}
}
