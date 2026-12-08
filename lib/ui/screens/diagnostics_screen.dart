import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/planner.dart';
import '../../services/notification_scheduler.dart';
import '../../state/providers.dart';
import '../widgets/common.dart';

/// What is actually booked on this phone, plus test alerts. Lets the author check a
/// family member's phone without logcat.
class DiagnosticsScreen extends ConsumerStatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  ConsumerState<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends ConsumerState<DiagnosticsScreen> {
  late Future<List<PendingNotificationRequest>> _pending =
      NotificationScheduler.pending();

  void _reload() => setState(() => _pending = NotificationScheduler.pending());

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(refreshProvider);
    final st = r.status;
    final cs = Theme.of(context).colorScheme;
    final dt = DateFormat('d MMM, h:mm a');
    final s = ref.watch(settingsProvider);

    return AppPage(
      title: 'Alert Status',
      showBack: true,
      children: [
        InsetSection(
          header: 'Last refresh',
          children: [
            ListRow(
              title: 'When',
              trailing: Text(
                st.lastRefresh == null ? '—' : dt.format(st.lastRefresh!),
              ),
            ),
            ListRow(
              title: 'Why',
              trailing: Text(st.reason.isEmpty ? '—' : st.reason),
            ),
            ListRow(title: 'Alerts booked', trailing: Text('${st.alertCount}')),
            ListRow(
              title: 'Booked until',
              trailing: Text(
                st.scheduledThrough == null
                    ? '—'
                    : dt.format(st.scheduledThrough!),
              ),
            ),
            ListRow(
              title: 'Alarm type',
              trailing: Text(
                st.exact ? 'Exact' : 'Inexact (may be late)',
                style: TextStyle(color: st.exact ? null : cs.error),
              ),
            ),
            ListRow(
              title: 'Location',
              subtitle: s.hasLocation
                  ? '${s.city}\n${s.latitude!.toStringAsFixed(4)}, '
                        '${s.longitude!.toStringAsFixed(4)}'
                  : 'Not set',
            ),
            if (st.error != null)
              ListRow(title: 'Error', subtitle: st.error, destructive: true),
          ],
        ),
        InsetSection(
          header: 'Actions',
          children: [
            ListRow(
              leading: Icons.refresh,
              title: 'Rebook all alerts now',
              trailing: r.running
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
              onTap: r.running
                  ? null
                  : () async {
                      await ref.read(refreshProvider.notifier).run('manual');
                      _reload();
                    },
            ),
            ListRow(
              leading: Icons.notifications_none,
              title: 'Send a test alert now',
              onTap: NotificationScheduler.testNow,
            ),
            ListRow(
              leading: Icons.timer_outlined,
              title: 'Send a test alert in 1 minute',
              subtitle:
                  'Lock the phone after tapping. Uses the same path as prayer alerts.',
              onTap: () async {
                final at = await NotificationScheduler.testInOneMinute();
                _reload();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text(
                      'Test alert booked for ${DateFormat.jms().format(at)}',
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        FutureBuilder<List<PendingNotificationRequest>>(
          future: _pending,
          builder: (context, snap) {
            final list = snap.data ?? const [];
            final shown = list.take(40).toList();
            return InsetSection(
              header: 'Next booked alerts (${list.length} in total)',
              children: [
                if (!snap.hasData)
                  const ListRow(title: 'Loading…')
                else if (list.isEmpty)
                  const ListRow(title: 'Nothing booked')
                else
                  for (final p in shown)
                    ListRow(
                      title: p.title ?? '#${p.id}',
                      subtitle: p.body,
                      trailing: Text(
                        p.id >= AlertPlanner.firstPrayerId ? '' : 'system',
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ],
    );
  }
}
