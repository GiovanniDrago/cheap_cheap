import 'package:cheapcheap/bootstrap.dart';
import 'package:cheapcheap/cloud/cloud_config.dart';
import 'package:cheapcheap/services/github_update_service.dart';
import 'package:cheapcheap/services/supabase_service.dart';
import 'package:cheapcheap/widget/widget_configure_main.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@pragma('vm:entry-point')
Future<void> configureMain() async {
  await runWidgetConfigurationApp();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: CloudConfig.supabaseUrl,
    publishableKey: CloudConfig.supabaseAnonKey,
  );
  await runCheapCheapApp(
    cloudService: SupabaseService(),
    updateService: GithubUpdateService(),
  );
}
