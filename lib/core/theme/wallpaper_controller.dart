import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WallpaperTheme {
  final String name;
  final List<Color> gradientColors;
  final Color orbPrimary;
  final Color orbSecondary;
  final bool isDark;

  const WallpaperTheme({
    required this.name,
    required this.gradientColors,
    required this.orbPrimary,
    required this.orbSecondary,
    this.isDark = false,
  });
}

class WallpaperController {
  static const _storageKey = 'app_wallpaper_color';

  static final ValueNotifier<int> currentIndex = ValueNotifier<int>(0);

  static const List<WallpaperTheme> options = [
    WallpaperTheme(
      name: 'Mint Tropis',
      gradientColors: [Color(0xFFA7F3D0), Color(0xFFCCFBF1), Color(0xFFECFEFF)],
      orbPrimary: Color(0xFF14B8A6),
      orbSecondary: Color(0xFF0D9488),
    ),
    WallpaperTheme(
      name: 'Langit Biru',
      gradientColors: [Color(0xFFBAE6FD), Color(0xFFE0F2FE), Color(0xFFF0F9FF)],
      orbPrimary: Color(0xFF0284C7),
      orbSecondary: Color(0xFF38BDF8),
    ),
    WallpaperTheme(
      name: 'Senja Hangat',
      gradientColors: [Color(0xFFFDE68A), Color(0xFFFED7AA), Color(0xFFFFF7ED)],
      orbPrimary: Color(0xFFF59E0B),
      orbSecondary: Color(0xFFFB923C),
    ),
    WallpaperTheme(
      name: 'Lavender',
      gradientColors: [Color(0xFFDDD6FE), Color(0xFFEDE9FE), Color(0xFFFAF5FF)],
      orbPrimary: Color(0xFF8B5CF6),
      orbSecondary: Color(0xFFD946EF),
    ),
    WallpaperTheme(
      name: 'Samudra',
      gradientColors: [Color(0xFF99F6E4), Color(0xFFA5F3FC), Color(0xFFDBEAFE)],
      orbPrimary: Color(0xFF0D9488),
      orbSecondary: Color(0xFF2563EB),
    ),
    WallpaperTheme(
      name: 'Malam Elegan',
      gradientColors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF134E4A)],
      orbPrimary: Color(0xFF2DD4BF),
      orbSecondary: Color(0xFF38BDF8),
      isDark: true,
    ),
  ];

  static WallpaperTheme get currentTheme =>
      options[currentIndex.value.clamp(0, options.length - 1)];

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_storageKey) ?? 0;
    if (saved >= 0 && saved < options.length) {
      currentIndex.value = saved;
    }
  }

  static Future<void> setWallpaper(int index) async {
    if (index < 0 || index >= options.length) return;
    currentIndex.value = index;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_storageKey, index);
  }
}
