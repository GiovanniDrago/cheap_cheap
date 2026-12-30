import 'package:cheapcheap/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_cloud_sync_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('offline state ignores cloud sync operations', () async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.create();

    expect(state.cloudEnabled, isFalse);
    await state.pushToCloud();
    await state.pullFromCloud();
    await state.syncNow();

    expect(state.syncStatus, SyncStatus.idle);
    expect(state.isSignedIn, isFalse);
  });

  test('cloud state pushes and pulls through the configured service', () async {
    SharedPreferences.setMockInitialValues({});
    final service = FakeCloudSyncService()
      ..signedIn = true
      ..email = 'user@example.com';
    final state = await AppState.create(cloudService: service);

    await state.pushToCloud();

    expect(state.syncStatus, SyncStatus.synced);
    expect(state.syncEmail, 'user@example.com');
    expect(service.preferences, isNotNull);
    expect(service.data['state'], isNotNull);

    final restored = await AppState.create(cloudService: service);
    await restored.pullFromCloud();
    expect(restored.syncStatus, SyncStatus.synced);
    expect(restored.syncEmail, 'user@example.com');
  });
}
