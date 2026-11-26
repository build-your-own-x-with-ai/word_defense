import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'catalog.dart';
import 'models.dart';

class WordArt extends StatelessWidget {
  const WordArt({super.key, required this.word, required this.size});

  final Word word;
  final double size;

  @override
  Widget build(BuildContext context) {
    final icon = Catalog.icons[word.id];
    if (icon != null && icon.startsWith('<svg')) {
      return SvgPicture.string(
        icon,
        width: size,
        height: size,
        fit: BoxFit.contain,
      );
    }
    final pic = (icon != null && icon.isNotEmpty) ? icon : word.pic;
    if (pic.startsWith('color:')) {
      return PaintBlob(color: pic.substring(6), size: size);
    }
    if (pic.startsWith('num:')) {
      return NumDots(n: int.tryParse(pic.substring(4)) ?? 0, size: size);
    }
    return Text(
      pic,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: size * 0.72, height: 1),
    );
  }
}

class PaintBlob extends StatelessWidget {
  const PaintBlob({super.key, required this.color, required this.size});

  final String color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size * 1.05,
      height: size * 0.86,
      decoration: BoxDecoration(
        color: _parseColor(color),
        borderRadius: BorderRadius.circular(size),
        border: Border.all(color: const Color(0x66000000), width: 1.2),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), offset: Offset(-1, 1)),
        ],
      ),
    );
  }
}

class NumDots extends StatelessWidget {
  const NumDots({super.key, required this.n, required this.size});

  final int n;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dots = n.clamp(0, 16);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$n',
          style: TextStyle(
            fontSize: size * 0.42,
            fontWeight: FontWeight.w900,
            height: 1,
            color: const Color(0xFF23314D),
          ),
        ),
        SizedBox(height: size * 0.04),
        SizedBox(
          width: size,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 1.5,
            runSpacing: 1.5,
            children: [
              for (var i = 0; i < dots; i++)
                Container(
                  width: size * 0.12,
                  height: size * 0.12,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFF9800),
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

Color _parseColor(String raw) {
  var hex = raw.trim().replaceFirst('#', '');
  if (hex.length == 6) hex = 'FF$hex';
  final value = int.tryParse(hex, radix: 16);
  if (value == null) return const Color(0xFF90A4AE);
  return Color(value);
}
