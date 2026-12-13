package tz.healthcare.api;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.io.InputStream;
import java.lang.reflect.Method;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Map;
import java.util.Set;
import java.util.TreeSet;
import java.util.regex.Pattern;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.AnnotatedBeanDefinition;
import org.springframework.context.annotation.ClassPathScanningCandidateComponentProvider;
import org.springframework.core.annotation.AnnotatedElementUtils;
import org.springframework.core.type.filter.AnnotationTypeFilter;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.yaml.snakeyaml.Yaml;

/**
 * Keeps the published API document (docs/api/openapi-v1.yaml) honest: every route in the code is in the document and
 * every route in the document is in the code, with the same method, so the document cannot silently drift. Also
 * checks the rules the document promises: every operation says who may call it and what an unauthorised caller gets.
 */
class OpenApiDocumentTest {

	private static final Path DOCUMENT = Path.of("..", "docs", "api", "openapi-v1.yaml");
	private static final Pattern VARIABLE = Pattern.compile("\\{[^}]+}");

	@Test
	void documentAndControllersDescribeTheSameRoutes() throws Exception {
		Set<String> documented = documentedRoutes();
		Set<String> code = codeRoutes();
		Set<String> missingFromDocument = new TreeSet<>(code);
		missingFromDocument.removeAll(documented);
		Set<String> missingFromCode = new TreeSet<>(documented);
		missingFromCode.removeAll(code);
		assertThat(missingFromDocument).as("routes in the code but not in the document").isEmpty();
		assertThat(missingFromCode).as("routes in the document but not in the code").isEmpty();
	}

	@Test
	@SuppressWarnings("unchecked")
	void everyOperationHasIdAndSummary_andProtectedOnesDeclareUnauthorised() throws Exception {
		Map<String, Object> doc = load();
		Map<String, Object> paths = (Map<String, Object>) doc.get("paths");
		Set<String> ids = new TreeSet<>();
		for (var path : paths.entrySet()) {
			for (var op : ((Map<String, Object>) path.getValue()).entrySet()) {
				if (!Set.of("get", "post", "put", "delete", "patch").contains(op.getKey())) {
					continue;
				}
				Map<String, Object> operation = (Map<String, Object>) op.getValue();
				String where = op.getKey() + " " + path.getKey();
				assertThat(operation.get("operationId")).as("operationId of " + where).isNotNull();
				assertThat(ids.add((String) operation.get("operationId"))).as("unique operationId " + where).isTrue();
				assertThat(operation.get("summary")).as("summary of " + where).isNotNull();
				boolean isPublic = operation.get("security") instanceof java.util.List<?> l && l.isEmpty();
				Map<String, Object> responses = (Map<String, Object>) operation.get("responses");
				if (!isPublic) {
					assertThat(responses).as("401 on " + where).containsKey("401");
				}
				if (where.contains("/admin/") || where.contains("/audit/")) {
					assertThat(operation.get("x-required-roles")).as("roles on " + where).isNotNull();
					assertThat(responses).as("403 on " + where).containsKey("403");
				}
			}
		}
	}

	@Test
	@SuppressWarnings("unchecked")
	void everyRequestBodyRejectsUnknownFields() throws Exception {
		Map<String, Object> doc = load();
		Map<String, Object> schemas = (Map<String, Object>) ((Map<String, Object>) doc.get("components")).get("schemas");
		for (var schema : schemas.entrySet()) {
			if (schema.getKey().endsWith("Request")) {
				assertThat(((Map<String, Object>) schema.getValue()).get("additionalProperties"))
						.as("additionalProperties of " + schema.getKey()).isEqualTo(false);
			}
		}
	}

	private static Set<String> documentedRoutes() throws IOException {
		Set<String> routes = new TreeSet<>();
		@SuppressWarnings("unchecked")
		Map<String, Object> paths = (Map<String, Object>) load().get("paths");
		for (var path : paths.entrySet()) {
			@SuppressWarnings("unchecked")
			Map<String, Object> item = (Map<String, Object>) path.getValue();
			for (String method : item.keySet()) {
				if (Set.of("get", "post", "put", "delete", "patch").contains(method)) {
					routes.add(method.toUpperCase() + " " + VARIABLE.matcher(path.getKey()).replaceAll("{}"));
				}
			}
		}
		return routes;
	}

	private static Set<String> codeRoutes() throws ClassNotFoundException {
		var scanner = new ClassPathScanningCandidateComponentProvider(false) {
			@Override
			protected boolean isCandidateComponent(AnnotatedBeanDefinition definition) {
				return true;
			}
		};
		scanner.addIncludeFilter(new AnnotationTypeFilter(RestController.class));
		Set<String> routes = new TreeSet<>();
		for (var bean : scanner.findCandidateComponents("tz.healthcare")) {
			Class<?> controller = Class.forName(bean.getBeanClassName());
			if (controller.getName().contains("Test")) {
				continue; // helper controllers declared inside test classes are not part of the API
			}
			RequestMapping base = AnnotatedElementUtils.findMergedAnnotation(controller, RequestMapping.class);
			String prefix = base == null || base.value().length == 0 ? "" : base.value()[0];
			for (Method method : controller.getDeclaredMethods()) {
				RequestMapping mapping = AnnotatedElementUtils.findMergedAnnotation(method, RequestMapping.class);
				if (mapping != null) {
					String suffix = mapping.value().length == 0 ? "" : mapping.value()[0];
					routes.add(mapping.method()[0].name() + " " + VARIABLE.matcher(prefix + suffix).replaceAll("{}"));
				}
			}
		}
		return routes;
	}

	private static Map<String, Object> load() throws IOException {
		try (InputStream in = Files.newInputStream(DOCUMENT)) {
			return new Yaml().load(in);
		}
	}
}
