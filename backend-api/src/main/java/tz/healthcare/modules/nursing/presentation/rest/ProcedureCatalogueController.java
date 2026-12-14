package tz.healthcare.modules.nursing.presentation.rest;

import java.util.List;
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
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import tz.healthcare.modules.nursing.application.dto.NursingDtos.Content;
import tz.healthcare.modules.nursing.application.dto.NursingDtos.ItemView;
import tz.healthcare.modules.nursing.application.dto.NursingDtos.PublishedView;
import tz.healthcare.modules.nursing.application.dto.NursingDtos.ReviewView;
import tz.healthcare.modules.nursing.application.service.ProcedureCatalogueService;

/**
 * The procedure catalogue. Reading what is published is open to anyone signed in; writing, publishing and reading drafts
 * is for clinical reviewers, and a draft is published by a different reviewer than its author.
 */
@RestController
@RequestMapping("/api/v1")
@PreAuthorize("isAuthenticated()")
class ProcedureCatalogueController {

	record ItemRequest(@NotBlank @Size(max = 120) String name, @NotNull @Pattern(regexp = "^[A-Z_]{1,12}$") String kind,
			@NotNull @Pattern(regexp = "^[A-Z_]{1,10}$") String responsible, @Size(max = 300) String note) {
		ItemView toView() {
			return new ItemView(name, kind, responsible, note);
		}
	}

	record ContentRequest(@NotBlank @Size(max = 120) String name, @NotBlank @Size(max = 500) String summary,
			@Size(max = 4) List<@Pattern(regexp = "^[A-Z_]{1,16}$") String> authorizedProfessions,
			@Size(max = 4) List<@Pattern(regexp = "^[A-Z_]{1,16}$") String> locationModes,
			@Min(5) @Max(240) int expectedMinutes, boolean requiresPrescription, boolean requiresReferral,
			@Size(max = 2000) String prerequisites, @Size(max = 2000) String exclusionCriteria,
			@Size(max = 2000) String escalationInstructions, @Size(max = 2000) String infectionPrevention,
			@Size(max = 2000) String wasteDisposal, @Size(max = 2000) String postProcedureInstructions,
			@Size(max = 4000) String documentationTemplate, @Size(max = 40) List<@Valid ItemRequest> items) {
		Content toContent() {
			return new Content(name, summary, authorizedProfessions, locationModes, expectedMinutes, requiresPrescription,
					requiresReferral, prerequisites, exclusionCriteria, escalationInstructions, infectionPrevention,
					wasteDisposal, postProcedureInstructions, documentationTemplate,
					items == null ? List.of() : items.stream().map(ItemRequest::toView).toList());
		}
	}

	record CreateRequest(@NotNull @Pattern(regexp = "^[A-Z][A-Z0-9_]{2,39}$") String code, @NotNull @Valid ContentRequest content) {
	}

	private final ProcedureCatalogueService catalogue;

	ProcedureCatalogueController(ProcedureCatalogueService catalogue) {
		this.catalogue = catalogue;
	}

	// ---- everyone signed in ----

	@GetMapping("/nursing/procedures")
	List<PublishedView> published() {
		return catalogue.published();
	}

	@GetMapping("/nursing/procedures/{code}")
	PublishedView publishedByCode(@PathVariable @Pattern(regexp = "^[A-Z][A-Z0-9_]{2,39}$") String code) {
		return catalogue.publishedByCode(code);
	}

	// ---- clinical reviewers ----

	@PostMapping("/admin/nursing-procedures")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_AUTHOR')")
	@ResponseStatus(HttpStatus.CREATED)
	ReviewView createDraft(@Valid @RequestBody CreateRequest request) {
		return catalogue.createDraft(request.code(), request.content().toContent());
	}

	@GetMapping("/admin/nursing-procedures")
	@PreAuthorize("hasAnyAuthority('SERVICE_CATALOGUE_AUTHOR', 'SERVICE_CATALOGUE_APPROVE')")
	List<ReviewView> listForReview(@RequestParam(required = false) @Pattern(regexp = "^[A-Z_]{1,16}$") String status,
			@RequestParam(required = false) @Min(1) @Max(100) Integer size) {
		return catalogue.listForReview(status, size);
	}

	@GetMapping("/admin/nursing-procedures/{id}")
	@PreAuthorize("hasAnyAuthority('SERVICE_CATALOGUE_AUTHOR', 'SERVICE_CATALOGUE_APPROVE')")
	ReviewView getForReview(@PathVariable UUID id) {
		return catalogue.getForReview(id);
	}

	@PutMapping("/admin/nursing-procedures/{id}")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_AUTHOR')")
	ReviewView updateDraft(@PathVariable UUID id, @Valid @RequestBody ContentRequest request) {
		return catalogue.updateDraft(id, request.toContent());
	}

	@PostMapping("/admin/nursing-procedures/{id}/approval")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_APPROVE')")
	ReviewView approve(@PathVariable UUID id) {
		return catalogue.approve(id);
	}

	@PostMapping("/admin/nursing-procedures/{id}/retirement")
	@PreAuthorize("hasAuthority('SERVICE_CATALOGUE_APPROVE')")
	ReviewView retire(@PathVariable UUID id) {
		return catalogue.retire(id);
	}
}
