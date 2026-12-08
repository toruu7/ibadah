import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/prayer.dart';
import '../core/prayer_calc.dart';
import '../core/settings.dart';
import '../services/hadith_service.dart';
import '../services/permissions_service.dart';
import '../services/refresh_service.dart';
import '../services/store.dart';

/// Settings loaded in main() before the first frame; overridden there.
final initialSettingsProvider = Provider<AppSettings>(
  (_) => throw UnimplementedError(),
);

final settingsProvider = StateNotifierProvider<SettingsController, AppSettings>(
  (ref) {
    return SettingsController(ref, ref.watch(initialSettingsProvider));
  },
);

class SettingsController extends StateNotifier<AppSettings> {
  SettingsController(this._ref, super.state);
  final Ref _ref;
  Timer? _debounce;

  /// Saves the change and, if it affects alerts, rebooks them shortly after.
  Future<void> update(AppSettings next, {bool reschedule = true}) async {
    state = next;
    await Store.saveSettings(next);
    if (!reschedule) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      _ref
          .read(refreshProvider.notifier)
          .run('settings changed', useGps: false);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

/// Status of the last refresh plus whether one is running now.
class RefreshState {
  const RefreshState(this.status, {this.running = false});
  final RefreshStatus status;
  final bool running;
}

final initialStatusProvider = Provider<RefreshStatus>(
  (_) => const RefreshStatus(),
);

final refreshProvider = StateNotifierProvider<RefreshController, RefreshState>((
  ref,
) {
  return RefreshController(ref, ref.watch(initialStatusProvider));
});

class RefreshController extends StateNotifier<RefreshState> {
  RefreshController(this._ref, RefreshStatus initial)
    : super(RefreshState(initial));
  final Ref _ref;

  Future<void> run(String reason, {bool useGps = true}) async {
    state = RefreshState(state.status, running: true);
    final result = await RefreshService.refresh(reason, useGps: useGps);
    // Location or city may have changed during the refresh.
    final saved = await Store.loadSettings();
    final ctrl = _ref.read(settingsProvider.notifier);
    if (saved.latitude != ctrl.state.latitude ||
        saved.longitude != ctrl.state.longitude ||
        saved.city != ctrl.state.city) {
      ctrl.state = ctrl.state.copyWith(
        latitude: saved.latitude,
        longitude: saved.longitude,
        city: saved.city,
      );
    }
    if (mounted) state = RefreshState(result);
    _ref.invalidate(permissionsProvider);
  }
}

/// Current local date; changes at midnight.
final dateProvider = StreamProvider<DateTime>((ref) async* {
  DateTime today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  var d = today();
  yield d;
  while (true) {
    final n = DateTime.now();
    final midnight = DateTime(n.year, n.month, n.day + 1);
    await Future<void>.delayed(
      midnight.difference(n) + const Duration(seconds: 1),
    );
    d = today();
    yield d;
  }
});

/// Yesterday, today and tomorrow, or null if there is no location yet.
final threeDaysProvider = Provider<List<PrayerDay>?>((ref) {
  final s = ref.watch(settingsProvider);
  final today =
      ref.watch(dateProvider).valueOrNull ??
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
  if (!s.hasLocation) return null;
  return PrayerCalc.days(
    s.latitude!,
    s.longitude!,
    DateTime(today.year, today.month, today.day - 1),
    3,
  );
});

/// Prayer times for any local date.
final dayProvider = Provider.family<PrayerDay?, DateTime>((ref, date) {
  final s = ref.watch(settingsProvider);
  if (!s.hasLocation) return null;
  return PrayerCalc.day(s.latitude!, s.longitude!, date);
});

final hadithProvider = FutureProvider<Hadith?>((ref) {
  ref.watch(dateProvider);
  return HadithService.today();
});

final permissionsProvider = FutureProvider<PermissionSnapshot>((ref) {
  return PermissionsService.snapshot();
});
