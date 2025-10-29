import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app/app.dart';
import 'config/env_config.dart';
import 'core/network/supabase_client.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  EnvConfig.current = EnvConfig.dev();

  await Hive.initFlutter();

  try {
    await initializeSupabase();
  } catch (e) {
    debugPrint('Failed to initialize Supabase: $e');
  }

  runApp(const ProviderScope(child: ShiftTrackerApp()));
}
