import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app/rafca_app.dart';
import 'core/preferences/app_preferences.dart';
import 'core/sync/cloud_sync_service.dart';
import 'core/telemetry/telemetry_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const dsn = String.fromEnvironment('SENTRY_DSN', defaultValue: '');
  final prefs = await SharedPreferences.getInstance();

  var supabaseInitialized = false;
  if (SupabaseConfig.fromEnvironment.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.fromEnvironment.url,
        publishableKey: SupabaseConfig.fromEnvironment.anonKey,
      );
      supabaseInitialized = true;
    } catch (_) {
      // Local-first invariant: cloud init failures never block app startup.
      supabaseInitialized = false;
    }
  }

  void runAppScope() {
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        supabaseInitializedProvider.overrideWithValue(supabaseInitialized),
      ],
    );
    // Warm up and install telemetry hooks
    container.read(telemetryServiceProvider);

    if (supabaseInitialized && container.read(cloudSyncEnabledProvider)) {
      unawaited(container.read(cloudSyncServiceProvider).syncPending());
    }

    runApp(
      UncontrolledProviderScope(
        container: container,
        child: const RafcaApp(),
      ),
    );
  }

  if (dsn.isNotEmpty) {
    await SentryFlutter.init(
      (options) {
        options.dsn = dsn;
        options.tracesSampleRate = 1.0;
        options.attachScreenshot = false;
        options.sendDefaultPii = false;
      },
      appRunner: runAppScope,
    );
  } else {
    runAppScope();
  }
}
