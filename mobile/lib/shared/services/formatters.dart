import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../core/constants/east_africa_time.dart';

/// Dates and times as the person reads them: Tanzania time (EAT), in the app language.
class Fmt {
  const Fmt._();

  static String _locale(BuildContext context) => Localizations.localeOf(context).languageCode;

  /// "Tue, 9 Dec 2026"
  static String day(BuildContext context, DateTime instant) =>
      DateFormat.yMMMEd(_locale(context)).format(toEat(instant));

  /// "09:00" (24-hour, as the web app and the designs for clinical lists do)
  static String time(BuildContext context, DateTime instant) => DateFormat.Hm(_locale(context)).format(toEat(instant));

  /// "Tue, 9 Dec 2026, 09:00"
  static String dayAndTime(BuildContext context, DateTime instant) =>
      '${day(context, instant)}, ${time(context, instant)}';

  /// "09:00 - 09:30"
  static String range(BuildContext context, DateTime start, DateTime end) =>
      '${time(context, start)} - ${time(context, end)}';

  /// "Dec 2026"
  static String month(BuildContext context, DateTime instant) =>
      DateFormat.yMMMM(_locale(context)).format(toEat(instant));

  /// Short weekday ("Mon")
  static String weekday(BuildContext context, DateTime instant) =>
      DateFormat.E(_locale(context)).format(toEat(instant));

  /// Short month ("Dec")
  static String shortMonth(BuildContext context, DateTime instant) =>
      DateFormat.MMM(_locale(context)).format(toEat(instant));

  /// Day of month ("9")
  static String dayOfMonth(DateTime instant) => toEat(instant).day.toString();

  /// "12.4 km" (the API already rounds to 0.1 km)
  static String distance(BuildContext context, double km) => '${NumberFormat('0.0', _locale(context)).format(km)} km';

  /// `yyyy-MM-dd` for the API.
  static String apiDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  /// Whole Tanzanian shillings with thousands separators, e.g. `TSh 25,000`. The amount comes from the server.
  static String tzs(BuildContext context, int amount) =>
      'TSh ${NumberFormat.decimalPattern(_locale(context)).format(amount)}';

  /// A `yyyy-MM-dd` string from the API, shown as a date.
  static String dateString(BuildContext context, String apiDate) {
    final d = DateTime.tryParse(apiDate);
    if (d == null) return apiDate;
    return DateFormat.yMMMd(_locale(context)).format(d);
  }
}
