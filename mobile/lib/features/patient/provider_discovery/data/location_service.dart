import 'package:geolocator/geolocator.dart';

import 'discovery_repository.dart';

/// A named place the person can pick when they do not want to share the phone's location.
class NamedPlace {
  const NamedPlace(this.key, this.place);

  /// Stable key; the screen translates it.
  final String key;
  final SearchPlace place;
}

/// Public city-centre coordinates. They are not personal data.
const namedPlaces = <NamedPlace>[
  NamedPlace('dar', SearchPlace(-6.7924, 39.2083)),
  NamedPlace('dodoma', SearchPlace(-6.1630, 35.7516)),
  NamedPlace('arusha', SearchPlace(-3.3869, 36.6830)),
  NamedPlace('mwanza', SearchPlace(-2.5164, 32.9175)),
  NamedPlace('mbeya', SearchPlace(-8.9094, 33.4606)),
  NamedPlace('zanzibar', SearchPlace(-6.1659, 39.2026)),
];

enum LocationOutcome { ok, denied, deniedForever, serviceOff, failed }

class LocationResult {
  const LocationResult(this.outcome, [this.place]);
  final LocationOutcome outcome;
  final SearchPlace? place;
}

/// The phone's position, asked for only when the person taps "use my location". Coarse accuracy is enough for
/// a search ring of 5 km or more. The position is passed to one request and is never stored or logged.
abstract class LocationService {
  Future<LocationResult> currentPlace();
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<LocationResult> currentPlace() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult(LocationOutcome.serviceOff);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(LocationOutcome.deniedForever);
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult(LocationOutcome.denied);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 15)),
      );
      return LocationResult(LocationOutcome.ok, SearchPlace(p.latitude, p.longitude));
    } on Object {
      return const LocationResult(LocationOutcome.failed);
    }
  }
}
