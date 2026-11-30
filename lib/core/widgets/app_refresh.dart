import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_notification.dart';

/// ScrollBehavior kustom untuk mendukung drag gesture di semua perangkat
/// (touch, mouse, stylus, trackpad) agar pull-to-refresh dapat ditarik dengan mouse di Chrome/Desktop.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}

/// Helper reusable untuk pull-to-refresh seragam di seluruh aplikasi SmartCook.
///
/// Fitur:
/// - Warna tema seragam sesuai [AppColors.primary].
/// - Proteksi refresh ganda (mengabaikan tarikan baru saat proses refresh masih aktif).
/// - Penanganan error ramah pengguna menggunakan [AppNotification.showError].
/// - [notificationPredicate] depth 0 untuk menghindari konflik dengan scrollable bersarang (nested).
class AppRefresh extends StatefulWidget {
  const AppRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.errorMessage = 'Gagal memuat ulang data. Periksa koneksi Anda.',
    this.edgeOffset = 0.0,
    this.displacement = 40.0,
  });

  /// Fungsi async yang dipanggil saat user menarik layar ke bawah.
  final Future<void> Function() onRefresh;

  /// Konten scrollable di dalamnya.
  final Widget child;

  /// Pesan yang ditampilkan jika refresh mengalami error/kegagalan jaringan.
  final String errorMessage;

  /// Offset posisi awal indikator dari batas atas layar.
  final double edgeOffset;

  /// Jarak perpindahan indikator saat ditarik.
  final double displacement;

  @override
  State<AppRefresh> createState() => AppRefreshState();
}

class AppRefreshState extends State<AppRefresh> {
  bool _isRefreshing = false;

  /// Memanggil refresh secara programatis (misalnya tombol refresh di web).
  Future<void> triggerRefresh() async {
    if (_isRefreshing) return;
    return _handleRefresh();
  }

  Future<void> _handleRefresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;

    try {
      await widget.onRefresh();
    } catch (e) {
      if (mounted) {
        AppNotification.showError(
          context,
          widget.errorMessage,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: Colors.white,
      edgeOffset: widget.edgeOffset,
      displacement: widget.displacement,
      notificationPredicate: (notification) => notification.depth == 0,
      onRefresh: _handleRefresh,
      child: widget.child,
    );
  }
}

/// Tombol refresh kecil untuk platform web / desktop (hanya aktif pada [kIsWeb])
/// agar mudah diuji tanpa harus menarik kursor mouse.
class AppWebRefreshButton extends StatelessWidget {
  const AppWebRefreshButton({
    super.key,
    required this.onRefresh,
    this.color,
    this.tooltip = 'Muat ulang data',
    this.size = 20.0,
  });

  final Future<void> Function() onRefresh;
  final Color? color;
  final String tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return const SizedBox.shrink();

    return IconButton(
      icon: Icon(Icons.refresh_rounded, size: size),
      color: color ?? AppColors.primary,
      tooltip: tooltip,
      onPressed: () async {
        try {
          await onRefresh();
        } catch (_) {
          if (context.mounted) {
            AppNotification.showError(
              context,
              'Gagal memuat ulang data.',
            );
          }
        }
      },
    );
  }
}
