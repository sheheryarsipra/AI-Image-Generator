import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/splash_screen.dart';

import 'package:image_generator/screens/image_generator_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // UI style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0A0A0A),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  try {
    await dotenv.load(fileName: ".env");

    final stabilityToken = dotenv.env['STABILITY_API_KEY'];

    print('=== API Token Status ===');
    if (stabilityToken != null && stabilityToken.isNotEmpty) {
      print('✅ Stability AI API token loaded successfully');
    } else {
      print('⚠️ Stability AI API token not found!');
      print('   Get a free token at: https://platform.stability.ai/');
    }
    print('========================');

  } catch (e) {
    print('❌ Error loading environment variables: $e');
    print('Make sure your .env file has:');
    print('STABILITY_API_KEY=your_stability_token_here');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stability AI Image Generator',
      themeMode: ThemeMode.dark,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          brightness: Brightness.dark,
          background: const Color(0xFF0A0A0A),
          surface: const Color(0xFF1A1A1A),
          primary: const Color(0xFF6C63FF),
          secondary: const Color(0xFF03DAC6),
          tertiary: const Color(0xFFFF6B6B),
        ),
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const SplashScreen(),
      routes: {
        '/home': (context) => const StabilityImageGenerator(), // ✅ Now points to Stability AI
      },
      debugShowCheckedModeBanner: false,
    );
  }
}
