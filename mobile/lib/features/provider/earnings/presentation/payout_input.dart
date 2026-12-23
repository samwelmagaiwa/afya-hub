/// Reads what the person typed into the payout amount field. Only whole shillings are accepted: digits, with spaces and
/// commas allowed as thousands separators. A decimal point, a sign, letters or an empty field give null and nothing is
/// sent. The server checks the amount again.
int? parsePayoutAmount(String text) {
  final t = text.trim().replaceAll(RegExp(r'[ ,]'), '');
  if (!RegExp(r'^[0-9]{1,9}$').hasMatch(t)) return null;
  return int.parse(t);
}
