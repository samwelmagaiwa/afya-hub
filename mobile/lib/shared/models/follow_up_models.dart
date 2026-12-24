import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'json_helpers.dart';

/// One question of a follow-up. The thresholds exist only in the clinician's copy; the server never sends them to the
/// patient, and no patient screen reads them.
@immutable
class FollowUpQuestion {
  const FollowUpQuestion({required this.id, required this.text, required this.type, this.redFlagOn, this.redFlagAtLeast});

  factory FollowUpQuestion.fromJson(Json j) => FollowUpQuestion(
    id: reqString(j, 'id'),
    text: reqString(j, 'text'),
    type: QuestionType.parse(j['type']),
    redFlagOn: optString(j, 'redFlagOn'),
    redFlagAtLeast: j['redFlagAtLeast'] == null ? null : reqInt(j, 'redFlagAtLeast'),
  );

  final String id;
  final String text;
  final QuestionType type;

  /// `YES` or `NO`, for a yes-or-no question.
  final String? redFlagOn;
  final int? redFlagAtLeast;
}

/// A question as the clinician writes it.
@immutable
class QuestionDraft {
  const QuestionDraft({required this.text, required this.type, this.redFlagOn, this.redFlagAtLeast});

  final String text;
  final QuestionType type;
  final String? redFlagOn;
  final int? redFlagAtLeast;

  /// A threshold is sent only with the type it belongs to; the server refuses any other combination.
  Map<String, Object> toJson() => {
    'text': text,
    'type': type.wire,
    if (type == QuestionType.yesNo && redFlagOn != null) 'redFlagOn': redFlagOn!,
    if (type == QuestionType.scale && redFlagAtLeast != null) 'redFlagAtLeast': redFlagAtLeast!,
  };
}

@immutable
class FollowUpAnswer {
  const FollowUpAnswer(this.questionId, this.value);

  factory FollowUpAnswer.fromJson(Json j) => FollowUpAnswer(reqString(j, 'questionId'), optString(j, 'value') ?? '');

  final String questionId;
  final String value;

  Map<String, Object> toJson() => {'questionId': questionId, 'value': value};
}

@immutable
class FollowUpReview {
  const FollowUpReview({required this.action, this.note, required this.reviewedAt});

  factory FollowUpReview.fromJson(Json j) => FollowUpReview(
    action: ReviewAction.parse(j['action']),
    note: optString(j, 'note'),
    reviewedAt: reqDateTime(j, 'reviewedAt'),
  );

  final ReviewAction action;

  /// The clinician's own note; absent in the patient's copy.
  final String? note;
  final DateTime reviewedAt;
}

@immutable
class FollowUp {
  const FollowUp({
    required this.id,
    required this.episodeId,
    required this.status,
    required this.dueAt,
    required this.answerBy,
    required this.patientReference,
    required this.episodeTitle,
    required this.questions,
    this.answers,
    this.respondedAt,
    this.redFlag = false,
    this.showEmergencyGuidance = false,
    this.review,
  });

  factory FollowUp.fromJson(Json j) {
    final response = j['response'] == null ? null : reqObject(j, 'response');
    return FollowUp(
      id: reqString(j, 'id'),
      episodeId: reqString(j, 'episodeId'),
      status: FollowUpStatus.parse(j['status']),
      dueAt: reqDateTime(j, 'dueAt'),
      answerBy: reqDateTime(j, 'answerBy'),
      patientReference: reqString(j, 'subjectPublicId'),
      episodeTitle: reqString(j, 'episodeTitle'),
      questions: j['questions'] == null ? const [] : objectList(j, 'questions', FollowUpQuestion.fromJson),
      answers: response == null ? null : objectList(response, 'answers', FollowUpAnswer.fromJson),
      respondedAt: response == null ? null : reqDateTime(response, 'respondedAt'),
      redFlag: optBool(j, 'redFlag') ?? false,
      showEmergencyGuidance: optBool(j, 'showEmergencyGuidance') ?? false,
      review: j['review'] == null ? null : FollowUpReview.fromJson(reqObject(j, 'review')),
    );
  }

  final String id;
  final String episodeId;
  final FollowUpStatus status;
  final DateTime dueAt;
  final DateTime answerBy;
  final String patientReference;
  final String episodeTitle;

  /// Empty in the patient's copy until the follow-up is due.
  final List<FollowUpQuestion> questions;
  final List<FollowUpAnswer>? answers;
  final DateTime? respondedAt;

  /// The clinician's copy only.
  final bool redFlag;

  /// The patient's copy only: an answer crossed a threshold, so the emergency guidance must be shown.
  final bool showEmergencyGuidance;
  final FollowUpReview? review;
}

/// What a clinician opened for one consultation.
@immutable
class CareEpisode {
  const CareEpisode({
    required this.id,
    required this.encounterId,
    required this.open,
    required this.title,
    required this.patientReference,
    required this.openedAt,
    required this.followUps,
  });

  factory CareEpisode.fromJson(Json j) => CareEpisode(
    id: reqString(j, 'id'),
    encounterId: reqString(j, 'encounterId'),
    open: reqString(j, 'status') == 'OPEN',
    title: reqString(j, 'title'),
    patientReference: reqString(j, 'subjectPublicId'),
    openedAt: reqDateTime(j, 'openedAt'),
    followUps: objectList(j, 'followUps', FollowUp.fromJson),
  );

  final String id;
  final String encounterId;
  final bool open;
  final String title;
  final String patientReference;
  final DateTime openedAt;
  final List<FollowUp> followUps;
}
