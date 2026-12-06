import 'package:flutter/material.dart';

class AppBackButton extends StatefulWidget {
  const AppBackButton({
    super.key,
    this.size = 40,
    this.iconSize = 24,
    this.onPressed,
  });

  final double size;
  final double iconSize;
  final VoidCallback? onPressed;

  @override
  State<AppBackButton> createState() => _AppBackButtonState();
}

class _AppBackButtonState extends State<AppBackButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: _pressed ? const Color(0xFF084E38) : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: _pressed ? const Color(0xFF084E38) : const Color(0xFFE2E8F0),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          splashColor: const Color(0x26FFFFFF),
          highlightColor: Colors.transparent,
          onHighlightChanged: (value) {
            if (_pressed != value) {
              setState(() => _pressed = value);
            }
          },
          onTap: widget.onPressed ?? () => Navigator.of(context).pop(),
          child: Center(
            child: Icon(
              Icons.chevron_left_rounded,
              size: widget.iconSize,
              color: _pressed ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ),
      ),
    );
  }
}
