import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart';
import 'models/love_profile.dart';
import 'services/storage_service.dart';
import 'services/chat_preferences_service.dart';
import 'services/chat_reaction_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await Supabase.initialize(
  url: 'https://yzxetspeymjxdgflsdgl.supabase.co',
   publishableKey: 'sb_publishable_SFb3pSVa9eSpClkICu1mHA_fzqNCfQr',
);
  // Initialize Hive
  await Hive.initFlutter();

  Hive.registerAdapter(LoveProfileAdapter());

  await StorageService.init();
  await ChatPreferencesService.init();
  await ChatReactionService.init();

  runApp(const SoulSyncApp());
}

class SoulSyncApp extends StatelessWidget {
  const SoulSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SoulSync',
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
