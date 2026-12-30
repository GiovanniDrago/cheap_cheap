import 'package:cheapcheap/config.dart';
import 'package:cheapcheap/l10n/generated/app_localizations.dart';
import 'package:cheapcheap/services/update_service.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Update strategy for the offline F-Droid distribution.
///
/// The app only opens the public F-Droid listing in the browser and never
/// performs an in-app network request.
class FdroidUpdateService implements UpdateService {
  static const String listingUrl =
      'https://f-droid.org/packages/${AppConfig.packageName}/';

  static String? _cachedVersion;

  @override
  Future<String> get currentVersion async {
    if (_cachedVersion != null) return _cachedVersion!;
    final packageInfo = await PackageInfo.fromPlatform();
    _cachedVersion = packageInfo.version;
    return _cachedVersion!;
  }

  @override
  Future<void> check(BuildContext context, {bool silent = true}) async {
    if (silent) return;
    final uri = Uri.parse(listingUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.updateError)),
      );
    }
  }
}
