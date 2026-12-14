import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'json_helpers.dart';

@immutable
class ServiceOffer {
  const ServiceOffer({required this.family, required this.modes});

  factory ServiceOffer.fromJson(Json j) => ServiceOffer(
        family: ServiceFamily.parse(j['family']),
        modes: (j['modes'] as List? ?? const []).map(ServiceMode.parse).toList(growable: false),
      );

  final ServiceFamily family;
  final List<ServiceMode> modes;
}

@immutable
class FacilityResult {
  const FacilityResult({
    required this.id,
    required this.name,
    required this.type,
    required this.addressText,
    required this.distanceKm,
    required this.services,
    this.openNow,
  });

  factory FacilityResult.fromJson(Json j) => FacilityResult(
        id: reqString(j, 'id'),
        name: reqString(j, 'name'),
        type: FacilityType.parse(j['type']),
        addressText: reqString(j, 'addressText'),
        distanceKm: reqDouble(j, 'distanceKm'),
        openNow: optBool(j, 'openNow'),
        services: objectList(j, 'services', ServiceOffer.fromJson),
      );

  final String id;
  final String name;
  final FacilityType type;
  final String addressText;
  final double distanceKm;

  /// Null when the facility has published no opening hours.
  final bool? openNow;

  /// The facility's own claims.
  final List<ServiceOffer> services;
}

@immutable
class ProviderFacility {
  const ProviderFacility({
    required this.id,
    required this.name,
    required this.type,
    required this.addressText,
    required this.distanceKm,
    this.openNow,
  });

  factory ProviderFacility.fromJson(Json j) => ProviderFacility(
        id: reqString(j, 'id'),
        name: reqString(j, 'name'),
        type: FacilityType.parse(j['type']),
        addressText: reqString(j, 'addressText'),
        distanceKm: reqDouble(j, 'distanceKm'),
        openNow: optBool(j, 'openNow'),
      );

  final String id;
  final String name;
  final FacilityType type;
  final String addressText;
  final double distanceKm;
  final bool? openNow;
}

@immutable
class ProviderResult {
  const ProviderResult({
    required this.providerId,
    required this.displayName,
    required this.profession,
    required this.facility,
    this.roleAtFacility,
  });

  factory ProviderResult.fromJson(Json j) => ProviderResult(
        providerId: reqString(j, 'providerId'),
        displayName: reqString(j, 'displayName'),
        profession: Profession.parse(j['profession']),
        roleAtFacility: optString(j, 'roleAtFacility'),
        facility: ProviderFacility.fromJson(reqObject(j, 'facility')),
      );

  /// Opaque; the API identifies the provider by this, never by an account id.
  final String providerId;
  final String displayName;
  final Profession profession;
  final String? roleAtFacility;
  final ProviderFacility facility;
}

@immutable
class SearchResult<T> {
  const SearchResult({required this.items, required this.searchedRadiusKm, required this.expanded});

  final List<T> items;
  final int searchedRadiusKm;
  final bool expanded;
}

@immutable
class OpenSlot {
  const OpenSlot({
    required this.id,
    required this.facilityId,
    required this.facilityName,
    required this.family,
    required this.mode,
    required this.startsAt,
    required this.endsAt,
    this.equipmentModel,
  });

  factory OpenSlot.fromJson(Json j) => OpenSlot(
        id: reqString(j, 'id'),
        facilityId: reqString(j, 'facilityId'),
        facilityName: reqString(j, 'facilityName'),
        family: ServiceFamily.parse(j['family']),
        mode: ServiceMode.parse(j['mode']),
        equipmentModel: j['equipmentModel'] == null ? null : EquipmentModel.parse(j['equipmentModel']),
        startsAt: reqDateTime(j, 'startsAt'),
        endsAt: reqDateTime(j, 'endsAt'),
      );

  final String id;
  final String facilityId;
  final String facilityName;
  final ServiceFamily family;
  final ServiceMode mode;

  /// Set for a home visit: who brings the equipment. The patient must acknowledge it when booking.
  final EquipmentModel? equipmentModel;
  final DateTime startsAt;
  final DateTime endsAt;

  bool get isHomeVisit => mode == ServiceMode.homeVisit;
}
