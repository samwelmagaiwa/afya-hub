import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/pharmacy_models.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/state_views.dart';

/// The queue of one of the workplaces where the signed-in person is approved.
class WorkPlaceQueue<T> extends ConsumerStatefulWidget {
  const WorkPlaceQueue({
    super.key,
    required this.title,
    required this.noWorkplace,
    required this.empty,
    required this.places,
    required this.queue,
    required this.itemTitle,
    required this.itemSubtitle,
    required this.itemStatus,
    required this.open,
  });

  final String title;
  final String noWorkplace;
  final String empty;
  final FutureProvider<List<MyPharmacy>> places;
  final FutureProvider<List<T>> Function(String facilityId) queue;
  final String Function(T) itemTitle;
  final String Function(BuildContext, T) itemSubtitle;
  final (String, Tone) Function(T) itemStatus;
  final Widget Function(String facilityId, T item) open;

  @override
  ConsumerState<WorkPlaceQueue<T>> createState() => _WorkPlaceQueueState<T>();
}

class _WorkPlaceQueueState<T> extends ConsumerState<WorkPlaceQueue<T>> {
  String? _facilityId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: AsyncBody<List<MyPharmacy>>(
        value: ref.watch(widget.places),
        onRetry: () => ref.invalidate(widget.places),
        data: (mine) {
          if (mine.isEmpty) return EmptyView(icon: Icons.business_outlined, title: widget.noWorkplace);
          final selected = mine.any((p) => p.facilityId == _facilityId) ? _facilityId! : mine.first.facilityId;
          final queue = widget.queue(selected);
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(queue),
            child: ListView(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              children: [
                if (mine.length > 1) ...[
                  DropdownButtonFormField<String>(
                    initialValue: selected,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.dxWorkplace),
                    items: [for (final p in mine) DropdownMenuItem(value: p.facilityId, child: Text(p.name))],
                    onChanged: (id) => setState(() => _facilityId = id),
                  ),
                  const SizedBox(height: AfyaSpacing.m),
                ],
                AsyncBody<List<T>>(
                  value: ref.watch(queue),
                  onRetry: () => ref.invalidate(queue),
                  data: (items) => items.isEmpty
                      ? SoftCard(child: Text(widget.empty))
                      : Column(
                          children: [
                            for (final item in items)
                              CardTile(
                                title: widget.itemTitle(item),
                                subtitle: widget.itemSubtitle(context, item),
                                trailing: StatusChip(
                                  label: widget.itemStatus(item).$1,
                                  tone: widget.itemStatus(item).$2,
                                ),
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(builder: (_) => widget.open(selected, item)),
                                  );
                                  ref.invalidate(queue);
                                },
                              ),
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
