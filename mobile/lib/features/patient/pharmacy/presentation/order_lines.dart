import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/models/order_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/widgets/design_widgets.dart';

/// The medicines of an order with what the pharmacy answered; used by the patient and the pharmacist.
class OrderLines extends StatelessWidget {
  const OrderLines({super.key, required this.order});

  final PharmacyOrder order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final line in order.lines) ...[
            Text(
              '${line.medicine.ingredient} ${line.medicine.strength}',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(l.odAsked(line.quantity)),
            if (line.acceptedQuantity != null)
              Text(l.odAccepted(line.acceptedQuantity!, Fmt.tzs(context, line.unitPriceTzs ?? 0))),
            const SizedBox(height: 8),
          ],
          if (order.totalTzs != null)
            Text(
              l.odTotal(Fmt.tzs(context, order.totalTzs!)),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
        ],
      ),
    );
  }
}
