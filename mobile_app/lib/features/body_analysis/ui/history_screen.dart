import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_locale.dart';
import 'analysis_notifier.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.watch(analysisNotifierProvider);
    if (notifier.history.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(AppLocale.text(context, 'history_empty')),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.go('/new'),
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(AppLocale.text(context, 'app_new')),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Semantics(
            button: true,
            label: AppLocale.text(context, 'delete_saved_data_semantics'),
            child: OutlinedButton.icon(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text(AppLocale.text(context, 'delete_gdpr_title')),
                    content: Text(AppLocale.text(context, 'delete_gdpr_body')),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(AppLocale.text(context, 'cancel')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(AppLocale.text(context, 'delete_all')),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await notifier.deleteAll();
                }
              },
              icon: const Icon(Icons.delete_sweep),
              label: Text(AppLocale.text(context, 'delete_all_data')),
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: notifier.history.length,
            itemBuilder: (context, index) {
              final record = notifier.history[index];
              return Semantics(
                label: AppLocale.text(
                  context,
                  'history_record_semantics',
                  values: {
                    'date': record.createdAt.toString(),
                    'bfp': record.bfp.toStringAsFixed(1),
                  },
                ),
                child: Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: ListTile(
                    minVerticalPadding: 12,
                    title: Text(
                      '${record.bfp.toStringAsFixed(1)}% ${AppLocale.text(context, 'bfp')}',
                    ),
                    subtitle: Text(
                      AppLocale.text(
                        context,
                        'history_subtitle',
                        values: {
                          'leanMass': record.leanMassKg.toStringAsFixed(1),
                          'date': record.createdAt.toLocal(),
                        },
                      ),
                    ),
                    trailing: IconButton(
                      tooltip: AppLocale.text(context, 'delete_this_analysis'),
                      onPressed: () => notifier.deleteRecord(record.id),
                      icon: const Icon(Icons.delete_outline),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                    ),
                    onTap: () {
                      notifier.openRecord(record);
                      context.go('/result');
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
