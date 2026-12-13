package tz.healthcare.modules.discovery.application.service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;
import org.springframework.stereotype.Service;

import tz.healthcare.modules.discovery.application.dto.DiscoveryDtos.ClaimedService;
import tz.healthcare.modules.discovery.application.dto.DiscoveryDtos.FacilityRef;
import tz.healthcare.modules.discovery.application.dto.DiscoveryDtos.FacilityResult;
import tz.healthcare.modules.discovery.application.dto.DiscoveryDtos.ProviderResult;
import tz.healthcare.modules.discovery.application.dto.DiscoveryDtos.SearchQuery;
import tz.healthcare.modules.discovery.application.dto.DiscoveryDtos.SearchResult;
import tz.healthcare.shared.error.DomainExceptions.RuleViolation;
import tz.healthcare.shared.model.ServiceFamily;
import tz.healthcare.shared.model.ServiceMode;
import tz.healthcare.shared.ports.FacilityDirectory;
import tz.healthcare.shared.ports.FacilityDirectory.Affiliate;
import tz.healthcare.shared.ports.FacilityDirectory.FacilityHit;
import tz.healthcare.shared.ports.ProfessionalCatalogue;
import tz.healthcare.shared.ports.ProfessionalCatalogue.Discoverable;
import tz.healthcare.shared.validation.PlainText;

/**
 * Finds verified facilities and professionals near a point (HCP-PRD-001 section 8, HCP-ARCH-003 section 22.2).
 *
 * <p>Nearest first, widening through fixed rings only while nothing is found. The point and the filter are used for
 * the call and then dropped: nothing here stores, logs or audits where someone searched or what for
 * (docs/security/PHASE2_DISCOVERY_THREAT_MODEL.md, S9). Hidden is the same as missing: a facility that is not
 * verified never appears and the response does not say why.
 */
@Service
@EnableConfigurationProperties(DiscoveryService.Properties.class)
public class DiscoveryService {

	/** The largest ring that can ever be configured, so a setting cannot make one call cover the whole country. */
	static final int RING_CEILING_KM = 500;

	/** How many facilities are looked at per ring when searching for professionals. */
	private static final int FACILITY_SCAN_LIMIT = 100;

	@ConfigurationProperties(prefix = "afya.discovery")
	public record Properties(@DefaultValue({ "5", "10", "20", "50" }) List<Integer> ringsKm,
			@DefaultValue("1") int minResults, @DefaultValue("50") int maxResults) {
	}

	private final FacilityDirectory facilities;
	private final ProfessionalCatalogue professionals;
	private final List<Integer> rings;
	private final int minResults;
	private final int maxResults;

	public DiscoveryService(FacilityDirectory facilities, ProfessionalCatalogue professionals, Properties properties) {
		this.facilities = facilities;
		this.professionals = professionals;
		List<Integer> sorted = properties.ringsKm().stream().sorted().distinct().toList();
		if (sorted.isEmpty() || sorted.getFirst() < 1 || sorted.getLast() > RING_CEILING_KM) {
			throw new IllegalStateException(
					"afya.discovery.rings-km must hold values from 1 to " + RING_CEILING_KM + " kilometres");
		}
		if (properties.minResults() < 1 || properties.maxResults() < 1 || properties.maxResults() > 50) {
			throw new IllegalStateException("afya.discovery.min-results and max-results are out of range");
		}
		this.rings = sorted;
		this.minResults = properties.minResults();
		this.maxResults = properties.maxResults();
	}

	public SearchResult<FacilityResult> facilities(SearchQuery q) {
		Checked c = check(q);
		return widen(c, ring -> {
			List<FacilityHit> hits = facilities.findVerifiedNear(q.latitude(), q.longitude(), ring * 1000, c.filter,
					c.size);
			return hits.stream().map(DiscoveryService::result).toList();
		});
	}

	public SearchResult<ProviderResult> providers(SearchQuery q) {
		Checked c = check(q);
		String profession = q.profession() == null ? null : q.profession();
		return widen(c, ring -> {
			List<FacilityHit> hits = facilities.findVerifiedNear(q.latitude(), q.longitude(), ring * 1000, c.filter,
					FACILITY_SCAN_LIMIT);
			if (hits.isEmpty()) {
				return List.<ProviderResult>of();
			}
			Map<UUID, FacilityHit> byId = hits.stream()
					.collect(Collectors.toMap(FacilityHit::id, h -> h, (a, b) -> a, LinkedHashMap::new));
			List<Affiliate> affiliates = facilities.approvedAffiliates(byId.keySet());
			Set<UUID> ids = affiliates.stream().map(Affiliate::professionalId).collect(Collectors.toSet());
			Map<UUID, Discoverable> shown = professionals.findDiscoverable(ids, profession).stream()
					.collect(Collectors.toMap(Discoverable::professionalId, d -> d, (a, b) -> a));
			List<ProviderResult> out = new ArrayList<>();
			Set<String> seen = new HashSet<>();
			for (Affiliate a : affiliates) {
				Discoverable d = shown.get(a.professionalId());
				FacilityHit h = byId.get(a.facilityId());
				if (d == null || h == null || !seen.add(a.professionalId() + "/" + a.facilityId())) {
					continue;
				}
				out.add(new ProviderResult(d.professionalId(), d.displayName(), d.professionCode(), d.jurisdiction(),
						a.roleAtFacility(), true,
						new FacilityRef(h.id(), h.name(), h.type(), h.addressText(), km(h.distanceMeters()),
								h.openNow())));
			}
			out.sort(Comparator.comparing((ProviderResult p) -> !Boolean.TRUE.equals(p.facility().openNow()))
					.thenComparingDouble(p -> p.facility().distanceKm()).thenComparing(ProviderResult::displayName)
					.thenComparing(ProviderResult::providerId));
			return out.size() > c.size ? List.copyOf(out.subList(0, c.size)) : List.copyOf(out);
		});
	}

	// ---- the ring policy ----

	private <T> SearchResult<T> widen(Checked c, java.util.function.IntFunction<List<T>> search) {
		int start = 0;
		while (start < rings.size() && rings.get(start) < c.radiusKm) {
			start++;
		}
		if (start == rings.size()) {
			throw new RuleViolation("The search radius is larger than the platform allows.");
		}
		List<T> found = List.of();
		int used = rings.get(start);
		for (int i = start; i < rings.size(); i++) {
			used = rings.get(i);
			found = search.apply(used);
			if (found.size() >= minResults) {
				break;
			}
		}
		return new SearchResult<>(found, used, used != rings.get(start));
	}

	private record Checked(int radiusKm, int size, FacilityDirectory.Filter filter) {
	}

	private Checked check(SearchQuery q) {
		if (!Double.isFinite(q.latitude()) || !Double.isFinite(q.longitude()) || q.latitude() < -90
				|| q.latitude() > 90 || q.longitude() < -180 || q.longitude() > 180) {
			throw new RuleViolation("The location is not valid.");
		}
		int radius = q.radiusKm() == null ? rings.getFirst() : q.radiusKm();
		if (radius < 1) {
			throw new RuleViolation("The search radius is not valid.");
		}
		int size = Math.max(1, Math.min(q.size(), maxResults));
		ServiceFamily service = q.service() == null ? null : parse(ServiceFamily.class, q.service(), "service");
		ServiceMode mode = q.mode() == null ? null : parse(ServiceMode.class, q.mode(), "mode");
		if (mode != null && service == null) {
			throw new RuleViolation("A delivery mode needs a service.");
		}
		String type = q.type() == null ? null : q.type();
		String like = null;
		if (q.text() != null && !q.text().isBlank()) {
			String text = PlainText.check(q.text().strip());
			if (text.length() < 3 || text.length() > 60) {
				throw new RuleViolation("Search text must be 3 to 60 characters.");
			}
			like = escapeLike(text.toLowerCase(java.util.Locale.ROOT));
		}
		return new Checked(radius, size, new FacilityDirectory.Filter(service, mode, type, like,
				Boolean.TRUE.equals(q.openNow())));
	}

	private static <E extends Enum<E>> E parse(Class<E> type, String value, String name) {
		try {
			return Enum.valueOf(type, value);
		}
		catch (IllegalArgumentException ex) {
			throw new RuleViolation("The " + name + " is not valid.");
		}
	}

	/** Makes a user's text literal for a LIKE pattern, so % and _ cannot widen the search. */
	static String escapeLike(String text) {
		return text.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
	}

	/** Rounded to 0.1 km so a precise distance from chosen points cannot pin a location down. */
	static double km(double meters) {
		return Math.round(meters / 100.0) / 10.0;
	}

	private static FacilityResult result(FacilityHit h) {
		List<ClaimedService> services = h.services().entrySet().stream()
				.sorted(Map.Entry.comparingByKey())
				.map(e -> new ClaimedService(e.getKey().name(), e.getValue().stream().sorted().map(Enum::name).toList()))
				.toList();
		return new FacilityResult(h.id(), h.name(), h.type(), h.jurisdiction(), h.addressText(), h.latitude(),
				h.longitude(), km(h.distanceMeters()), h.openNow(), true, services);
	}
}
