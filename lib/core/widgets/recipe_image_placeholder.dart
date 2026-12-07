import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';

class RecipeImagePlaceholder extends StatelessWidget {
  const RecipeImagePlaceholder({
    super.key,
    this.compact = false,
    this.showLabel = false,
    this.label = 'Foto belum tersedia',
    this.dark = false,
  });

  final bool compact;
  final bool showLabel;
  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final gradientColors = dark
        ? const [Color(0xFF0F3D2E), Color(0xFF08271E)]
        : const [Color(0xFFECFDF5), Color(0xFFD1FAE5)];
    final circleBg = dark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.white.withValues(alpha: 0.92);
    final iconColor = dark ? Colors.white : const Color(0xFF084E38);
    final decoColor = dark
        ? Colors.white.withValues(alpha: 0.05)
        : Colors.white.withValues(alpha: 0.45);
    final badgeSize = compact ? 34.0 : 52.0;
    final iconSize = compact ? 18.0 : 26.0;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: compact ? -14 : -24,
            right: compact ? -10 : -20,
            child: Container(
              width: compact ? 42 : 84,
              height: compact ? 42 : 84,
              decoration: BoxDecoration(
                color: decoColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: compact ? -16 : -28,
            left: compact ? -12 : -22,
            child: Container(
              width: compact ? 46 : 96,
              height: compact ? 46 : 96,
              decoration: BoxDecoration(
                color: decoColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: badgeSize,
                height: badgeSize,
                decoration: BoxDecoration(
                  color: circleBg,
                  shape: BoxShape.circle,
                  boxShadow: dark
                      ? null
                      : const [
                          BoxShadow(
                            color: Color(0x12084E38),
                            blurRadius: 10,
                            offset: Offset(0, 3),
                          ),
                        ],
                ),
                child: Icon(
                  Icons.restaurant_menu_rounded,
                  size: iconSize,
                  color: iconColor,
                ),
              ),
              if (showLabel && !compact) ...[
                const SizedBox(height: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: dark
                        ? Colors.white.withValues(alpha: 0.78)
                        : const Color(0xFF065F46),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
