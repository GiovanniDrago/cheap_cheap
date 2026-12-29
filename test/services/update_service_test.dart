import 'package:cheapcheap/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('detects F-Droid installer stores', () {
    expect(UpdateService.isFdroidInstaller('org.fdroid.fdroid'), isTrue);
    expect(UpdateService.isFdroidInstaller('org.fdroid.basic'), isTrue);
    expect(UpdateService.isFdroidInstaller('ORG.FDROID.FDROID'), isTrue);
    expect(
      UpdateService.isFdroidInstaller('com.google.android.packageinstaller'),
      isFalse,
    );
    expect(UpdateService.isFdroidInstaller(null), isFalse);
    expect(UpdateService.isFdroidInstaller(''), isFalse);
  });

  test('F-Droid listing URL points to the app package', () {
    expect(
      UpdateService.fdroidListingUrl,
      'https://f-droid.org/packages/com.takasu.cheapcheap/',
    );
  });
}
