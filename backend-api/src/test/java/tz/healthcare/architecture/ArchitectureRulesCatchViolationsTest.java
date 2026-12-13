package tz.healthcare.architecture;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

import com.tngtech.archunit.core.domain.JavaClasses;
import com.tngtech.archunit.core.importer.ClassFileImporter;
import com.tngtech.archunit.lang.ArchRule;

/**
 * Tests the rules themselves: each rule must flag a deliberately wrong sample and accept a correct one. Without
 * this, a rule that silently matched nothing would look like a pass.
 */
class ArchitectureRulesCatchViolationsTest {

	private static final String BAD = "archfixtures.violating";
	private static final String GOOD = "archfixtures.clean";

	private static final JavaClasses BAD_CODE = new ClassFileImporter().importPackages(BAD);
	private static final JavaClasses GOOD_CODE = new ClassFileImporter().importPackages(GOOD);

	@Test
	void aModuleUsingAnotherModulesInternalsIsFlagged() {
		assertFlagged(ArchitectureRules.modulesAreIndependent(BAD), "ReachesIntoBeta");
	}

	@Test
	void usingAnotherModulesPublishedEventsIsAllowed() {
		assertAccepted(ArchitectureRules.modulesAreIndependent(GOOD));
	}

	@Test
	void sharedCodeDependingOnAModuleIsFlagged() {
		assertFlagged(ArchitectureRules.sharedCodeDoesNotDependOnModules(BAD), "SharedUsesModule");
	}

	@Test
	void aFrameworkInTheDomainIsFlagged() {
		assertFlagged(ArchitectureRules.domainIsFreeOfFrameworks(BAD), "SpringInDomain");
		assertAccepted(ArchitectureRules.domainIsFreeOfFrameworks(GOOD));
	}

	@Test
	void anEntityOutsidePersistenceIsFlagged() {
		assertFlagged(ArchitectureRules.entitiesLiveInPersistenceAndAreNeverExposed(BAD), "MisplacedEntity");
	}

	@Test
	void aControllerExposingAnEntityIsFlagged() {
		assertFlagged(ArchitectureRules.noEntityIsUsedByAController(BAD), "OpenController");
		assertAccepted(ArchitectureRules.noEntityIsUsedByAController(GOOD));
	}

	@Test
	void anEndpointWithoutAnAuthorizationPolicyIsFlagged() {
		assertFlagged(ArchitectureRules.everyEndpointDeclaresAnAuthorizationPolicy(), BAD_CODE, "OpenController");
		assertThat(ArchitectureRules.everyEndpointDeclaresAnAuthorizationPolicy().evaluate(GOOD_CODE).hasViolation())
				.isFalse();
	}

	@Test
	void aControllerWithoutAVersionedPathIsFlagged() {
		assertFlagged(ArchitectureRules.everyControllerIsUnderAVersionedPath(), BAD_CODE, "OpenController");
		assertThat(ArchitectureRules.everyControllerIsUnderAVersionedPath().evaluate(GOOD_CODE).hasViolation()).isFalse();
	}

	@Test
	void theRulesActuallySelectTheSampleClasses() {
		assertThat(BAD_CODE.size()).isGreaterThanOrEqualTo(7);
		assertThat(GOOD_CODE.size()).isGreaterThanOrEqualTo(3);
	}

	private static void assertFlagged(ArchRule rule, String className) {
		assertFlagged(rule, BAD_CODE, className);
	}

	private static void assertFlagged(ArchRule rule, JavaClasses classes, String className) {
		var result = rule.evaluate(classes);
		assertThat(result.hasViolation()).as("rule should flag " + className).isTrue();
		assertThat(result.getFailureReport().toString()).contains(className);
	}

	private static void assertAccepted(ArchRule rule) {
		var result = rule.evaluate(GOOD_CODE);
		assertThat(result.hasViolation()).as(result.getFailureReport().toString()).isFalse();
	}

}
