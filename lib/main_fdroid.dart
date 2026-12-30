import 'package:cheapcheap/bootstrap.dart';
import 'package:cheapcheap/services/fdroid_update_service.dart';
import 'package:cheapcheap/widget/widget_configure_main.dart';

@pragma('vm:entry-point')
Future<void> configureMain() async {
  await runWidgetConfigurationApp();
}

Future<void> main() async {
  await runCheapCheapApp(updateService: FdroidUpdateService());
}
