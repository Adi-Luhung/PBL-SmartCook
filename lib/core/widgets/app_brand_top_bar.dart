import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';
import 'app_refresh.dart';
import 'profile_avatar.dart';

class AppBrandTopBar extends StatelessWidget {
  const AppBrandTopBar({
    super.key,
    required this.onRefresh,
    required this.onProfileTap,
    this.onLogoTap,
  });

  final Future<void> Function() onRefresh;
  final VoidCallback onProfileTap;
  final VoidCallback? onLogoTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: onLogoTap,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                      children: [
                        TextSpan(
                          text: 'Smart',
                          style: TextStyle(color: Color(0xFF0F172A)),
                        ),
                        TextSpan(
                          text: 'Cook',
                          style: TextStyle(color: Color(0xFF084E38)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppWebRefreshButton(onRefresh: onRefresh),
                  InkWell(
                    onTap: onProfileTap,
                    customBorder: const CircleBorder(),
                    child: Tooltip(
                      message: 'Profil',
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFFE2E8F0),
                              Color(0xFF94A3B8),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x140F172A),
                              blurRadius: 10,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(1.5),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                          child: const ProfileAvatar(
                            radius: 17,
                            iconSize: 19,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
