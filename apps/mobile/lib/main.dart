import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/supabase_config.dart';
import 'core/services/app_logger.dart';
import 'core/services/app_state.dart';
import 'core/services/biometric_auth_service.dart';
import 'core/services/dose_reminder_service.dart';
import 'core/services/local_cache_service.dart';
import 'core/services/push_messaging_service.dart';
import 'core/services/supabase_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SupabaseRepository? repository;
  if (SupabaseConfig.isValid) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
      );
      repository = SupabaseRepository(Supabase.instance.client);
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'main.SupabaseInitialize');
      repository = null;
    }
  }

  final cache = await LocalCacheService.createSafe();
  final state = VabcAppState(
    repository: repository,
    cache: cache,
    reminderScheduler: LocalDoseReminderService(),
    pushClient: FirebasePushMessagingService(),
    biometricAuth: LocalBiometricAuthService(),
  );
  unawaited(state.bootstrap());

  runApp(VictorioAbcApp(state: state));
}
