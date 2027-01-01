import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/wallpaper_controller.dart';
import 'features/splash/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await WallpaperController.load();
  runApp(const AplikasiRumahPintar());
}

class AplikasiRumahPintar extends StatelessWidget {
  const AplikasiRumahPintar({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: WallpaperController.currentIndex,
      builder: (context, idx, _) {
        final isDarkBg = WallpaperController.options[idx].isDark;
        final fgColor = isDarkBg ? Colors.white : const Color(0xFF0F172A);
        return MaterialApp(
          title: 'Aplikasi Rumah Pintar',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme.copyWith(
            scaffoldBackgroundColor: Colors.transparent,
            appBarTheme: AppTheme.lightTheme.appBarTheme.copyWith(
              foregroundColor: fgColor,
              iconTheme: IconThemeData(color: fgColor),
              titleTextStyle: TextStyle(
                color: fgColor,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}
