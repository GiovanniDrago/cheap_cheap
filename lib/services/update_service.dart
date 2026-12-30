import 'package:flutter/widgets.dart';

/// Distribution-specific update check contract.
abstract interface class UpdateService {
  Future<String> get currentVersion;

  Future<void> check(BuildContext context, {bool silent = true});
}

/// Fallback used by tests and non-production compositions.
class NoopUpdateService implements UpdateService {
  const NoopUpdateService();

  @override
  Future<String> get currentVersion async => '';

  @override
  Future<void> check(BuildContext context, {bool silent = true}) async {}
}
