import 'package:cheapcheap/cloud/cloud_config.dart';
import 'package:cheapcheap/services/cloud_sync_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService implements CloudSyncService {
  SupabaseClient get _client => Supabase.instance.client;

  Session? get currentSession => _client.auth.currentSession;
  User? get currentUser => _client.auth.currentUser;
  @override
  bool get isSignedIn => currentUser != null;
  @override
  String? get currentUserEmail => currentUser?.email;
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  @override
  Future<bool> signUp(String email, String password) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: CloudConfig.emailRedirectUrl,
    );
    return response.session != null;
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<Map<String, dynamic>?> getApplication() async {
    return _client
        .from('applications')
        .select()
        .eq('app_key', CloudConfig.appKey)
        .maybeSingle();
  }

  @override
  Future<String?> getApplicationId() async {
    final app = await getApplication();
    return app?['id'] as String?;
  }

  @override
  Future<void> registerAppLink(String applicationId) async {
    if (!isSignedIn) return;
    final userId = currentUser!.id;
    await _client.from('user_applications').upsert({
      'user_id': userId,
      'application_id': applicationId,
    });
  }

  @override
  Future<bool> hasCloudData(String applicationId) async {
    final userId = currentUser!.id;

    final prefsRow = await _client
        .from('app_preferences')
        .select('id')
        .eq('user_id', userId)
        .eq('application_id', applicationId)
        .maybeSingle();

    final dataRow = await _client
        .from('app_data')
        .select('id')
        .eq('user_id', userId)
        .eq('application_id', applicationId)
        .limit(1)
        .maybeSingle();

    return prefsRow != null || dataRow != null;
  }

  @override
  Future<void> pushPreferences(
    String applicationId,
    Map<String, dynamic> preferences,
  ) async {
    final userId = currentUser!.id;
    await _client.from('app_preferences').upsert({
      'user_id': userId,
      'application_id': applicationId,
      'preferences': preferences,
    }, onConflict: 'user_id,application_id');
  }

  @override
  Future<Map<String, dynamic>?> pullPreferences(String applicationId) async {
    final userId = currentUser!.id;
    final row = await _client
        .from('app_preferences')
        .select('preferences')
        .eq('user_id', userId)
        .eq('application_id', applicationId)
        .maybeSingle();

    if (row == null) return null;
    return Map<String, dynamic>.from(row['preferences'] as Map);
  }

  @override
  Future<void> pushAppData(
    String applicationId,
    String dataType,
    Map<String, dynamic> data,
  ) async {
    final userId = currentUser!.id;
    await _client.from('app_data').upsert({
      'user_id': userId,
      'application_id': applicationId,
      'data_type': dataType,
      'data': data,
    }, onConflict: 'user_id,application_id,data_type');
  }

  @override
  Future<Map<String, dynamic>?> pullAppData(
    String applicationId,
    String dataType,
  ) async {
    final userId = currentUser!.id;
    final row = await _client
        .from('app_data')
        .select('data')
        .eq('user_id', userId)
        .eq('application_id', applicationId)
        .eq('data_type', dataType)
        .maybeSingle();

    if (row == null) return null;
    return Map<String, dynamic>.from(row['data'] as Map);
  }
}
