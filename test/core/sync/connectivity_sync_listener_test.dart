import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bible_ai/core/sync/connectivity_sync_scheduler.dart';

void main() {
  test('sync runs on reconnect but not while disconnected', () async {
    final events = StreamController<List<ConnectivityResult>>();
    var syncCalls = 0;
    final errors = <Object>[];
    final scheduler = ConnectivitySyncScheduler(
      events: events.stream,
      syncOnce: () async {
        syncCalls++;
      },
      nextRetryDelay: () async => null,
      onError: (error, stackTrace) => errors.add(error),
    );
    addTearDown(() async {
      scheduler.dispose();
      await events.close();
    });

    events.add([ConnectivityResult.none]);
    await Future<void>.delayed(Duration.zero);
    expect(syncCalls, 0);

    events.add([ConnectivityResult.wifi]);
    await Future<void>.delayed(Duration.zero);
    expect(syncCalls, 1);
    expect(errors, isEmpty);
  });

  test('sync failures are reported to the supplied error handler', () async {
    final events = StreamController<List<ConnectivityResult>>();
    final errors = <Object>[];
    final scheduler = ConnectivitySyncScheduler(
      events: events.stream,
      syncOnce: () async => throw StateError('sync failed'),
      nextRetryDelay: () async => null,
      onError: (error, stackTrace) => errors.add(error),
    );
    addTearDown(() async {
      scheduler.dispose();
      await events.close();
    });

    events.add([ConnectivityResult.mobile]);
    await Future<void>.delayed(Duration.zero);
    expect(errors, hasLength(1));
    expect(errors.single, isA<StateError>());
  });

  test('schedules and cancels retry timers based on connectivity', () async {
    final events = StreamController<List<ConnectivityResult>>();
    var syncCalls = 0;
    var retries = 0;
    final scheduler = ConnectivitySyncScheduler(
      events: events.stream,
      syncOnce: () async {
        syncCalls++;
      },
      nextRetryDelay: () async {
        retries++;
        return const Duration(milliseconds: 5);
      },
      onError: (error, stackTrace) => fail('$error'),
    );
    addTearDown(() async {
      scheduler.dispose();
      await events.close();
    });

    events.add([ConnectivityResult.wifi]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(syncCalls, greaterThan(1));
    expect(retries, greaterThan(0));

    events.add([ConnectivityResult.none]);
    await Future<void>.delayed(Duration.zero);
    final callsWhenDisconnected = syncCalls;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(syncCalls, callsWhenDisconnected);
  });
}
