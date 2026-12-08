import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/permissions_service.dart';
import '../../state/providers.dart';
import '../screens/diagnostics_screen.dart';
import 'common.dart';

/// Shown only when something will stop alerts from arriving, with a tap to fix it.
class StatusBanner extends ConsumerWidget {
  const StatusBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perms = ref.watch(permissionsProvider).valueOrNull;
    final refresh = ref.watch(refreshProvider);
    final cs = Theme.of(context).colorScheme;
    final st = refresh.status;

    late final IconData icon;
    late final Color color;
    late final String text;
    late final VoidCallback onTap;

    if (perms != null && perms.alertsBlocked) {
      icon = Icons.notifications_off;
      color = cs.error;
      text = 'Notifications are off. Tap to turn them on.';
      onTap = () async {
        await PermissionsService.requestNotifications();
        ref.invalidate(permissionsProvider);
        ref
            .read(refreshProvider.notifier)
            .run('permission granted', useGps: false);
      };
    } else if (st.error != null) {
      icon = Icons.warning_amber_rounded;
      color = cs.error;
      text = st.error!;
      onTap = () => _openDiagnostics(context);
    } else if (perms != null && perms.alertsMayBeLate) {
      icon = Icons.error_outline;
      color = Colors.orange.shade700;
      text = perms.exactAlarms != PermState.granted
          ? 'Alerts may be late: allow exact alarms.'
          : 'Alerts may be late: battery saver can stop them.';
      onTap = () async {
        if (perms.exactAlarms != PermState.granted) {
          await PermissionsService.requestExactAlarms();
        } else {
          await PermissionsService.requestBatteryExemption();
        }
        ref.invalidate(permissionsProvider);
        ref
            .read(refreshProvider.notifier)
            .run('permission granted', useGps: false);
      };
    } else {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, size: 14, color: color),
            ],
          ),
        ),
      ),
    );
  }

  void _openDiagnostics(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const DiagnosticsScreen()));
}
