import 'dart:convert';

import 'package:afya_hub/features/patient/follow_up/presentation/follow_up_screen.dart';
import 'package:afya_hub/features/patient/follow_up/presentation/follow_ups_screen.dart';
import 'package:afya_hub/features/provider/follow_up/presentation/care_episode_screen.dart';
import 'package:afya_hub/features/provider/follow_up/presentation/provider_follow_up_screen.dart';
import 'package:afya_hub/features/provider/follow_up/presentation/schedule_follow_up_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

final keyPattern = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

Map<String, Object?> followUpJson({
  String status = 'DUE',
  bool? showEmergencyGuidance,
  bool? redFlag,
  List<Map<String, Object?>>? answers,
  Map<String, Object?>? review,
  bool thresholds = false,
}) {
  final due = DateTime.now().toUtc().subtract(const Duration(hours: 1));
  return {
    'id': 'fu1',
    'episodeId': 'ep1',
    'status': status,
    'dueAt': due.toIso8601String(),
    'answerBy': due.add(const Duration(days: 7)).toIso8601String(),
    'channel': 'IN_APP',
    'subjectPublicId': 'PTZ-ABCDE-FGHJK',
    'episodeTitle': 'Chest infection',
    'questions': [
      {'id': 'q1', 'text': 'Are you short of breath?', 'type': 'YES_NO', if (thresholds) 'redFlagOn': 'YES'},
      {'id': 'q2', 'text': 'How bad is the cough?', 'type': 'SCALE_0_10', if (thresholds) 'redFlagAtLeast': 8},
      {'id': 'q3', 'text': 'Anything else?', 'type': 'SHORT_TEXT'},
    ],
    'response': answers == null ? null : {'answers': answers, 'respondedAt': due.toIso8601String()},
    'redFlag': redFlag,
    'showEmergencyGuidance': showEmergencyGuidance,
    'review': review,
  };
}

const sentAnswers = [
  {'questionId': 'q1', 'value': 'YES'},
  {'questionId': 'q2', 'value': '9'},
  {'questionId': 'q3', 'value': ''},
];

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  group('Patient follow-up', () {
    testWidgets('the list never tells the patient an answer was flagged by a chip', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/patients/me/follow-ups', {
          'items': [followUpJson(status: 'NEEDS_REVIEW', answers: sentAnswers)],
        });
      await pumpScreen(tester, const FollowUpsScreen(), backend);
      await tester.pumpAndSettle();

      expect(find.text('Chest infection'), findsOneWidget);
      expect(find.text('Answered'), findsOneWidget);
      expect(find.text('Needs review'), findsNothing);
    });

    testWidgets('nothing is sent until every choice is made and the person confirms', (tester) async {
      var answered = false;
      final backend = FakeBackend()
        ..on('GET /api/v1/follow-ups/fu1', (_) => jsonResponse(
              answered
                  ? followUpJson(status: 'NEEDS_REVIEW', answers: sentAnswers, showEmergencyGuidance: true)
                  : followUpJson(thresholds: true),
            ))
        ..on('POST /api/v1/follow-ups/fu1/responses', (_) {
          answered = true;
          return jsonResponse(followUpJson(status: 'NEEDS_REVIEW', answers: sentAnswers, showEmergencyGuidance: true));
        });
      await pumpScreen(tester, const FollowUpScreen(followUpId: 'fu1'), backend);
      await tester.pumpAndSettle();

      // Even if thresholds arrived, the patient screen draws none of them.
      expect(find.textContaining('Warns at'), findsNothing);

      await tapText(tester, 'Send answers');
      expect(find.text('Answer every question.'), findsOneWidget);
      expect(backend.sent('POST', '/api/v1/follow-ups'), isEmpty);

      await tapText(tester, 'Yes');
      await tapText(tester, '9');
      await tapText(tester, 'Send answers');
      await tapText(tester, 'Back');
      expect(backend.sent('POST', '/api/v1/follow-ups'), isEmpty);

      await tapText(tester, 'Send answers');
      await tapText(tester, 'Send answers');
      final r = backend.sent('POST', '/api/v1/follow-ups/fu1/responses').single;
      expect(jsonDecode(r.body), {'answers': sentAnswers});
      expect(find.text('Get help now'), findsOneWidget);
    });

    testWidgets('the warning is there on every later opening and leads to the guidance', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/follow-ups/fu1',
            followUpJson(status: 'NEEDS_REVIEW', answers: sentAnswers, showEmergencyGuidance: true));
      await pumpScreen(tester, const FollowUpScreen(followUpId: 'fu1'), backend);
      await tester.pumpAndSettle();

      expect(find.text('Get help now'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Emergency guidance'), findsOneWidget);
    });

    testWidgets('a written answer is not offered to the keyboard to learn', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/follow-ups/fu1', followUpJson());
      await pumpScreen(tester, const FollowUpScreen(followUpId: 'fu1'), backend);
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);
      expect(field.enableIMEPersonalizedLearning, isFalse);
    });

    testWidgets('a refusal shows a calm sentence, never the server text', (tester) async {
      final backend = FakeBackend()..on('GET /api/v1/follow-ups/fu1', (_) => problem(404));
      await pumpScreen(tester, const FollowUpScreen(followUpId: 'fu1'), backend);
      await tester.pumpAndSettle();

      expect(find.textContaining('SECRET SERVER DETAIL'), findsNothing);
      expect(find.text('Chest infection'), findsNothing);
    });
  });

  group('Clinician follow-up', () {
    testWidgets('a flagged answer is announced and the review needs a choice and a confirmation', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/follow-ups/fu1',
            followUpJson(status: 'NEEDS_REVIEW', answers: sentAnswers, redFlag: true, thresholds: true))
        ..json('POST /api/v1/follow-ups/fu1/review', followUpJson(status: 'REVIEWED', answers: sentAnswers));
      await pumpScreen(tester, const ProviderFollowUpScreen(followUpId: 'fu1'), backend);
      await tester.pumpAndSettle();

      expect(find.text('An answer crossed the warning level you set.'), findsOneWidget);
      expect(find.text('Warns at: ≥ 8'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save review')).onPressed, isNull);

      await tapText(tester, 'Phone call made');
      await tapText(tester, 'Save review');
      expect(backend.sent('POST', '/api/v1/follow-ups'), isEmpty);
      await tapText(tester, 'Save review');

      final r = backend.sent('POST', '/api/v1/follow-ups/fu1/review').single;
      expect(jsonDecode(r.body), {'action': 'PHONE_CALL_MADE'});
    });

    testWidgets('a consultation without a plan offers to start one with only a title', (tester) async {
      var opened = false;
      Map<String, Object?> episode() => {
        'id': 'ep1',
        'encounterId': 'en1',
        'status': 'OPEN',
        'title': 'Chest infection',
        'subjectPublicId': 'PTZ-ABCDE-FGHJK',
        'openedAt': DateTime.now().toUtc().toIso8601String(),
        'closedAt': null,
        'followUps': <Object>[],
      };
      final backend = FakeBackend()
        ..on('GET /api/v1/encounters/en1/care-episode', (_) => opened ? jsonResponse(episode()) : problem(404))
        ..on('POST /api/v1/encounters/en1/care-episode', (_) {
          opened = true;
          return jsonResponse(episode(), status: 201);
        });
      await pumpScreen(tester, const CareEpisodeScreen(encounterId: 'en1'), backend);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'ab');
      await tapText(tester, 'Start plan');
      expect(backend.sent('POST', '/api/v1/encounters'), isEmpty);

      await tester.enterText(find.byType(TextField), '  Chest infection  ');
      await tapText(tester, 'Start plan');
      final r = backend.sent('POST', '/api/v1/encounters/en1/care-episode').single;
      expect(jsonDecode(r.body), {'title': 'Chest infection'});
      expect(find.text('Plan a follow-up'), findsOneWidget);
    });

    testWidgets('a retry of the same plan sends the same key and the same due time', (tester) async {
      var calls = 0;
      final backend = FakeBackend()
        ..on('POST /api/v1/care-episodes/ep1/follow-ups', (_) {
          calls++;
          return calls == 1 ? problem(500) : jsonResponse(followUpJson(status: 'SCHEDULED'), status: 201);
        });
      await pumpScreen(tester, const ScheduleFollowUpScreen(episodeId: 'ep1'), backend);
      await tester.pumpAndSettle();

      await tapText(tester, 'Plan a follow-up');
      expect(find.text('Each question needs 3 to 200 characters.'), findsOneWidget);
      expect(backend.requests, isEmpty);

      await tester.enterText(find.byType(TextField), 'Are you short of breath?');
      await tapText(tester, 'Plan a follow-up');
      await tapText(tester, 'Plan a follow-up');

      final sent = backend.sent('POST', '/api/v1/care-episodes/ep1/follow-ups').toList();
      expect(sent, hasLength(2));
      expect(sent[0].headers['Idempotency-Key'], matches(keyPattern));
      expect(sent[1].headers['Idempotency-Key'], sent[0].headers['Idempotency-Key']);
      expect(sent[1].body, sent[0].body);
      final body = jsonDecode(sent[0].body) as Map<String, dynamic>;
      expect(body.keys, ['dueAt', 'questions']);
      expect(body['questions'], [
        {'text': 'Are you short of breath?', 'type': 'YES_NO'},
      ]);
      final due = DateTime.parse(body['dueAt'] as String);
      expect(due.isUtc, isTrue);
      expect(due.difference(DateTime.now().toUtc()).inHours, inInclusiveRange(71, 72));
    });
  });
}
