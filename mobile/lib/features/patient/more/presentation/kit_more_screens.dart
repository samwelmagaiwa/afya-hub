import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/kit_widgets.dart';

// Layout-only screens from designs 4, 7, 17, 19, 20 and 21, each in its own kit's colours. No questionnaire, vitals,
// call, chat or prescription service exists in the API, so nothing is sent, stored or invented: values are dashes or
// bars, and there are no names, photos or messages.

// ----------------------------------------------------------------------------------------------------------------
// Design 4: personal details questionnaire (beige, black button)

const _beige = KitPalette(
  bg: Color(0xFFF3F0EA),
  card: Color(0xFFFCFBF6),
  ink: Color(0xFF1D1D1B),
  inkSoft: Color(0xFF7A766E),
  primary: Color(0xFF1D1D1B),
  onPrimary: Colors.white,
  chip: Color(0xFFE6E1D6),
  cardRadius: 18,
);

/// Height and pain areas (design 4) as two swipeable pages under a segmented progress bar.
class HealthSurveyPreview extends StatefulWidget {
  const HealthSurveyPreview({super.key});

  @override
  State<HealthSurveyPreview> createState() => _HealthSurveyPreviewState();
}

class _HealthSurveyPreviewState extends State<HealthSurveyPreview> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = kitThemeData(context, _beige);
    final t = theme.textTheme;
    Widget blackButton() => Container(
      height: 56,
      decoration: BoxDecoration(color: _beige.primary, borderRadius: BorderRadius.circular(18)),
      alignment: Alignment.center,
      child: Text(
        l.continueLabel,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17),
      ),
    );
    final height = ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          l.surveyHeight,
          textAlign: TextAlign.center,
          style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        Center(
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: _beige.chip, borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, u) in ['ft', 'cm'].indexed)
                  Container(
                    width: 74,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: i == 1 ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Text(u, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
          decoration: BoxDecoration(color: const Color(0xFFEAE6DC), borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              Expanded(
                child: Center(
                  child: Text('— — —', style: t.displaySmall?.copyWith(fontWeight: FontWeight.w600)),
                ),
              ),
              Text('cm', style: t.titleMedium),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: _beige.chip),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.accessibility_new, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.surveyBmi, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(l.surveyBmiBody, style: t.bodyMedium?.copyWith(color: _beige.inkSoft)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        blackButton(),
        const SizedBox(height: 24),
        // The numeric keypad of the design, drawn without letters.
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: const Color(0xFFD9D6D0), borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              for (final row in const [
                ['1', '2', '3'],
                ['4', '5', '6'],
                ['7', '8', '9'],
              ])
                Row(
                  children: [
                    for (final k in row)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.all(4),
                          height: 46,
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                          alignment: Alignment.center,
                          child: Text(k, style: const TextStyle(fontSize: 22)),
                        ),
                      ),
                  ],
                ),
              Row(
                children: [
                  const Expanded(child: SizedBox(height: 54)),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.all(4),
                      height: 46,
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                      alignment: Alignment.center,
                      child: const Text('0', style: TextStyle(fontSize: 22)),
                    ),
                  ),
                  const Expanded(child: Icon(Icons.backspace_outlined)),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    Widget option(String text, {bool checked = false, Color? mark}) => Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: _beige.card,
        border: Border.all(color: _beige.chip),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: checked ? _beige.primary : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(color: checked ? _beige.primary : const Color(0xFFBDB8AE), width: 1.5),
            ),
            child: checked ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: t.titleMedium)),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: (mark ?? const Color(0xFFBDB8AE)).withValues(alpha: 0.35),
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
    const red = Color(0xFFF26D5E);
    final pain = ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          l.surveyPain,
          textAlign: TextAlign.center,
          style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          l.surveyPainHint,
          textAlign: TextAlign.center,
          style: t.bodyMedium?.copyWith(color: _beige.inkSoft),
        ),
        const SizedBox(height: 20),
        option(l.surveyNoIssues),
        option(l.bodyBack, checked: true, mark: red),
        option(l.bodyKnees, checked: true, mark: red),
        option(l.bodyElbows, mark: red),
        option(l.bodyNeck, mark: red),
        const SizedBox(height: 8),
        blackButton(),
      ],
    );

    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: _beige.bg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                child: Row(
                  children: [
                    KitBackButton(palette: _beige),
                    Expanded(
                      child: Text(
                        l.surveyTitle,
                        textAlign: TextAlign.center,
                        style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 52),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          height: 3,
                          color: i <= _page ? _beige.primary : _beige.chip,
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: KitNotice(palette: _beige),
              ),
              Expanded(
                child: ExcludeSemantics(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: [height, pain],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------------------------------------------
// Design 7: my health hub, activity and medical categories (navy)

const _navy = KitPalette(
  bg: Color(0xFFF8FAFF),
  card: Colors.white,
  ink: Color(0xFF0E2A6B),
  inkSoft: Color(0xFF7C88AD),
  primary: Color(0xFF244B9A),
  onPrimary: Colors.white,
  chip: Color(0xFFE9EEFB),
  accent: Color(0xFFF26B45),
  cardRadius: 22,
);

class _NavyPill extends StatelessWidget {
  const _NavyPill({required this.active});

  final int active;

  @override
  Widget build(BuildContext context) {
    const icons = [
      Icons.sentiment_satisfied_alt_outlined,
      Icons.monitor_heart_outlined,
      Icons.fact_check_outlined,
      Icons.wifi_tethering,
    ];
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        decoration: BoxDecoration(color: _navy.primary, borderRadius: BorderRadius.circular(30)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, icon) in icons.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Icon(icon, color: i == active ? _navy.accent : Colors.white),
              ),
          ],
        ),
      ),
    );
  }
}

/// My health (design 7, left): a 2x2 grid of categories and a Discover strip.
class HealthSummaryPreview extends StatelessWidget {
  const HealthSummaryPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = kitThemeData(context, _navy).textTheme;
    Widget tile(IconData icon, String label) => Container(
      height: 150,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: _navy.chip, shape: BoxShape.circle),
            child: Icon(icon, size: 22, color: _navy.ink),
          ),
          const Spacer(),
          Text(label, style: t.titleMedium),
        ],
      ),
    );
    return KitScaffold(
      palette: _navy,
      title: l.myHealth,
      bottom: const _NavyPill(active: 1),
      children: [
        Row(
          children: [
            Expanded(child: tile(Icons.medical_services_outlined, l.hubMedical)),
            const SizedBox(width: 14),
            Expanded(child: tile(Icons.person_outline, l.hubPersonal)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: tile(Icons.self_improvement, l.hubLifestyle)),
            const SizedBox(width: 14),
            Expanded(child: tile(Icons.monitor_heart_outlined, l.previewActivityTitle)),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 26, bottom: 10),
          child: Text(l.hubDiscover, style: t.titleMedium),
        ),
        Container(
          height: 150,
          decoration: BoxDecoration(color: _navy.chip, borderRadius: BorderRadius.circular(18)),
          child: Icon(Icons.image_outlined, size: 40, color: _navy.inkSoft),
        ),
      ],
    );
  }
}

/// Activity (design 7, middle): week / month switch, three rings, the next appointment and shared materials.
class ActivityPreview extends StatelessWidget {
  const ActivityPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = kitThemeData(context, _navy).textTheme;
    Widget ring(String label, Color color, IconData badge) => Expanded(
      child: Column(
        children: [
          SizedBox(
            width: 92,
            height: 92,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: 0.78,
                    strokeWidth: 3,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.15),
                  ),
                ),
                Text('— —', style: t.titleMedium),
                Positioned(
                  right: 2,
                  top: 2,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.2), shape: BoxShape.circle),
                    child: Icon(badge, size: 14, color: color),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(label, textAlign: TextAlign.center, style: t.bodyMedium),
        ],
      ),
    );
    return KitScaffold(
      palette: _navy,
      title: '',
      bottom: const _NavyPill(active: 0),
      children: [
        Row(
          children: [
            Expanded(child: Text(l.previewActivityTitle, style: t.titleMedium)),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(color: _navy.chip, borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                    child: const Text('W'),
                  ),
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 14), child: Text('M')),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            ring(l.actBloodPressure, const Color(0xFF1FB67A), Icons.arrow_upward),
            ring(l.actHeartRate, const Color(0xFFEF4444), Icons.arrow_downward),
            ring(l.actSteps, const Color(0xFF1FB67A), Icons.arrow_downward),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 10),
          child: Text(l.hubMedical, style: t.titleMedium),
        ),
        KitCard(
          palette: _navy,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: _navy.chip, shape: BoxShape.circle),
                    child: Icon(Icons.event_note_outlined, color: _navy.ink),
                  ),
                  const SizedBox(width: 14),
                  Text(l.hubYourAppointments, style: t.titleMedium),
                ],
              ),
              const SizedBox(height: 12),
              Text(l.hubNextAppointment, style: t.bodySmall?.copyWith(color: _navy.inkSoft)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: _navy.chip, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const KitBar(_navy, width: 36, height: 28),
                    const SizedBox(width: 14),
                    const Expanded(child: KitBar(_navy, width: 120, height: 14)),
                    Icon(Icons.chevron_right, color: _navy.ink),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        KitCard(
          palette: _navy,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: _navy.chip, shape: BoxShape.circle),
                child: Icon(Icons.folder_shared_outlined, color: _navy.ink),
              ),
              const SizedBox(width: 14),
              Text(l.actShared, style: t.titleMedium),
            ],
          ),
        ),
      ],
    );
  }
}

/// Medical categories (design 7, right): one row per category with an icon and a count, drawn as dashes.
class MedicalCategoriesPreview extends StatelessWidget {
  const MedicalCategoriesPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = kitThemeData(context, _navy).textTheme;
    Widget row(IconData icon, String label) => Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: _navy.chip, shape: BoxShape.circle),
            child: Icon(icon, size: 22, color: _navy.ink),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: t.titleMedium)),
          Container(
            width: 34,
            height: 28,
            decoration: BoxDecoration(color: _navy.chip, borderRadius: BorderRadius.circular(8)),
            alignment: Alignment.center,
            child: const Text('—'),
          ),
        ],
      ),
    );
    return KitScaffold(
      palette: _navy,
      title: l.hubMedical,
      bottom: const _NavyPill(active: 1),
      children: [
        row(Icons.search, l.medDiagnosed),
        row(Icons.shield_outlined, l.medAllergies),
        row(Icons.healing, l.medIllness),
        row(Icons.medication_outlined, l.medMedications),
        row(Icons.vaccines_outlined, l.medVaccinations),
        row(Icons.groups_outlined, l.medFamily),
        row(Icons.content_paste_outlined, l.medSurgical),
      ],
    );
  }
}

// ----------------------------------------------------------------------------------------------------------------
// Designs 17 and 20: video call and chat

const _call = KitPalette(
  bg: Color(0xFFE8F6EB),
  card: Colors.white,
  ink: Color(0xFF1D2B24),
  inkSoft: Color(0xFF5E6B64),
  primary: Color(0xFFFF4B55),
  onPrimary: Colors.white,
  chip: Colors.white,
);
const _chat = KitPalette(
  bg: Color(0xFFE9EBF3),
  card: Colors.white,
  ink: Color(0xFF1B2433),
  inkSoft: Color(0xFF6B7385),
  primary: Color(0xFF2692B2),
  onPrimary: Colors.white,
  chip: Colors.white,
);

class _Person extends StatelessWidget {
  const _Person({required this.color, this.size = 1});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 220 * size,
    height: 260 * size,
    child: Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          width: 210 * size,
          height: 120 * size,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.vertical(top: Radius.circular(110 * size)),
          ),
        ),
        Positioned(
          top: 14 * size,
          child: Container(
            width: 120 * size,
            height: 130 * size,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
      ],
    ),
  );
}

Widget _roundButton(IconData icon, {Color bg = Colors.white, Color fg = const Color(0xFF1D2B24), double size = 52}) =>
    Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, color: fg, size: 22),
    );

/// Video call (design 17): a large remote view, a small self view, the name and timer, and the control row with a red
/// End call. There is no call service, so the pictures are silhouettes and the name and timer are bars and dashes.
class TelehealthPreview extends StatefulWidget {
  const TelehealthPreview({super.key});

  @override
  State<TelehealthPreview> createState() => _TelehealthPreviewState();
}

class _TelehealthPreviewState extends State<TelehealthPreview> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = kitThemeData(context, _call).textTheme;
    final video = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD9DEE8), Color(0xFFF1F3F8)],
        ),
      ),
      child: Stack(
        children: [
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 150),
              child: _Person(color: const Color(0xFFB9C2D3), size: 1.5),
            ),
          ),
          Positioned(
            right: 16,
            top: 70,
            child: Container(
              width: 110,
              height: 150,
              decoration: BoxDecoration(
                color: const Color(0xFFE9D9B8),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white, width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: const Align(
                alignment: Alignment.bottomCenter,
                child: _Person(color: Color(0xFFC9B58A), size: 0.5),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 96,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const KitBar(_call, width: 150, height: 16),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: Color(0xFFFF4B55), shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Text('— : —', style: t.bodyMedium),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 24,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _roundButton(Icons.mic_none),
                _roundButton(Icons.videocam_outlined),
                Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(color: _call.primary, borderRadius: BorderRadius.circular(26)),
                  alignment: Alignment.center,
                  child: Text(
                    l.callEnd,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
                _roundButton(Icons.flip_camera_android_outlined),
                _roundButton(Icons.chat_bubble_outline),
              ],
            ),
          ),
        ],
      ),
    );

    // Design 20, left: the call in the blue-green kit, with the self view bottom right and round controls.
    final video2 = Container(
      color: const Color(0xFFDDF4FB),
      child: Stack(
        children: [
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 70),
              child: _Person(color: const Color(0xFF9ACBE0), size: 1.7),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 110,
            child: Container(
              width: 130,
              height: 150,
              decoration: BoxDecoration(color: const Color(0xFFF1E6D3), borderRadius: BorderRadius.circular(18)),
              clipBehavior: Clip.antiAlias,
              child: const Align(
                alignment: Alignment.bottomCenter,
                child: _Person(color: Color(0xFFD5C2A0), size: 0.55),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _roundButton(Icons.mic_none),
                const SizedBox(width: 12),
                _roundButton(Icons.volume_up_outlined),
                const SizedBox(width: 12),
                _roundButton(Icons.videocam_outlined),
                const SizedBox(width: 12),
                _roundButton(Icons.chat_bubble_outline, bg: _chat.primary, fg: Colors.white),
                const SizedBox(width: 12),
                _roundButton(Icons.close, bg: const Color(0xFFEF4444), fg: Colors.white),
              ],
            ),
          ),
        ],
      ),
    );

    Widget bubble({required bool mine, int lines = 2}) => Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: mine ? const Color(0xFFD1D3D8) : _chat.primary,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < lines; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              KitBar(
                _chat,
                width: i == lines - 1 ? 110 : 200,
                height: 10,
                color: (mine ? Colors.black : Colors.white).withValues(alpha: 0.2),
              ),
            ],
          ],
        ),
      ),
    );
    final chat = Container(
      color: _chat.bg,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                const SizedBox(width: 12),
                const Expanded(child: KitBar(_chat, width: 140, height: 16)),
                _roundButton(Icons.call_outlined, size: 48),
                const SizedBox(width: 8),
                _roundButton(Icons.more_vert, size: 48),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(color: const Color(0xFFDADDE8), borderRadius: BorderRadius.circular(14)),
                    child: Text(l.chatToday, style: t.bodySmall),
                  ),
                ),
                const SizedBox(height: 16),
                bubble(mine: true, lines: 3),
                bubble(mine: false, lines: 2),
                bubble(mine: false, lines: 3),
                Container(
                  margin: const EdgeInsets.only(bottom: 10, right: 40),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                            child: const Icon(Icons.mic, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Text(l.chatVoice, style: t.titleSmall),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F2F6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.play_arrow, size: 20),
                            const SizedBox(width: 8),
                            Expanded(child: Container(height: 4, color: const Color(0xFFD1D3D8))),
                            const SizedBox(width: 8),
                            Text('— : —', style: t.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                bubble(mine: true, lines: 1),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
            child: Row(
              children: [
                const Icon(Icons.sentiment_satisfied_alt_outlined, size: 22),
                const SizedBox(width: 10),
                const Icon(Icons.attach_file, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(l.chatType, style: t.bodyMedium?.copyWith(color: _chat.inkSoft)),
                ),
                const Icon(Icons.send, size: 22),
              ],
            ),
          ),
        ],
      ),
    );

    final pages = [video, video2, chat];
    return Theme(
      data: kitThemeData(context, _call),
      child: Scaffold(
        backgroundColor: _call.bg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                child: Row(
                  children: [
                    KitBackButton(palette: _call),
                    const SizedBox(width: 12),
                    Expanded(child: KitNotice(palette: _call)),
                  ],
                ),
              ),
              Expanded(
                child: ExcludeSemantics(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: pages,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _page ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == _page ? _chat.primary : const Color(0xFFBFC4CC),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------------------------------------------
// Design 19: prescriptions in blue

const _rxBlue = KitPalette(
  bg: Color(0xFFF3F7FD),
  card: Colors.white,
  ink: Color(0xFF14233F),
  inkSoft: Color(0xFF6C7A93),
  primary: Color(0xFF1B6CF0),
  onPrimary: Colors.white,
  chip: Color(0xFFE5EEFC),
  cardRadius: 18,
);

/// Prescriptions list (design 19, left) and the steps of one prescription (middle) as two swipeable pages.
class PrescriptionsPreview extends StatefulWidget {
  const PrescriptionsPreview({super.key});

  @override
  State<PrescriptionsPreview> createState() => _PrescriptionsPreviewState();
}

class _PrescriptionsPreviewState extends State<PrescriptionsPreview> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = kitThemeData(context, _rxBlue).textTheme;
    Widget newChip() => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: const Color(0xFF22C55E), borderRadius: BorderRadius.circular(6)),
      child: Text(
        l.chipNew.toUpperCase(),
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
    Widget card({bool request = false}) => Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x1A1B6CF0), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [const KitBar(_rxBlue, width: 140, height: 16), const Spacer(), newChip()]),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(color: Color(0xFFD6E4FB), shape: BoxShape.circle),
                child: Icon(request ? Icons.photo_camera_outlined : Icons.person, size: 18, color: _rxBlue.primary),
              ),
              const SizedBox(width: 10),
              const KitBar(_rxBlue, width: 110, height: 11),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l.previewSendPharmacies,
            style: TextStyle(color: _rxBlue.primary, fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ],
      ),
    );
    final list = Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 86),
          decoration: BoxDecoration(
            color: _rxBlue.primary,
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(48)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Align(
                alignment: Alignment.centerRight,
                child: Icon(Icons.notifications_none, color: Colors.white),
              ),
              Row(
                children: [
                  Text(
                    '${l.ciHi} ',
                    style: t.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  const KitBar(_rxBlue, width: 90, height: 18, color: Color(0x55FFFFFF)),
                ],
              ),
              const SizedBox(height: 4),
              Text(l.rxRecent, style: t.bodyMedium?.copyWith(color: Colors.white)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      l.chipNew.toUpperCase(),
                      style: TextStyle(color: _rxBlue.primary, fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    l.chipOffers.toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: Transform.translate(
            offset: const Offset(0, -64),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                card(),
                card(),
                card(request: true),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(color: _rxBlue.chip, borderRadius: BorderRadius.circular(22)),
                  child: Row(
                    children: [
                      Text(
                        l.rxViewAll,
                        style: TextStyle(color: _rxBlue.primary, fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      Icon(Icons.arrow_forward, color: _rxBlue.primary, size: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    Widget step(String label, bool done, bool active) => Expanded(
      child: Column(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: done ? Colors.white : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: active || done ? 1 : 0.4), width: 2),
            ),
            child: done
                ? Icon(Icons.check, size: 16, color: _rxBlue.primary)
                : (active ? const Center(child: Icon(Icons.circle, size: 10, color: Colors.white)) : null),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: active || done ? 1 : 0.5),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
    Widget drug() => Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x141B6CF0), blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KitBar(_rxBlue, width: 110, height: 14),
          SizedBox(height: 10),
          KitBar(_rxBlue, width: 230, height: 10),
        ],
      ),
    );
    final steps = Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          color: _rxBlue.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  step(l.chipNew, true, false),
                  step(l.chipOffers, false, true),
                  step(l.rxStepCollect, false, false),
                  step(l.rxStepDispensed, false, false),
                ],
              ),
              const SizedBox(height: 22),
              Text(l.rxWaiting, style: t.titleLarge?.copyWith(color: Colors.white)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l.rxSendMore,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward, color: Colors.white, size: 14),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xFFF7F9FE),
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: const EdgeInsets.all(18),
            child: ListView(
              children: [
                Row(
                  children: [
                    Text(l.rxMedicines, style: t.titleMedium),
                    const Spacer(),
                    const KitBar(_rxBlue, width: 90, height: 11),
                  ],
                ),
                const SizedBox(height: 14),
                drug(),
                drug(),
                drug(),
              ],
            ),
          ),
        ),
      ],
    );

    final pages = [list, steps];
    return Theme(
      data: kitThemeData(context, _rxBlue),
      child: Scaffold(
        backgroundColor: _rxBlue.bg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                child: Row(
                  children: [
                    KitBackButton(palette: _rxBlue),
                    const SizedBox(width: 12),
                    Expanded(child: KitNotice(palette: _rxBlue)),
                  ],
                ),
              ),
              Expanded(
                child: ExcludeSemantics(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: pages,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _page ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == _page ? _rxBlue.primary : const Color(0xFFC9D3E5),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------------------------------------------
// Design 21: create prescription (blue band, outlined chips)

const _create = KitPalette(
  bg: Color(0xFFF7F7F8),
  card: Colors.white,
  ink: Color(0xFF1B2333),
  inkSoft: Color(0xFF8A93A6),
  primary: Color(0xFF3B76F6),
  onPrimary: Colors.white,
  chip: Colors.white,
  cardRadius: 14,
);

/// Create a prescription (design 21), shown in the provider area as a disabled form: no prescription endpoint exists.
class CreatePrescriptionPreview extends StatelessWidget {
  const CreatePrescriptionPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = kitThemeData(context, _create);
    final t = theme.textTheme;
    Widget chip(String text, {bool selected = false}) => Container(
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      decoration: BoxDecoration(
        color: selected ? _create.primary : Colors.transparent,
        border: Border.all(color: _create.primary),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(color: selected ? Colors.white : _create.primary, fontWeight: FontWeight.w500),
      ),
    );
    Widget stepper(String value) => Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(Icons.remove_circle_outline, color: _create.primary),
          Text(value),
          Icon(Icons.add_circle_outline, color: _create.primary),
        ],
      ),
    );
    Widget outlined(String text, {bool filled = false}) => Container(
      height: 58,
      decoration: BoxDecoration(
        color: filled ? _create.primary : Colors.transparent,
        border: Border.all(color: _create.primary),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: TextStyle(color: filled ? Colors.white : _create.primary, fontSize: 18, fontWeight: FontWeight.w500),
      ),
    );
    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: _create.bg,
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(8, MediaQuery.paddingOf(context).top + 8, 20, 20),
                decoration: BoxDecoration(
                  color: _create.primary,
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    Expanded(
                      child: Text(
                        l.previewCreatePrescriptionTitle,
                        textAlign: TextAlign.center,
                        style: t.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w500),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    KitNotice(palette: _create),
                    const SizedBox(height: 16),
                    ExcludeSemantics(
                      child: IgnorePointer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.previewMedicineName, style: t.titleMedium),
                            const SizedBox(height: 10),
                            Container(
                              height: 56,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: const Color(0xFFDDDFE5)),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.centerLeft,
                              child: const KitBar(_create, width: 110, height: 12),
                            ),
                            const SizedBox(height: 18),
                            Row(children: [stepper('— mg'), const SizedBox(width: 20), stepper(l.unitWeek)]),
                            const SizedBox(height: 22),
                            Text(l.rxMedicationTime, style: t.titleMedium),
                            const SizedBox(height: 10),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              physics: const NeverScrollableScrollPhysics(),
                              child: Row(
                                children: [
                                  chip(l.timeMorning, selected: true),
                                  chip(l.timeNoon),
                                  chip(l.timeEvening),
                                  chip(l.timeNight, selected: true),
                                ],
                              ),
                            ),
                            const SizedBox(height: 22),
                            Text(l.rxToBeTaken, style: t.titleMedium),
                            const SizedBox(height: 10),
                            Row(children: [chip(l.foodAfter, selected: true), chip(l.foodBefore)]),
                            const SizedBox(height: 22),
                            Text(l.rxNote, style: t.titleMedium),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              height: 150,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: const Color(0xFFDDDFE5)),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(l.rxTypeHere, style: t.bodyLarge?.copyWith(color: _create.inkSoft)),
                            ),
                            const SizedBox(height: 28),
                            outlined(l.previewAnotherMedicine),
                            const SizedBox(height: 14),
                            outlined(l.previewCreateAction.split(' ').first, filled: true),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
