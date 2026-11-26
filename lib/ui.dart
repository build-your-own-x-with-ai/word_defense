import 'package:flutter/material.dart';

const ink = Color(0xFF23314D);
const muted = Color(0xFF6B7A93);
const lawn = Color(0xFF43B047);
const lawnDark = Color(0xFF2E7D32);
const sun = Color(0xFFFF9800);
const sunDark = Color(0xFFE65100);

class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: primary ? lawnDark : const Color(0xFFCFD8E3),
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: primary ? lawn : const Color(0xFFEEF2F7),
          foregroundColor: primary ? Colors.white : ink,
          disabledBackgroundColor: const Color(0xFFEEF2F7),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        onPressed: onPressed,
        child: Text(label),
      ),
    );
  }
}

class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.value, this.size = 22});

  final int value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Opacity(
            opacity: i < value ? 1 : 0.25,
            child: Text('⭐', style: TextStyle(fontSize: size, height: 1)),
          ),
      ],
    );
  }
}

class ModalCard extends StatelessWidget {
  const ModalCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          elevation: 16,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            child: child,
          ),
        ),
      ),
    );
  }
}
