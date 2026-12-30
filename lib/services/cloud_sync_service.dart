/// Contract for optional cloud sync backends.
///
/// The local app only depends on this interface so the offline distribution
/// never imports or initialises a hosted cloud client.
abstract interface class CloudSyncService {
  bool get isSignedIn;
  String? get currentUserEmail;

  Future<bool> signUp(String email, String password);
  Future<void> signIn(String email, String password);
  Future<void> signOut();

  Future<String?> getApplicationId();
  Future<void> registerAppLink(String applicationId);
  Future<bool> hasCloudData(String applicationId);
  Future<void> pushPreferences(
    String applicationId,
    Map<String, dynamic> preferences,
  );
  Future<Map<String, dynamic>?> pullPreferences(String applicationId);
  Future<void> pushAppData(
    String applicationId,
    String dataType,
    Map<String, dynamic> data,
  );
  Future<Map<String, dynamic>?> pullAppData(
    String applicationId,
    String dataType,
  );
}
