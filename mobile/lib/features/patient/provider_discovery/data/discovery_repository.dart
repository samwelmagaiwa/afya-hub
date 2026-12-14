import '../../../../core/constants/east_africa_time.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/discovery_models.dart';
import '../../../../shared/models/json_helpers.dart';

/// Where to search around. Used for one request and never stored, logged or sent anywhere else.
class SearchPlace {
  const SearchPlace(this.latitude, this.longitude);
  final double latitude;
  final double longitude;
}

/// What the person asked for. All fields map to query parameters of the discovery endpoints.
class DiscoveryQuery {
  const DiscoveryQuery({
    required this.place,
    this.service,
    this.mode,
    this.profession,
    this.openNow = false,
    this.radiusKm,
    this.text,
  });

  final SearchPlace place;
  final ServiceFamily? service;
  final ServiceMode? mode;
  final Profession? profession;
  final bool openNow;
  final int? radiusKm;

  /// Part of a facility name (3 to 60 characters). Used by the facility search only.
  final String? text;

  Map<String, String?> _common() => {
        'lat': place.latitude.toStringAsFixed(5),
        'lon': place.longitude.toStringAsFixed(5),
        'service': service?.wire,
        // `mode` needs `service`, so it is only sent with one.
        'mode': service == null ? null : mode?.wire,
        'open_now': openNow ? 'true' : null,
        'radius_km': radiusKm?.toString(),
        'size': '30',
      };
}

class DiscoveryRepository {
  DiscoveryRepository(this._api);
  final ApiClient _api;

  Future<SearchResult<ProviderResult>> providers(DiscoveryQuery q) async {
    return _api.getObject(
      '/api/v1/discovery/providers',
      (j) => _result(j, ProviderResult.fromJson),
      query: {...q._common(), 'profession': q.profession?.wire},
    );
  }

  Future<SearchResult<FacilityResult>> facilities(DiscoveryQuery q) async {
    final text = q.text?.trim();
    return _api.getObject(
      '/api/v1/discovery/facilities',
      (j) => _result(j, FacilityResult.fromJson),
      query: {...q._common(), 'q': (text != null && text.length >= 3) ? text : null},
    );
  }

  /// Open slots of one provider found through discovery, in time order, at most 31 days.
  Future<List<OpenSlot>> slots(
    String providerId, {
    required DateTime from,
    required DateTime to,
    String? facilityId,
    ServiceMode? mode,
  }) async {
    return _api.getObject(
      '/api/v1/discovery/providers/$providerId/slots',
      (j) => objectList(j, 'items', OpenSlot.fromJson),
      query: {
        'from': isoWithEat(from),
        'to': isoWithEat(to),
        'facilityId': facilityId,
        'mode': mode?.wire,
        'size': '100',
      },
    );
  }

  SearchResult<T> _result<T>(Json json, T Function(Json) parse) => SearchResult(
        items: objectList(json, 'items', parse),
        searchedRadiusKm: reqInt(json, 'searchedRadiusKm'),
        expanded: reqBool(json, 'expanded'),
      );
}
