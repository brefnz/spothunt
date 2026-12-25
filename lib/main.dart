import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'theme/app_theme.dart';

import 'providers/auth_provider.dart';
import 'providers/spot_provider.dart';
import 'providers/wishlist_provider.dart';
import 'providers/gear_provider.dart';

import 'screens/login_page.dart';
import 'screens/map_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Inisialisasi Supabase
  await Supabase.initialize(
    url: 'https://qlrprglzmvoendklytth.supabase.co',
    publishableKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFscnByZ2x6bXZvZW5ka2x5dHRoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTc0MTQ5NzMsImV4cCI6MjExMjk5MDk3M30.JYbwyY9LLGj1SXCWEbWSRMGZvHuUG7zkmMAuV_-Uh8k',
  );

  runApp(const SpotHuntApp());
}

class SpotHuntApp extends StatelessWidget {
  const SpotHuntApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => SpotProvider()),
        ChangeNotifierProvider(create: (_) => WishlistProvider()),
        ChangeNotifierProvider(create: (_) => GearProvider()),
      ],
      child: MaterialApp(
        title: 'SpotHunt Camera',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const InitialPage(),
      ),
    );
  }
}

class InitialPage extends StatelessWidget {
  const InitialPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        if (authProvider.isLoggedIn) {
          return const MapPage();
        }

        return const LoginPage();
      },
    );
  }
}
