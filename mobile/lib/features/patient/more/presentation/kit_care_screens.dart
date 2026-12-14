import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/kit_widgets.dart';

// Layout-only prescription and check-in screens in the palettes of designs 22, 23, 25 and 26. No prescription, pharmacy
// or queue data exists in the API, so there are no medicine names, doses, codes or numbers: values are dashes or bars.

const _navy = KitPalette(
  bg: Color(0xFFF8F8F8),
  card: Colors.white,
  ink: Color(0xFF1A1A1A),
  inkSoft: Color(0xFF6B6B6B),
  primary: Color(0xFF150E56),
  onPrimary: Colors.white,
  chip: Color(0xFFEDEDED),
  cardRadius: 14,
);

/// E-prescription (design 22): navy title, an Active chip, the medication and details cards, Pick up and Delivery.
class EPrescriptionPreview extends StatelessWidget {
  const EPrescriptionPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = kitThemeData(context, _navy);
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: _navy.inkSoft)),
    );
    Widget section(String text) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(text, style: theme.textTheme.titleLarge?.copyWith(color: _navy.inkSoft, fontWeight: FontWeight.w400)),
    );
    Widget button(String text) => Expanded(
      child: Container(
        height: 56,
        decoration: BoxDecoration(color: _navy.primary, borderRadius: BorderRadius.circular(12)),
        alignment: Alignment.center,
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500)),
      ),
    );
    return KitScaffold(
      palette: _navy,
      title: '',
      bottom: Row(children: [button(l.rxPickUp), const SizedBox(width: 14), button(l.rxDelivery)]),
      children: [
        Text(
          l.previewEPrescriptionTitle,
          style: theme.textTheme.displaySmall?.copyWith(color: _navy.primary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFF4DD091), borderRadius: BorderRadius.circular(6)),
            child: Text(l.chipActive, style: TextStyle(color: _navy.primary, fontWeight: FontWeight.w600, fontSize: 16)),
          ),
        ),
        section(l.rxMedication),
        KitCard(
          palette: _navy,
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  KitBar(_navy, width: 170, height: 16, color: _navy.primary.withValues(alpha: 0.18)),
                  const Spacer(),
                  Icon(Icons.medication_outlined, color: _navy.primary),
                ],
              ),
              label(l.rxFrequency),
              const KitBar(_navy, width: 190, height: 14),
              const SizedBox(height: 8),
              const KitBar(_navy, width: 150, height: 14),
              label(l.rxComments),
              const KitBar(_navy, width: 140, height: 14),
            ],
          ),
        ),
        section(l.rxDetailsTitle),
        KitCard(
          palette: _navy,
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              label(l.rxId),
              const KitBar(_navy, width: 240, height: 14),
              label(l.rxIssued),
              const KitBar(_navy, width: 130, height: 14),
            ],
          ),
        ),
      ],
    );
  }
}

const _dark = KitPalette(
  bg: Color(0xFF05070F),
  card: Color(0xFF111827),
  ink: Colors.white,
  inkSoft: Color(0xFF9CA3AF),
  primary: Color(0xFF84CC16),
  onPrimary: Color(0xFF05070F),
  chip: Color(0xFF111827),
  cardRadius: 22,
  dark: true,
);

/// A medicine picture stand-in: a round dark disc with a pale tablet.
class _Pills extends StatelessWidget {
  const _Pills({this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(color: Colors.black, shape: BoxShape.circle),
    child: Center(
      child: Transform.rotate(
        angle: -0.5,
        child: Container(
          width: size * 0.56,
          height: size * 0.3,
          decoration: BoxDecoration(color: const Color(0xFFE9DDB5), borderRadius: BorderRadius.circular(size)),
        ),
      ),
    ),
  );
}

/// Prescription details (design 23, left): the medicine, an Active chip, and an overview table.
class PrescriptionDetailPreview extends StatelessWidget {
  const PrescriptionDetailPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = kitThemeData(context, _dark);
    Widget row(IconData icon, String name) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 22, color: _dark.inkSoft),
          const SizedBox(width: 14),
          Text(name, style: theme.textTheme.bodyLarge?.copyWith(color: _dark.inkSoft)),
          const Spacer(),
          const KitBar(_dark, width: 80, height: 12),
        ],
      ),
    );
    return KitScaffold(
      palette: _dark,
      title: l.previewRxDetailTitle,
      children: [
        const Center(child: _Pills(size: 96)),
        const SizedBox(height: 14),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: _dark.primary, borderRadius: BorderRadius.circular(12)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check, size: 18, color: _dark.onPrimary),
                const SizedBox(width: 6),
                Text(l.chipActive, style: TextStyle(color: _dark.onPrimary, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Center(child: KitBar(_dark, width: 220, height: 20)),
        const SizedBox(height: 10),
        const Center(child: KitBar(_dark, width: 170, height: 12)),
        const SizedBox(height: 10),
        const Center(child: KitBar(_dark, width: 250, height: 12)),
        const SizedBox(height: 18),
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(color: Color(0xFF1F2937), shape: BoxShape.circle),
              child: const Icon(Icons.person, size: 16, color: Colors.white54),
            ),
            const SizedBox(width: 10),
            Text(l.rxPrescribedBy, style: theme.textTheme.bodyMedium?.copyWith(color: _dark.inkSoft)),
            const SizedBox(width: 10),
            const KitBar(_dark, width: 90, height: 12),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 10),
          child: Text(l.rxOverview, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ),
        KitCard(
          palette: _dark,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Column(
            children: [
              row(Icons.sell_outlined, l.rxBrand),
              row(Icons.attach_money, l.rxPrice),
              row(Icons.local_pharmacy_outlined, l.previewPharmacyTitle),
              row(Icons.local_shipping_outlined, l.rxDeliveryMethod),
              row(Icons.info_outline, l.previewStatus),
            ],
          ),
        ),
      ],
    );
  }
}

/// Set refill reminder (design 23, middle): an intro and one card per reminder with a switch and a progress bar.
class RefillReminderPreview extends StatelessWidget {
  const RefillReminderPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = kitThemeData(context, _dark);
    Widget reminder(Color progress, double value) => KitCard(
      palette: _dark,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _Pills(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.refillDue, style: theme.textTheme.bodySmall?.copyWith(color: _dark.inkSoft)),
                    const SizedBox(height: 6),
                    const KitBar(_dark, width: 130, height: 14),
                  ],
                ),
              ),
              Container(
                width: 52,
                height: 30,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: const Color(0xFF374151), borderRadius: BorderRadius.circular(20)),
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(l.refillLeft, style: theme.textTheme.bodyMedium?.copyWith(color: _dark.inkSoft)),
              const Spacer(),
              const KitBar(_dark, width: 28, height: 12),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 6,
              color: progress,
              backgroundColor: const Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(l.refillLast, style: theme.textTheme.bodySmall?.copyWith(color: _dark.inkSoft)),
              const SizedBox(width: 8),
              const KitBar(_dark, width: 70, height: 10),
            ],
          ),
        ],
      ),
    );
    return KitScaffold(
      palette: _dark,
      title: l.previewRefillTitle,
      bottom: Container(
        height: 54,
        decoration: BoxDecoration(color: _dark.primary, borderRadius: BorderRadius.circular(18)),
        alignment: Alignment.center,
        child: Icon(Icons.add_circle_outline, color: _dark.onPrimary),
      ),
      children: [
        Text(l.refillIntro, style: theme.textTheme.bodyLarge?.copyWith(color: _dark.inkSoft)),
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 12),
          child: Text(l.refillAll, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ),
        reminder(_dark.primary, 0.55),
        reminder(const Color(0xFFF43F5E), 0.2),
        reminder(_dark.primary, 0.8),
      ],
    );
  }
}

/// A lifebuoy drawn in code (design 23, right).
class _LifebuoyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 6;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.42
      ..color = const Color(0xFFE5E7EB);
    canvas.drawCircle(c, r * 0.8, ring);
    final red = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.42
      ..strokeCap = StrokeCap.butt
      ..color = const Color(0xFFF43F5E);
    for (var i = 0; i < 4; i++) {
      final start = i * math.pi / 2 - 0.3;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.8), start, 0.6, false, red);
    }
  }

  @override
  bool shouldRepaint(_LifebuoyPainter old) => false;
}

/// "I need help with my prescription" (design 23, right): a lifebuoy, a message and two contact buttons.
class PrescriptionHelpPreview extends StatelessWidget {
  const PrescriptionHelpPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = kitThemeData(context, _dark);
    return KitScaffold(
      palette: _dark,
      title: '',
      children: [
        const SizedBox(height: 8),
        Center(child: SizedBox(width: 150, height: 150, child: CustomPaint(painter: _LifebuoyPainter()))),
        const SizedBox(height: 22),
        Text(
          l.helpTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Text(
          l.helpBody,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(color: _dark.inkSoft),
        ),
        const SizedBox(height: 28),
        Container(
          height: 58,
          decoration: BoxDecoration(color: _dark.primary, borderRadius: BorderRadius.circular(22)),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  l.helpChat,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: _dark.onPrimary, fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.chat_bubble_outline, color: _dark.onPrimary, size: 20),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          height: 58,
          decoration: BoxDecoration(border: Border.all(color: _dark.primary), borderRadius: BorderRadius.circular(22)),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.smart_toy_outlined, color: _dark.primary),
              const SizedBox(width: 10),
              Text(l.helpAssistant, style: TextStyle(color: _dark.primary, fontWeight: FontWeight.w700, fontSize: 16)),
            ],
          ),
        ),
      ],
    );
  }
}

const _rx = KitPalette(
  bg: Color(0xFFF5F6FA),
  card: Colors.white,
  ink: Color(0xFF1B2140),
  inkSoft: Color(0xFF5B7599),
  primary: Color(0xFFF22A2A),
  onPrimary: Colors.white,
  chip: Colors.white,
  cardRadius: 22,
);

/// Not a real QR code: three corner squares and pale modules, so it cannot be scanned or mistaken for a code.
class _QrPlaceholderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const n = 25;
    final cell = size.width / n;
    final paint = Paint()..color = const Color(0xFFD5D9E4);
    final dark = Paint()..color = const Color(0xFFB4BACB);
    void finder(int x, int y) {
      canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, 7 * cell, 7 * cell), dark);
      canvas.drawRect(Rect.fromLTWH((x + 1) * cell, (y + 1) * cell, 5 * cell, 5 * cell), Paint()..color = Colors.white);
      canvas.drawRect(Rect.fromLTWH((x + 2) * cell, (y + 2) * cell, 3 * cell, 3 * cell), dark);
    }

    final random = math.Random(7);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final inFinder = (x < 8 && y < 8) || (x > n - 9 && y < 8) || (x < 8 && y > n - 9);
        if (!inFinder && random.nextBool()) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), paint);
        }
      }
    }
    finder(0, 0);
    finder(n - 7, 0);
    finder(0, n - 7);
  }

  @override
  bool shouldRepaint(_QrPlaceholderPainter old) => false;
}

/// Prescription with a QR code (design 25): the code card, an expiry chip, "mark as collected" and detail rows.
class PrescriptionQrPreview extends StatelessWidget {
  const PrescriptionQrPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = kitThemeData(context, _rx);
    Widget row(IconData icon, String name) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: _rx.inkSoft),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: theme.textTheme.bodyMedium?.copyWith(color: _rx.inkSoft)),
                const SizedBox(height: 6),
                const KitBar(_rx, width: 150, height: 14),
              ],
            ),
          ),
        ],
      ),
    );
    return KitScaffold(
      palette: _rx,
      title: '',
      children: [
        Center(
          child: Text(l.previewRxDetailTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 16),
        KitCard(
          palette: _rx,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          child: Column(
            children: [
              const KitBar(_rx, width: 200, height: 16),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFF59E0B), borderRadius: BorderRadius.circular(8)),
                child: Text(
                  l.qrExpires,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(width: 220, height: 220, child: CustomPaint(painter: _QrPlaceholderPainter())),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFF22C55E), borderRadius: BorderRadius.circular(8)),
                    child: const Text('—', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  const KitBar(_rx, width: 110, height: 14),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                height: 54,
                decoration: BoxDecoration(color: _rx.primary, borderRadius: BorderRadius.circular(14)),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_box_outlined, color: Colors.white),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        l.qrCollected,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 8),
          child: Text(l.previewRxDetailTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        ),
        KitCard(
          palette: _rx,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Column(
            children: [
              row(Icons.event_outlined, l.qrValidity),
              Divider(color: _rx.ink.withValues(alpha: 0.08), height: 1),
              row(Icons.medication_outlined, l.rxDose),
              Divider(color: _rx.ink.withValues(alpha: 0.08), height: 1),
              row(Icons.groups_outlined, l.qrIssuedBy),
            ],
          ),
        ),
      ],
    );
  }
}

const _green = KitPalette(
  bg: Color(0xFFFAFAFA),
  card: Colors.white,
  ink: Color(0xFF1D2B1D),
  inkSoft: Color(0xFF5E6B5E),
  primary: Color(0xFF5AAE3E),
  onPrimary: Colors.white,
  chip: Color(0xFFEDEDED),
  cardRadius: 20,
);
const _mint = Color(0xFFC9F4B8);
const _aqua = Color(0xFFBDE3E8);

/// The check-in steps of design 26 as pages you swipe through: welcome, today's program, checked in with a number, and
/// "now it's your turn". Patients are checked in by staff, so "I've arrived" is drawn but never acts, and numbers and
/// rooms are dashes: the API has no queue.
class CheckInPreview extends StatefulWidget {
  const CheckInPreview({super.key});

  @override
  State<CheckInPreview> createState() => _CheckInPreviewState();
}

class _CheckInPreviewState extends State<CheckInPreview> {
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
    final theme = kitThemeData(context, _green);
    Widget primaryButton(String text) => Container(
      height: 54,
      decoration: BoxDecoration(color: _green.primary, borderRadius: BorderRadius.circular(14)),
      alignment: Alignment.center,
      child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
    );
    Widget tile(IconData icon) => Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, size: 20, color: _green.ink),
        ),
        const SizedBox(height: 6),
        const KitBar(_green, width: 50, height: 10),
      ],
    );

    final welcome = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.center, colors: [_mint, Color(0xFFFAFAFA)]),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(flex: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
            decoration: BoxDecoration(border: Border.all(color: _green.primary, width: 3)),
            child: Text(
              'Afya\nHub',
              style: theme.textTheme.displaySmall?.copyWith(color: _green.primary, fontWeight: FontWeight.w900, height: 1),
            ),
          ),
          const Spacer(),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(l.ciWelcome, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(l.ciVerify, style: theme.textTheme.bodyMedium?.copyWith(color: _green.inkSoft)),
          ),
          const Spacer(),
          primaryButton(l.ciStart),
        ],
      ),
    );

    final program = ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('${l.ciHi} ', style: theme.textTheme.titleMedium),
                      const KitBar(_green, width: 60, height: 14),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(l.ciProgram, style: theme.textTheme.bodySmall?.copyWith(color: _green.inkSoft)),
                ],
              ),
            ),
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.notifications_none),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Text(l.ciNextUp, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text(l.ciSeeDetails, style: TextStyle(color: _green.primary, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: _mint, borderRadius: BorderRadius.circular(20)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const KitBar(_green, width: 120, height: 16),
                  const Spacer(),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                    child: Icon(Icons.event_available_outlined, color: _green.primary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.place_outlined, size: 16, color: _green.ink),
                  const SizedBox(width: 6),
                  const KitBar(_green, width: 110, height: 10),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.schedule, size: 16, color: _green.ink),
                  const SizedBox(width: 6),
                  const KitBar(_green, width: 60, height: 10),
                  const Spacer(),
                  Icon(Icons.check_circle_outline, size: 16, color: _green.ink),
                  const SizedBox(width: 6),
                  Text(l.ciUpcoming, style: theme.textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 14),
              primaryButton(l.ciArrived),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Text(l.ciOther, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text(l.ciSeeAll, style: TextStyle(color: _green.primary, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var i = 0; i < 2; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(
                child: KitCard(
                  palette: _green,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(color: _mint, borderRadius: BorderRadius.circular(12)),
                        child: Icon(Icons.event_available_outlined, size: 20, color: _green.primary),
                      ),
                      const SizedBox(height: 10),
                      const KitBar(_green, width: 70, height: 12),
                      const SizedBox(height: 8),
                      const KitBar(_green, width: 50, height: 10),
                      const SizedBox(height: 10),
                      Container(
                        height: 30,
                        decoration: BoxDecoration(
                          border: Border.all(color: _green.primary),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Text(l.rxDetails, style: TextStyle(color: _green.primary, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );

    Widget status({
      required Color top,
      required Widget hero,
      required String title,
      required String body,
      required Widget heading,
    }) => Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
          decoration: BoxDecoration(color: top, borderRadius: const BorderRadius.vertical(bottom: Radius.elliptical(400, 50))),
          child: Column(
            children: [
              heading,
              const SizedBox(height: 18),
              hero,
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [tile(Icons.schedule), tile(Icons.check_circle_outline)],
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const Divider(height: 28),
                Text(body, style: theme.textTheme.bodyLarge?.copyWith(color: _green.inkSoft)),
                const Spacer(),
                primaryButton(l.continueLabel),
              ],
            ),
          ),
        ),
      ],
    );

    final checkedIn = status(
      top: _aqua,
      heading: Text(l.ciCheckedIn, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
      hero: Column(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(color: const Color(0xFF3FBF4E), borderRadius: BorderRadius.circular(28)),
            child: const Icon(Icons.check, color: Colors.white, size: 60),
          ),
          const SizedBox(height: 16),
          Text('${l.ciNumber} — — —', style: theme.textTheme.titleLarge),
        ],
      ),
      title: l.ciLobby,
      body: l.ciWait,
    );

    final yourTurn = status(
      top: _mint,
      heading: Text(l.ciYourTurn, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
      hero: Column(
        children: [
          SizedBox(
            width: 120,
            height: 120,
            child: Row(
              children: [
                Container(
                  width: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFF60A5FA),
                    border: Border.all(color: const Color(0xFF3B82F6), width: 3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Expanded(child: Container(color: const Color(0xFFE6FBE0))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text('${l.ciRoom} — —', style: theme.textTheme.titleLarge),
        ],
      ),
      title: l.ciInfo,
      body: l.ciCalledBody,
    );

    final pages = [welcome, program, checkedIn, yourTurn];
    return Theme(
      data: theme.copyWith(scaffoldBackgroundColor: _green.bg),
      child: Scaffold(
        backgroundColor: _green.bg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [KitBackButton(palette: _green), const SizedBox(height: 8), KitNotice(palette: _green)],
                ),
              ),
              Expanded(
                child: ExcludeSemantics(
                  child: PageView(controller: _controller, onPageChanged: (i) => setState(() => _page = i), children: pages),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12, top: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _page ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == _page ? _green.primary : const Color(0xFFD4D4D8),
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
