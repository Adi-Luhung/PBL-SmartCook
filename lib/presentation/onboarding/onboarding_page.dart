import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_text_styles.dart';
import '../auth/auth_gate.dart';
import '../auth/auth_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  Timer? _autoScrollTimer;
  int _currentIndex = 0;
  bool _nextPressed = false;
  bool _skipPressed = false;

  static const String _onboardingKey = 'smartcook_onboarding_completed';

  static const List<String> _slideImages = [
    'assets/images/onboarding/onboarding_1.jpg',
    'assets/images/onboarding/onboarding_2.jpg',
    'assets/images/onboarding/onboarding_3.jpg',
  ];

  @override
  void initState() {
    super.initState();
    _startAutoScroll();
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 4200), (
      timer,
    ) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_currentIndex < 2) {
        _pageController.animateToPage(
          _currentIndex + 1,
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutQuart,
        );
      } else {
        timer.cancel();
      }
    });
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
  }

  @override
  void dispose() {
    _stopAutoScroll();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    _stopAutoScroll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, animation, secondaryAnimation) => const AuthGate(),
        transitionsBuilder: (_, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  void _goToPage(int index) {
    final target = index.clamp(0, 2);
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutQuart,
    );
  }

  void _goToNextPage() {
    if (_currentIndex < 2) {
      _goToPage(_currentIndex + 1);
    } else {
      _completeOnboarding();
    }
  }

  void _goToLogin() {
    _stopAutoScroll();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AuthPage(initialIsLogin: true)),
    );
  }

  Widget _buildIndicators() {
    return AnimatedBuilder(
      animation: _pageController,
      builder: (context, child) {
        double page = 0.0;
        if (_pageController.hasClients &&
            _pageController.position.hasContentDimensions) {
          page = _pageController.page ?? _currentIndex.toDouble();
        } else {
          page = _currentIndex.toDouble();
        }

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final double distance = (page - index).abs().clamp(0.0, 1.0);
            final double progress = 1.0 - distance;
            final double width = 6.0 + (20.0 * progress);
            final Color? color = Color.lerp(
              const Color(0xFFCBD5E1),
              const Color(0xFF084E38),
              progress,
            );

            return GestureDetector(
              onTap: () {
                _stopAutoScroll();
                _goToPage(index);
              },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: width,
                  height: 6,
                  decoration: BoxDecoration(
                    color: color ?? const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildSlideText(int index) {
    switch (index) {
      case 0:
        return Column(
          key: const ValueKey('slide_text_0'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'EKSPLORASI BAHAN',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFFA2572C),
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.2,
                ),
                children: [
                  TextSpan(
                    text: 'Masak Lezat dari\n',
                    style: TextStyle(color: Color(0xFF0F172A)),
                  ),
                  TextSpan(
                    text: 'Bahan Dapurmu',
                    style: TextStyle(color: Color(0xFF084E38)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Temukan resep praktis dari stok yang sudah tersedia di dapur tanpa harus repot belanja lagi.',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
                color: Color(0xFF64748B),
                height: 1.45,
              ),
            ),
          ],
        );
      case 1:
        return const Column(
          key: ValueKey('slide_text_1'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'OLAH STOK DAPUR',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFFA2572C),
                letterSpacing: 0.8,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Hemat Waktu & Bebas\nBahan Terbuang',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
                letterSpacing: -0.5,
                height: 1.2,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Kombinasikan bahan apa pun yang tersisa di kulkas menjadi hidangan lezat bernilai gizi tinggi secara otomatis.',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
                color: Color(0xFF64748B),
                height: 1.45,
              ),
            ),
          ],
        );
      default:
        return const Column(
          key: ValueKey('slide_text_2'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'NUTRISI SEIMBANG',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFFA2572C),
                letterSpacing: 0.8,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Pantau Nutrisi &\nCari Resep',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
                letterSpacing: -0.5,
                height: 1.2,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Ribuan resep lezat yang disesuaikan dengan kebutuhan nutrisi dan target sehatmu setiap hari.',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
                color: Color(0xFF64748B),
                height: 1.45,
              ),
            ),
          ],
        );
    }
  }

  Widget _buildBottomControls() {
    if (_currentIndex < 2) {
      return Padding(
        key: const ValueKey('controls_next'),
        padding: const EdgeInsets.only(top: 28),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            GestureDetector(
              onTapDown: (_) => setState(() => _skipPressed = true),
              onTapUp: (_) {
                setState(() => _skipPressed = false);
                _completeOnboarding();
              },
              onTapCancel: () => setState(() => _skipPressed = false),
              child: AnimatedScale(
                scale: _skipPressed ? 0.95 : 1.0,
                duration: const Duration(milliseconds: 100),
                curve: Curves.easeOut,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  curve: Curves.easeOut,
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  decoration: BoxDecoration(
                    color: _skipPressed
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFFF1F4F9),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'LEWATI',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ),
            _buildIndicators(),
            GestureDetector(
              onTapDown: (_) => setState(() => _nextPressed = true),
              onTapUp: (_) {
                setState(() => _nextPressed = false);
                _goToNextPage();
              },
              onTapCancel: () => setState(() => _nextPressed = false),
              child: AnimatedScale(
                scale: _nextPressed ? 0.92 : 1.0,
                duration: const Duration(milliseconds: 100),
                curve: Curves.easeOut,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  curve: Curves.easeOut,
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: _nextPressed
                        ? const Color(0xFF042F21)
                        : const Color(0xFF0E6E4E),
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x38084E38),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 26,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      key: const ValueKey('controls_final'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerLeft,
          child: _buildIndicators(),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: const [
              BoxShadow(
                color: Color(0x38084E38),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: _completeOnboarding,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF084E38),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Mulai Sekarang',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _goToLogin,
            child: RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13.5,
                  color: Color(0xFF64748B),
                ),
                children: [
                  TextSpan(text: 'Sudah punya akun? '),
                  TextSpan(
                    text: 'Masuk',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF084E38),
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollStartNotification) {
                if (notification.dragDetails != null) {
                  _stopAutoScroll();
                }
              } else if (notification is ScrollEndNotification) {
                if (_currentIndex < 2) {
                  _startAutoScroll();
                }
              }
              return false;
            },
            child: PageView.builder(
              controller: _pageController,
              physics: const ClampingScrollPhysics(),
              itemCount: _slideImages.length,
              onPageChanged: (index) {
                setState(() => _currentIndex = index);
                if (index < 2) {
                  _startAutoScroll();
                } else {
                  _stopAutoScroll();
                }
              },
              itemBuilder: (context, index) {
                return AnimatedBuilder(
                  animation: _pageController,
                  builder: (context, child) {
                    double page = _currentIndex.toDouble();
                    if (_pageController.hasClients &&
                        _pageController.position.hasContentDimensions) {
                      page = _pageController.page ?? _currentIndex.toDouble();
                    }
                    final delta = (page - index).clamp(-1.0, 1.0);
                    final scale = 1.0 + (delta.abs() * 0.05);
                    final parallaxX = delta * 36.0;

                    return ClipRect(
                      child: Transform.translate(
                        offset: Offset(parallaxX, 0),
                        child: Transform.scale(
                          scale: scale,
                          child: Image.asset(
                            _slideImages[index],
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.40, 0.62, 0.78, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: 0.05),
                    Colors.transparent,
                    Colors.white.withValues(alpha: 0.85),
                    Colors.white,
                    Colors.white,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: (details) {
                final v = details.primaryVelocity ?? 0;
                if (v < -250 && _currentIndex < 2) {
                  _stopAutoScroll();
                  _goToPage(_currentIndex + 1);
                } else if (v > 250 && _currentIndex > 0) {
                  _stopAutoScroll();
                  _goToPage(_currentIndex - 1);
                }
              },
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 360),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        layoutBuilder: (currentChild, previousChildren) {
                          return Stack(
                            alignment: Alignment.bottomLeft,
                            children: [
                              ...previousChildren,
                              if (currentChild != null) currentChild,
                            ],
                          );
                        },
                        transitionBuilder: (child, animation) {
                          final slideAnim = Tween<Offset>(
                            begin: const Offset(0, 0.08),
                            end: Offset.zero,
                          ).animate(animation);
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: slideAnim,
                              child: child,
                            ),
                          );
                        },
                        child: _buildSlideText(_currentIndex),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: _buildBottomControls(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
