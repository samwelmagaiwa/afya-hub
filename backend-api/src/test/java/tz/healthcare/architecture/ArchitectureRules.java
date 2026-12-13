package tz.healthcare.architecture;

import static com.tngtech.archunit.core.domain.JavaClass.Predicates.resideInAnyPackage;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.classes;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.methods;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;

import java.util.regex.Matcher;
import java.util.regex.Pattern;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.tngtech.archunit.core.domain.Dependency;
import com.tngtech.archunit.core.domain.JavaClass;
import com.tngtech.archunit.lang.ArchCondition;
import com.tngtech.archunit.lang.ArchRule;
import com.tngtech.archunit.lang.ConditionEvents;
import com.tngtech.archunit.lang.SimpleConditionEvent;

import jakarta.persistence.Entity;

/**
 * The architecture rules of HCP-ARCH-003 sections 20.3, 20.4 and 31.4, written once and applied to the real
 * code ({@link ArchitectureTest}) and to deliberately wrong sample code ({@link ArchitectureRulesCatchViolationsTest}),
 * so a rule that stops working is noticed. Module boundaries are enforced here for now; the final choice between
 * these rules and Spring Modulith is ADR-012.
 */
final class ArchitectureRules {

	private ArchitectureRules() {
	}

	/**
	 * Modules never reach into one another. The only thing a module may use from another is its published domain
	 * events (modules communicate through defined interfaces or events, section 20.4). When a first cross-module
	 * query interface is needed, ADR-012 decides its package and this rule gains one more allowed package.
	 */
	static ArchRule modulesAreIndependent(String base) {
		Pattern module = Pattern.compile("^" + Pattern.quote(base) + "\\.modules\\.([a-z0-9_]+)\\..*");
		return classes().that().resideInAPackage(base + ".modules..")
				.should(new ArchCondition<JavaClass>("not use another module's internals (only its domain events)") {
					@Override
					public void check(JavaClass item, ConditionEvents events) {
						String own = moduleOf(module, item);
						for (Dependency dependency : item.getDirectDependenciesFromSelf()) {
							JavaClass target = dependency.getTargetClass();
							String other = moduleOf(module, target);
							if (own != null && other != null && !own.equals(other)
									&& !target.getPackageName().contains(".domain.events")) {
								events.add(SimpleConditionEvent.violated(dependency, dependency.getDescription()));
							}
						}
					}
				}).allowEmptyShould(true);
	}

	static ArchRule sharedCodeDoesNotDependOnModules(String base) {
		return noClasses().that().resideInAPackage(base + ".shared..").should().dependOnClassesThat()
				.resideInAPackage(base + ".modules..").allowEmptyShould(true);
	}

	static ArchRule domainIsFreeOfFrameworks(String base) {
		return noClasses().that().resideInAPackage(base + ".modules..domain..").should().dependOnClassesThat(
				resideInAnyPackage("org.springframework..", "jakarta.persistence..", "org.hibernate..",
						"com.fasterxml.jackson..", base + ".modules..application..", base + ".modules..infrastructure..",
						base + ".modules..presentation..")).allowEmptyShould(true);
	}

	static ArchRule applicationDoesNotDependOnAdapters(String base) {
		return noClasses().that().resideInAPackage(base + ".modules..application..").should().dependOnClassesThat(
				resideInAnyPackage(base + ".modules..infrastructure..", base + ".modules..presentation.."))
				.allowEmptyShould(true);
	}

	static ArchRule infrastructureDoesNotDependOnPresentation(String base) {
		return noClasses().that().resideInAPackage(base + ".modules..infrastructure..").should()
				.dependOnClassesThat().resideInAPackage(base + ".modules..presentation..").allowEmptyShould(true);
	}

	/** Controllers hold no business logic and never touch persistence or the domain model: they call use cases. */
	static ArchRule presentationOnlyUsesApplicationLayer(String base) {
		return noClasses().that().resideInAPackage(base + ".modules..presentation..").should().dependOnClassesThat(
				resideInAnyPackage(base + ".modules..domain..", base + ".modules..infrastructure..", "jakarta.persistence..",
						"org.springframework.data..", "org.springframework.jdbc..")).allowEmptyShould(true);
	}

	/** JPA entities are persistence details: kept in infrastructure and never exposed through the API. */
	static ArchRule entitiesLiveInPersistenceAndAreNeverExposed(String base) {
		return classes().that().areAnnotatedWith(Entity.class).should()
				.resideInAPackage(base + ".modules..infrastructure.persistence.entity..").allowEmptyShould(true);
	}

	static ArchRule noEntityIsUsedByAController(String base) {
		return noClasses().that().areAnnotatedWith(RestController.class).should().dependOnClassesThat()
				.areAnnotatedWith(Entity.class).allowEmptyShould(true);
	}

	/**
	 * Every HTTP handler states its authorization policy, either on the method or on the class
	 * (deny by default; HCP-ARCH-003 section 31.4: no endpoint ships without one).
	 */
	static ArchRule everyEndpointDeclaresAnAuthorizationPolicy() {
		return methods().that().areDeclaredInClassesThat().areAnnotatedWith(RestController.class).and()
				.areMetaAnnotatedWith(RequestMapping.class).should().beAnnotatedWith(PreAuthorize.class).orShould()
				.beDeclaredInClassesThat().areAnnotatedWith(PreAuthorize.class).allowEmptyShould(true);
	}

	/**
	 * Every REST controller is mounted under a versioned base path such as {@code /api/v1} (API versioning rule:
	 * a breaking change gets a new version, never a silent change to an existing one).
	 */
	static ArchRule everyControllerIsUnderAVersionedPath() {
		return classes().that().areAnnotatedWith(RestController.class).should(new ArchCondition<JavaClass>(
				"be mounted under a versioned path such as /api/v1") {
			@Override
			public void check(JavaClass controller, ConditionEvents events) {
				String[] paths = controller.isAnnotatedWith(RequestMapping.class)
						? controller.getAnnotationOfType(RequestMapping.class).value() : new String[0];
				boolean versioned = paths.length > 0 && java.util.Arrays.stream(paths).allMatch(
						path -> path.matches("^/api/v[1-9][0-9]*(/.*)?$"));
				if (!versioned) {
					events.add(SimpleConditionEvent.violated(controller, controller.getName()
							+ " is not mounted under /api/v<N>"));
				}
			}
		}).allowEmptyShould(true);
	}

	private static String moduleOf(Pattern pattern, JavaClass javaClass) {
		Matcher matcher = pattern.matcher(javaClass.getName());
		return matcher.matches() ? matcher.group(1) : null;
	}
}
