import 'package:cheapcheap/services/fdroid_update_service.dart';
import 'package:cheapcheap/services/github_update_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('GitHub update selects the cloud APK and ignores offline assets', () {
    final assets = [
      {
        'name': 'cheapcheap-offline-arm64-v8a-release.apk',
        'browser_download_url': 'https://example.test/offline.apk',
      },
      {
        'name': 'app-arm64-v8a-release.apk',
        'browser_download_url': 'https://example.test/cloud.apk',
      },
    ];

    expect(
      GithubUpdateService.selectCloudDownloadUrl(assets),
      'https://example.test/cloud.apk',
    );
  });

  test('GitHub update has no download URL when only offline assets exist', () {
    final assets = [
      {
        'name': 'cheapcheap-offline-arm64-v8a-release.apk',
        'browser_download_url': 'https://example.test/offline.apk',
      },
    ];

    expect(GithubUpdateService.selectCloudDownloadUrl(assets), isNull);
  });

  test('F-Droid listing URL points to the app package', () {
    expect(
      FdroidUpdateService.listingUrl,
      'https://f-droid.org/packages/com.takasu.cheapcheap/',
    );
  });
}
