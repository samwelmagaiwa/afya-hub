package tz.healthcare.architecture;

import static com.tngtech.archunit.library.GeneralCodingRules.NO_CLASSES_SHOULD_ACCESS_STANDARD_STREAMS;
import static com.tngtech.archunit.library.GeneralCodingRules.NO_CLASSES_SHOULD_USE_FIELD_INJECTION;
import static com.tngtech.archunit.library.GeneralCodingRules.NO_CLASSES_SHOULD_USE_JAVA_UTIL_LOGGING;

import com.tngtech.archunit.core.importer.ImportOption;
import com.tngtech.archunit.junit.AnalyzeClasses;
import com.tngtech.archunit.junit.ArchTest;
import com.tngtech.archunit.lang.ArchRule;

/** Applies the architecture rules to the production code. A violation fails the build. */
@AnalyzeClasses(packages = "tz.healthcare", importOptions = ImportOption.DoNotIncludeTests.class)
class ArchitectureTest {

	private static final String BASE = "tz.healthcare";

	@ArchTest
	static final ArchRule modulesAreIndependent = ArchitectureRules.modulesAreIndependent(BASE);

	@ArchTest
	static final ArchRule sharedCodeDoesNotDependOnModules = ArchitectureRules.sharedCodeDoesNotDependOnModules(BASE);

	@ArchTest
	static final ArchRule domainIsFreeOfFrameworks = ArchitectureRules.domainIsFreeOfFrameworks(BASE);

	@ArchTest
	static final ArchRule applicationDoesNotDependOnAdapters = ArchitectureRules.applicationDoesNotDependOnAdapters(BASE);

	@ArchTest
	static final ArchRule infrastructureDoesNotDependOnPresentation = ArchitectureRules
			.infrastructureDoesNotDependOnPresentation(BASE);

	@ArchTest
	static final ArchRule presentationOnlyUsesApplicationLayer = ArchitectureRules.presentationOnlyUsesApplicationLayer(BASE);

	@ArchTest
	static final ArchRule entitiesLiveInPersistence = ArchitectureRules.entitiesLiveInPersistenceAndAreNeverExposed(BASE);

	@ArchTest
	static final ArchRule noEntityIsUsedByAController = ArchitectureRules.noEntityIsUsedByAController(BASE);

	@ArchTest
	static final ArchRule everyEndpointDeclaresAnAuthorizationPolicy = ArchitectureRules
			.everyEndpointDeclaresAnAuthorizationPolicy();

	@ArchTest
	static final ArchRule everyControllerIsUnderAVersionedPath = ArchitectureRules.everyControllerIsUnderAVersionedPath();

	@ArchTest
	static final ArchRule noFieldInjection = NO_CLASSES_SHOULD_USE_FIELD_INJECTION;

	@ArchTest
	static final ArchRule noStandardStreams = NO_CLASSES_SHOULD_ACCESS_STANDARD_STREAMS;

	@ArchTest
	static final ArchRule noJavaUtilLogging = NO_CLASSES_SHOULD_USE_JAVA_UTIL_LOGGING;

}
