import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivitySyncScheduler {
  ConnectivitySyncScheduler({
    required Stream<List<ConnectivityResult>> events,
    required Future<void> Function() syncOnce,
    required Future<Duration?> Function() nextRetryDelay,
    required void Function(Object error, StackTrace stackTrace) onError,
  })  : _syncOnce = syncOnce,
        _nextRetryDelay = nextRetryDelay,
        _onError = onError {
    _subscription = events.listen(
      _onConnectivity,
      onError: _onError,
    );
  }

  final Future<void> Function() _syncOnce;
  final Future<Duration?> Function() _nextRetryDelay;
  final void Function(Object error, StackTrace stackTrace) _onError;
  late final StreamSubscription<List<ConnectivityResult>> _subscription;
  Timer? _retryTimer;
  bool _disposed = false;
  bool _disconnected = false;

  Future<void> runNow() async {
    if (_disposed) return;
    try {
      await _syncOnce();
      final retryDelay = await _nextRetryDelay();
      if (retryDelay == null) {
        _retryTimer?.cancel();
        _retryTimer = null;
      } else {
        _scheduleRetry(retryDelay);
      }
    } catch (error, stackTrace) {
      _onError(error, stackTrace);
    }
  }

  void _onConnectivity(List<ConnectivityResult> results) {
    if (_disposed) return;
    if (results.isEmpty ||
        results.every((result) => result == ConnectivityResult.none)) {
      _disconnected = true;
      _retryTimer?.cancel();
      _retryTimer = null;
      return;
    }
    _disconnected = false;
    unawaited(runNow());
  }

  void _scheduleRetry(Duration delay) {
    if (_disposed || _disconnected) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      unawaited(runNow());
    });
  }

  void dispose() {
    _disposed = true;
    _retryTimer?.cancel();
    unawaited(_subscription.cancel());
  }
}
