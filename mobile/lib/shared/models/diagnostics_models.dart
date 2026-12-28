import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'json_helpers.dart';

/// A listed test or examination with what a particular facility charges for it.
@immutable
class Offering {
  const Offering({required this.id, required this.name, required this.detail, this.preparation, required this.priceTzs});

  factory Offering.lab(Json j) {
    final test = reqObject(j, 'test');
    return Offering(
      id: reqString(test, 'id'),
      name: reqString(test, 'name'),
      detail: reqString(test, 'specimenType'),
      preparation: optString(test, 'preparation'),
      priceTzs: reqInt(j, 'priceTzs'),
    );
  }

  factory Offering.imaging(Json j) {
    final examination = reqObject(j, 'examination');
    return Offering(
      id: reqString(examination, 'id'),
      name: reqString(examination, 'name'),
      detail: reqString(examination, 'modality'),
      preparation: optString(examination, 'preparation'),
      priceTzs: reqInt(j, 'priceTzs'),
    );
  }

  final String id;
  final String name;
  final String detail;
  final String? preparation;
  final int priceTzs;
}

/// One measured thing, with the unit and reference range the laboratory stated.
@immutable
class LabValue {
  const LabValue({required this.analyte, required this.value, this.unit, this.referenceRange});

  factory LabValue.fromJson(Json j) => LabValue(
    analyte: reqString(j, 'analyte'),
    value: reqString(j, 'value'),
    unit: optString(j, 'unit'),
    referenceRange: optString(j, 'referenceRange'),
  );

  final String analyte;
  final String value;
  final String? unit;
  final String? referenceRange;

  Map<String, Object> toJson() => {
    'analyte': analyte,
    'value': value,
    'unit': ?unit,
    'referenceRange': ?referenceRange,
  };
}

@immutable
class LabResult {
  const LabResult({
    required this.version,
    required this.values,
    required this.critical,
    required this.authorised,
    required this.acknowledged,
    this.correctionReason,
  });

  factory LabResult.fromJson(Json j) => LabResult(
    version: reqInt(j, 'version'),
    values: objectList(j, 'values', LabValue.fromJson),
    critical: reqBool(j, 'critical'),
    authorised: reqBool(j, 'authorised'),
    acknowledged: reqBool(j, 'acknowledged'),
    correctionReason: optString(j, 'correctionReason'),
  );

  final int version;
  final List<LabValue> values;
  final bool critical;
  final bool authorised;
  final bool acknowledged;
  final String? correctionReason;
}

@immutable
class LabOrderTest {
  const LabOrderTest({required this.testId, required this.name, this.result});

  factory LabOrderTest.fromJson(Json j) => LabOrderTest(
    testId: reqString(j, 'testId'),
    name: reqString(j, 'name'),
    result: j['result'] == null ? null : LabResult.fromJson(reqObject(j, 'result')),
  );

  final String testId;
  final String name;

  /// Null until this reader may see one.
  final LabResult? result;
}

@immutable
class LabSpecimen {
  const LabSpecimen({required this.id, required this.accession, required this.state});

  factory LabSpecimen.fromJson(Json j) =>
      LabSpecimen(id: reqString(j, 'id'), accession: reqString(j, 'accession'), state: reqString(j, 'state'));

  final String id;
  final String accession;

  /// `COLLECTED`, `RECEIVED` or `REJECTED`.
  final String state;
}

/// A referral for laboratory tests. The patient is a Patient ID. Nothing of it is kept on the phone.
@immutable
class LabOrder {
  const LabOrder({
    required this.id,
    this.laboratoryName,
    required this.patientId,
    required this.clinicianName,
    required this.status,
    required this.createdAt,
    required this.specimens,
    required this.tests,
  });

  factory LabOrder.fromJson(Json j) => LabOrder(
    id: reqString(j, 'id'),
    laboratoryName: optString(j, 'laboratoryName'),
    patientId: reqString(j, 'patientId'),
    clinicianName: reqString(j, 'clinicianName'),
    status: LabOrderStatus.parse(j['status']),
    createdAt: reqDateTime(j, 'createdAt'),
    specimens: objectList(j, 'specimens', LabSpecimen.fromJson),
    tests: objectList(j, 'tests', LabOrderTest.fromJson),
  );

  final String id;
  final String? laboratoryName;
  final String patientId;
  final String clinicianName;
  final LabOrderStatus status;
  final DateTime createdAt;
  final List<LabSpecimen> specimens;
  final List<LabOrderTest> tests;
}

@immutable
class ImagingReport {
  const ImagingReport({
    required this.version,
    required this.studyId,
    required this.findings,
    required this.conclusion,
    required this.critical,
    required this.acknowledged,
    required this.reporterName,
  });

  factory ImagingReport.fromJson(Json j) {
    final content = reqObject(j, 'content');
    return ImagingReport(
      version: reqInt(j, 'version'),
      studyId: reqString(content, 'studyId'),
      findings: reqString(content, 'findings'),
      conclusion: reqString(content, 'conclusion'),
      critical: reqBool(j, 'critical'),
      acknowledged: reqBool(j, 'acknowledged'),
      reporterName: reqString(j, 'reporterName'),
    );
  }

  final int version;
  final String studyId;
  final String findings;
  final String conclusion;
  final bool critical;
  final bool acknowledged;
  final String reporterName;
}

@immutable
class ImagingOrder {
  const ImagingOrder({
    required this.id,
    this.centreName,
    required this.patientId,
    required this.clinicianName,
    required this.examinationName,
    this.preparation,
    required this.status,
    required this.createdAt,
    this.scheduledFor,
    this.report,
  });

  factory ImagingOrder.fromJson(Json j) {
    final examination = reqObject(j, 'examination');
    return ImagingOrder(
      id: reqString(j, 'id'),
      centreName: optString(j, 'centreName'),
      patientId: reqString(j, 'patientId'),
      clinicianName: reqString(j, 'clinicianName'),
      examinationName: reqString(examination, 'name'),
      preparation: optString(examination, 'preparation'),
      status: ImagingOrderStatus.parse(j['status']),
      createdAt: reqDateTime(j, 'createdAt'),
      scheduledFor: optDateTime(j, 'scheduledFor'),
      report: j['report'] == null ? null : ImagingReport.fromJson(reqObject(j, 'report')),
    );
  }

  final String id;
  final String? centreName;
  final String patientId;
  final String clinicianName;
  final String examinationName;
  final String? preparation;
  final ImagingOrderStatus status;
  final DateTime createdAt;
  final DateTime? scheduledFor;

  /// Null until this reader may see one.
  final ImagingReport? report;
}
