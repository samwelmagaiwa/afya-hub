package archfixtures.violating.modules.alpha.application.dto;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;

/** Violation: a JPA entity outside infrastructure.persistence.entity. */
@Entity
public class MisplacedEntity {

	@Id
	Long id;
}
