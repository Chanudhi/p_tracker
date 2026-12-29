import 'package:flutter/material.dart';

/// Emoji drawn with the phone's own emoji font, so each device shows its
/// native style (Samsung emoji on Samsung, Google's on Pixel, and so on).
class Emoji extends StatelessWidget {
  const Emoji(this.char, {super.key, this.size = 20});
  final String char;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      char,
      style: TextStyle(fontSize: size * 0.9, height: 1.1),
    );
  }
}

/// An emoji followed by text, for chips and rows.
class EmojiLabel extends StatelessWidget {
  const EmojiLabel(this.emoji, this.text,
      {super.key, this.style, this.size = 20, this.overflow});
  final String emoji;
  final String text;
  final TextStyle? style;
  final double size;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Emoji(emoji, size: size),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: style, overflow: overflow)),
      ],
    );
  }
}
