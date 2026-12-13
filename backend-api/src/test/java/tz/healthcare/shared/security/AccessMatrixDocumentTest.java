package tz.healthcare.shared.security;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.stream.Collectors;

import org.junit.jupiter.api.Test;

/**
 * docs/security/ACCESS_RIGHTS_MATRIX.md is generated from {@link AccessMatrix}, so it cannot say something the code
 * does not. Run with {@code -Daccess.matrix.write=true} to regenerate it after a deliberate change.
 */
class AccessMatrixDocumentTest {

	private static final Path DOCUMENT = Path.of("..", "docs", "security", "ACCESS_RIGHTS_MATRIX.md");

	@Test
	void theDocument_matchesTheCode() throws IOException {
		String expected = render();
		if (Boolean.getBoolean("access.matrix.write")) {
			Files.writeString(DOCUMENT, expected, StandardCharsets.UTF_8);
		}
		assertThat(Files.readString(DOCUMENT, StandardCharsets.UTF_8))
				.as("run with -Daccess.matrix.write=true to regenerate " + DOCUMENT)
				.isEqualTo(expected);
	}

	static String render() {
		StringBuilder out = new StringBuilder();
		out.append("# Access rights matrix\n\n")
				.append("Generated from `AccessMatrix.java`. Do not edit by hand: `AccessMatrixDocumentTest` fails if this file ")
				.append("and the code differ. Design and reasons: [ROLES_THREAT_MODEL.md](ROLES_THREAT_MODEL.md).\n\n")
				.append("Yes means the holder has the permission. For anything on patient data the permission is only ")
				.append("the first condition: the scope column says what else must be true. Default deny: anything not ")
				.append("ticked is refused.\n\n");
		List<String> holders = AccessMatrix.holders();
		for (String kind : List.of("PLATFORM", "PROFESSION", "FACILITY", "PATIENT")) {
			List<String> group = holders.stream().filter(h -> h.equals(kind) || h.startsWith(kind + ":")).toList();
			out.append("## ").append(title(kind)).append("\n\n");
			out.append("| Permission | Scope | Clinical |");
			group.forEach(h -> out.append(' ').append(label(h)).append(" |"));
			out.append("\n|---|---|---|");
			group.forEach(h -> out.append("---|"));
			out.append('\n');
			for (Permission p : Permission.values()) {
				List<String> row = new ArrayList<>();
				boolean any = false;
				for (String h : group) {
					boolean has = AccessMatrix.of(h).contains(p);
					any |= has;
					row.add(has ? "yes" : "");
				}
				if (any) {
					out.append("| `").append(p.name()).append("` | ").append(p.scope().name().toLowerCase().replace('_', ' '))
							.append(" | ").append(p.clinical() ? "yes" : "").append(" | ")
							.append(row.stream().collect(Collectors.joining(" | "))).append(" |\n");
				}
			}
			out.append('\n');
		}
		return out.toString();
	}

	private static String title(String kind) {
		return switch (kind) {
			case "PLATFORM" -> "Platform roles (held in the database, valid only with a second factor)";
			case "PROFESSION" -> "Professions (verified professionals)";
			case "FACILITY" -> "Facility roles (valid only inside the facility of the membership)";
			default -> "Patient";
		};
	}

	private static String label(String holder) {
		int colon = holder.indexOf(':');
		return (colon < 0 ? holder : holder.substring(colon + 1)).toLowerCase().replace('_', ' ');
	}
}
