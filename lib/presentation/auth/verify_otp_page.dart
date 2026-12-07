import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/env.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/app_notification.dart';
import 'auth_page.dart';
import 'reset_password_page.dart';

class VerifyOtpPage extends StatefulWidget {
  const VerifyOtpPage({super.key, required this.email});

  final String email;

  @override
  State<VerifyOtpPage> createState() => _VerifyOtpPageState();
}

class _VerifyOtpPageState extends State<VerifyOtpPage> {
  static const int _otpLength = 4;
  static const int _initialSeconds = 180;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  Timer? _timer;
  int _remainingSeconds = _initialSeconds;
  bool _verifying = false;
  bool _resending = false;
  int _focusedIndex = -1;
  late final List<String> _lastOtpValues;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_otpLength, (_) => TextEditingController());
    _lastOtpValues = List.generate(_otpLength, (_) => '');
    _focusNodes = List.generate(_otpLength, (i) {
      final node = FocusNode(
        onKeyEvent: (node, event) => _handleOtpKeyEvent(i, event),
      );
      node.addListener(() {
        if (!mounted) return;
        if (node.hasFocus) {
          setState(() => _focusedIndex = i);
        } else if (_focusedIndex == i) {
          setState(() => _focusedIndex = -1);
        }
      });
      return node;
    });
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _focusNodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _remainingSeconds = _initialSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() => _remainingSeconds = 0);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  String get _formattedTimer {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '($minutes:$seconds)';
  }

  String get _otpCode => _controllers.map((c) => c.text.trim()).join();

  KeyEventResult _handleOtpKeyEvent(int index, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey != LogicalKeyboardKey.backspace &&
        event.logicalKey != LogicalKeyboardKey.delete) {
      return KeyEventResult.ignored;
    }

    if (_controllers[index].text.isNotEmpty) {
      _controllers[index].clear();
      _lastOtpValues[index] = '';
    } else if (index > 0) {
      final previousIndex = index - 1;
      _controllers[previousIndex].clear();
      _lastOtpValues[previousIndex] = '';
      _focusNodes[previousIndex].requestFocus();
    }
    setState(() {});
    return KeyEventResult.handled;
  }

  void _onDigitChanged(int index, String value) {
    final digitsOnly = value.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length >= _otpLength) {
      for (var i = 0; i < _otpLength; i++) {
        _controllers[i].text = digitsOnly[i];
        _lastOtpValues[i] = digitsOnly[i];
      }
      _focusNodes[_otpLength - 1].requestFocus();
      setState(() {});
      return;
    }

    final singleDigit = digitsOnly.isEmpty ? '' : digitsOnly[0];
    final previousValue = _lastOtpValues[index];
    _controllers[index].text = singleDigit;
    _lastOtpValues[index] = singleDigit;
    _controllers[index].selection = TextSelection.fromPosition(
      TextPosition(offset: _controllers[index].text.length),
    );

    if (singleDigit.isNotEmpty && index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    } else if (singleDigit.isEmpty && previousValue.isEmpty && index > 0) {
      final previousIndex = index - 1;
      _controllers[previousIndex].clear();
      _lastOtpValues[previousIndex] = '';
      _focusNodes[previousIndex].requestFocus();
    }
    setState(() {});
  }

  Future<void> _verifyOtp() async {
    FocusScope.of(context).unfocus();
    final code = _otpCode;
    if (code.length < _otpLength) {
      AppNotification.showError(context, 'Masukkan $_otpLength digit kode OTP');
      return;
    }

    setState(() => _verifying = true);
    try {
      await Supabase.instance.client.auth.verifyOTP(
        email: widget.email,
        token: code,
        type: OtpType.recovery,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ResetPasswordPage()),
      );
    } on AuthException catch (e) {
      if (mounted) {
        final msg =
            e.message.toLowerCase().contains('expired') ||
                e.message.toLowerCase().contains('invalid')
            ? 'Kode OTP tidak valid atau sudah kedaluwarsa'
            : e.message;
        AppNotification.showError(context, msg);
      }
    } catch (_) {
      if (mounted) {
        AppNotification.showError(context, 'Gagal memverifikasi kode OTP');
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resendCode() async {
    if (_resending) return;
    if (_remainingSeconds > 0) {
      AppNotification.showInfo(
        context,
        'Tunggu $_remainingSeconds detik sebelum kirim ulang',
      );
      return;
    }

    setState(() => _resending = true);
    try {
      final redirectTo = kIsWeb ? null : Env.authCallbackUrl;
      await Supabase.instance.client.auth.resetPasswordForEmail(
        widget.email,
        redirectTo: redirectTo,
      );
      if (mounted) {
        _startTimer();
        AppNotification.showSuccess(context, 'Kode OTP dikirim ulang ke email');
      }
    } on AuthException catch (e) {
      if (mounted) {
        AppNotification.showError(context, e.message);
      }
    } catch (_) {
      if (mounted) {
        AppNotification.showError(context, 'Gagal mengirim ulang kode OTP');
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: const Color(0xFFFAFCFA),
        body: Stack(
          fit: StackFit.expand,
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: SmoothAuthBackgroundPainter()),
            ),
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: AppBackButton(size: 42, iconSize: 26),
                    ),
                    const SizedBox(height: 32),
                    const Text(
                      'Verifikasi',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                        height: 1.15,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const Text(
                      'Kode OTP',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF084E38),
                        height: 1.15,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Masukkan kode OTP yang telah dikirim ke email Anda untuk memverifikasi akun.',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        color: Color(0xFF475569),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 32),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_otpLength, (index) {
                          final isFocused = _focusedIndex == index;
                          return Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: index == 0 || index == _otpLength - 1
                                  ? 6
                                  : 7,
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: isFocused
                                    ? Border.all(
                                        color: const Color(0xFF084E38),
                                        width: 2,
                                      )
                                    : null,
                                boxShadow: [
                                  BoxShadow(
                                    color: isFocused
                                        ? const Color(0x1F084E38)
                                        : const Color(0x120F172A),
                                    blurRadius: isFocused ? 14 : 12,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: TextField(
                                controller: _controllers[index],
                                focusNode: _focusNodes[index],
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                textAlignVertical: TextAlignVertical.center,
                                textInputAction: index == _otpLength - 1
                                    ? TextInputAction.done
                                    : TextInputAction.next,
                                showCursor: false,
                                maxLength: _otpLength,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                style: TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: isFocused
                                      ? const Color(0xFF084E38)
                                      : const Color(0xFF0F172A),
                                ),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  counterText: '',
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                ),
                                onSubmitted: (_) =>
                                    FocusScope.of(context).unfocus(),
                                onChanged: (v) => _onDigitChanged(index, v),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _formattedTimer,
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _verifying ? null : _verifyOtp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF084E38),
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shadowColor: const Color(0x33084E38),
                          shape: const StadiumBorder(),
                        ),
                        child: _verifying
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Lanjutkan',
                                style: TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: _remainingSeconds > 0
                            ? const Color(0xFFF1F5F9)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: _remainingSeconds > 0
                            ? null
                            : const [
                                BoxShadow(
                                  color: Color(0x0D0F172A),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                      ),
                      child: OutlinedButton(
                        onPressed: _resending ? null : _resendCode,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: _remainingSeconds > 0
                              ? const Color(0xFFF1F5F9)
                              : Colors.white,
                          foregroundColor: const Color(0xFF084E38),
                          disabledForegroundColor: const Color(0xFF94A3B8),
                          side: BorderSide(
                            color: _remainingSeconds > 0
                                ? const Color(0xFFE2E8F0)
                                : const Color(0xFFE2E8F0),
                          ),
                          shape: const StadiumBorder(),
                        ),
                        child: _resending
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF084E38),
                                ),
                              )
                            : Text(
                                'Kirim Ulang Kode',
                                style: TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: _remainingSeconds > 0
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF084E38),
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
