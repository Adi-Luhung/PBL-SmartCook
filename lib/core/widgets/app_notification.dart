import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';

enum AppNotificationType { success, error, info }

class AppNotification {
  AppNotification._();

  static OverlayEntry? _activeEntry;

  static void show(
    BuildContext context, {
    required String message,
    String? title,
    AppNotificationType type = AppNotificationType.info,
    Duration duration = const Duration(milliseconds: 1900),
  }) {
    if (_activeEntry != null && _activeEntry!.mounted) {
      _activeEntry!.remove();
      _activeEntry = null;
    }

    final overlay =
        Overlay.maybeOf(context, rootOverlay: true) ?? Overlay.maybeOf(context);
    if (overlay == null) return;

    final cleanMessage = message.trim().replaceFirst(RegExp(r'\.+$'), '');

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _TopToastNotificationWidget(
        message: cleanMessage,
        type: type,
        duration: duration,
        onDismissed: () {
          if (entry.mounted) {
            entry.remove();
          }
          if (_activeEntry == entry) {
            _activeEntry = null;
          }
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }

  static void showSuccess(
    BuildContext context,
    String message, {
    String? title,
    Duration duration = const Duration(milliseconds: 1900),
  }) {
    show(
      context,
      message: message,
      type: AppNotificationType.success,
      duration: duration,
    );
  }

  static void showError(
    BuildContext context,
    String message, {
    String? title,
    Duration duration = const Duration(milliseconds: 2600),
  }) {
    show(
      context,
      message: message,
      type: AppNotificationType.error,
      duration: duration,
    );
  }

  static void showInfo(
    BuildContext context,
    String message, {
    String? title,
    Duration duration = const Duration(milliseconds: 2000),
  }) {
    show(
      context,
      message: message,
      type: AppNotificationType.info,
      duration: duration,
    );
  }
}

class _TopToastNotificationWidget extends StatefulWidget {
  const _TopToastNotificationWidget({
    required this.message,
    required this.type,
    required this.onDismissed,
    this.duration = const Duration(milliseconds: 1900),
  });

  final String message;
  final AppNotificationType type;
  final VoidCallback onDismissed;
  final Duration duration;

  @override
  State<_TopToastNotificationWidget> createState() =>
      _TopToastNotificationWidgetState();
}

class _TopToastNotificationWidgetState
    extends State<_TopToastNotificationWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<Offset> _slideAnimation;
  Timer? _timer;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 150),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    _animController.forward();
    _timer = Timer(widget.duration, _dismiss);
  }

  void _dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    _timer?.cancel();
    if (mounted) {
      _animController.reverse().then((_) {
        widget.onDismissed();
      });
    } else {
      widget.onDismissed();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  Color get _accentColor {
    switch (widget.type) {
      case AppNotificationType.success:
        return const Color(0xFF084E38);
      case AppNotificationType.error:
        return const Color(0xFFDC2626);
      case AppNotificationType.info:
        return const Color(0xFF0284C7);
    }
  }

  Color get _cardBgColor {
    switch (widget.type) {
      case AppNotificationType.success:
        return const Color(0xFFF0FDF4);
      case AppNotificationType.error:
        return const Color(0xFFFEF2F2);
      case AppNotificationType.info:
        return const Color(0xFFF0F9FF);
    }
  }

  Color get _borderColor {
    switch (widget.type) {
      case AppNotificationType.success:
        return const Color(0xFF86EFAC);
      case AppNotificationType.error:
        return const Color(0xFFFECACA);
      case AppNotificationType.info:
        return const Color(0xFFBAE6FD);
    }
  }

  Color get _textColor {
    switch (widget.type) {
      case AppNotificationType.success:
        return const Color(0xFF064E3B);
      case AppNotificationType.error:
        return const Color(0xFF7F1D1D);
      case AppNotificationType.info:
        return const Color(0xFF0C4A6E);
    }
  }

  IconData get _iconData {
    switch (widget.type) {
      case AppNotificationType.success:
        return Icons.check_rounded;
      case AppNotificationType.error:
        return Icons.priority_high_rounded;
      case AppNotificationType.info:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).viewPadding.top;

    return Positioned(
      top: topInset + 10,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: GestureDetector(
              onTap: _dismiss,
              onVerticalDragEnd: (details) {
                if ((details.primaryVelocity ?? 0) < -150) {
                  _dismiss();
                }
              },
              child: Material(
                color: Colors.transparent,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: _cardBgColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _borderColor, width: 1.2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1C0F172A),
                            blurRadius: 18,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: _accentColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _iconData,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              widget.message,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.1,
                                color: _textColor,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
