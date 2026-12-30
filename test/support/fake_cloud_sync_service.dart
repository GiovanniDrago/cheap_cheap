import 'package:cheapcheap/services/cloud_sync_service.dart';

class FakeCloudSyncService implements CloudSyncService {
  bool signedIn = false;
  String? email;
  Map<String, dynamic>? preferences;
  Map<String, Map<String, dynamic>> data = {};

  @override
  bool get isSignedIn => signedIn;

  @override
  String? get currentUserEmail => email;

  @override
  Future<bool> signUp(String email, String password) async {
    this.email = email;
    signedIn = true;
    return true;
  }

  @override
  Future<void> signIn(String email, String password) async {
    this.email = email;
    signedIn = true;
  }

  @override
  Future<void> signOut() async {
    signedIn = false;
    email = null;
  }

  @override
  Future<String?> getApplicationId() async => 'app-id';

  @override
  Future<void> registerAppLink(String applicationId) async {}

  @override
  Future<bool> hasCloudData(String applicationId) async {
    return preferences != null || data.isNotEmpty;
  }

  @override
  Future<void> pushPreferences(
    String applicationId,
    Map<String, dynamic> preferences,
  ) async {
    this.preferences = preferences;
  }

  @override
  Future<Map<String, dynamic>?> pullPreferences(String applicationId) async {
    return preferences;
  }

  @override
  Future<void> pushAppData(
    String applicationId,
    String dataType,
    Map<String, dynamic> data,
  ) async {
    this.data[dataType] = data;
  }

  @override
  Future<Map<String, dynamic>?> pullAppData(
    String applicationId,
    String dataType,
  ) async {
    return data[dataType];
  }
}
