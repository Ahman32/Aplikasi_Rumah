import 'package:flutter/material.dart';
import 'wallpaper_controller.dart';

class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: WallpaperController.currentIndex,
      builder: (context, index, _) {
        final theme = WallpaperController.options[index];
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: theme.gradientColors,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -60,
                right: -40,
                child: _AmbientOrb(
                  size: 240,
                  color: theme.orbPrimary.withValues(alpha: 0.35),
                ),
              ),
              Positioned(
                top: 220,
                left: -70,
                child: _AmbientOrb(
                  size: 210,
                  color: theme.orbSecondary.withValues(alpha: 0.30),
                ),
              ),
              Positioned(
                bottom: -50,
                right: -30,
                child: _AmbientOrb(
                  size: 250,
                  color: theme.orbPrimary.withValues(alpha: 0.28),
                ),
              ),
              child,
            ],
          ),
        );
      },
    );
  }
}

class _AmbientOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _AmbientOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
          ),
        ),
      ),
    );
  }
}

class WallpaperActionButton extends StatelessWidget {
  const WallpaperActionButton({super.key});

  void _showPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ValueListenableBuilder<int>(
        valueListenable: WallpaperController.currentIndex,
        builder: (context, selectedIdx, _) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih Latar Belakang',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Ubah nuansa tampilan aplikasi sesuai seleramu.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.25,
                ),
                itemCount: WallpaperController.options.length,
                itemBuilder: (context, idx) {
                  final item = WallpaperController.options[idx];
                  final isSelected = idx == selectedIdx;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      WallpaperController.setWallpaper(idx);
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: item.gradientColors,
                        ),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF0F766E)
                              : Colors.grey.shade300,
                          width: isSelected ? 2.5 : 1,
                        ),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              CircleAvatar(
                                radius: 10,
                                backgroundColor: item.orbPrimary,
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle,
                                  size: 18,
                                  color: Color(0xFF0F766E),
                                ),
                            ],
                          ),
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: item.isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Ubah Latar Belakang',
      icon: const Icon(Icons.palette_outlined),
      onPressed: () => _showPicker(context),
    );
  }
}
