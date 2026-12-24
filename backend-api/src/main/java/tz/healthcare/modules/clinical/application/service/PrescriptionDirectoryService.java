package tz.healthcare.modules.clinical.application.service;

import java.time.Clock;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;

import tz.healthcare.modules.clinical.application.dto.PrescriptionDtos.Item;
import tz.healthcare.modules.clinical.domain.enums.PrescriptionStatus;
import tz.healthcare.modules.clinical.domain.model.Prescription;
import tz.healthcare.modules.clinical.domain.model.StoredPrescription;
import tz.healthcare.modules.clinical.domain.repository.PrescriptionRepository;
import tz.healthcare.shared.crypto.FieldCipher;
import tz.healthcare.shared.ports.PrescriptionDirectory;

/** The clinical module's answer to other modules about one prescription. It does not authorize: the caller does. */
@Service
public class PrescriptionDirectoryService implements PrescriptionDirectory {

	private static final JsonMapper JSON = JsonMapper.builder().build();

	private final PrescriptionRepository repository;
	private final FieldCipher cipher;
	private final Clock clock = Clock.systemUTC();

	PrescriptionDirectoryService(PrescriptionRepository repository, FieldCipher cipher) {
		this.repository = repository;
		this.cipher = cipher;
	}

	@Override
	@Transactional(value = "clinicalTx", readOnly = true)
	public Optional<PrescriptionRef> find(UUID prescriptionId) {
		return repository.find(prescriptionId).map(this::ref);
	}

	private PrescriptionRef ref(StoredPrescription s) {
		Prescription p = s.prescription();
		List<Item> items = JSON.readValue(cipher.decrypt(p.itemsEnc(), PrescriptionService.context(p.id())),
				new TypeReference<List<Item>>() {
				});
		return new PrescriptionRef(p.id(), p.patientId(), p.subjectId(), p.subjectPublicId(), p.prescriberName(),
				p.professionCode(), p.issuedAt(), p.expiresAt(), s.statusAt(clock.instant()) == PrescriptionStatus.ACTIVE,
				items.stream().map(i -> new Line(i.medicine(), i.strength(), i.form(), i.route(), i.dose(), i.frequency(),
						i.durationDays(), i.quantity(), i.quantityUnit(), i.instructions())).toList());
	}
}
