package com.takasu.cheapcheap

import io.flutter.embedding.android.FlutterActivity

/** Hosts the budget widget configuration UI using the Dart configureMain entrypoint. */
class WidgetConfigurationActivity : FlutterActivity() {
    override fun getDartEntrypointFunctionName(): String = "configureMain"
}
