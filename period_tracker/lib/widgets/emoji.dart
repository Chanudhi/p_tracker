import 'package:flutter/material.dart';

/// Emoji drawn from bundled 3D artwork (Microsoft Fluent Emoji, MIT licence,
/// see assets/emoji/LICENSE.txt) so they look the same on every phone.
/// Unknown emoji fall back to the system font.
const _files = <String, String>{
  '😊': 'smiling_face_with_smiling_eyes',
  '😌': 'relieved_face',
  '🤩': 'starstruck',
  '😴': 'sleeping_face',
  '🥺': 'pleading_face',
  '😟': 'worried_face',
  '😠': 'angry_face',
  '😢': 'crying_face',
  '🌀': 'cyclone',
  '🤕': 'face_with_head_bandage',
  '🎈': 'balloon',
  '🦴': 'bone',
  '💗': 'growing_heart',
  '🤢': 'nauseated_face',
  '🔴': 'red_circle',
  '🍫': 'chocolate_bar',
  '🥱': 'yawning_face',
  '🌙': 'crescent_moon',
  '🙂': 'slightly_smiling_face',
};

class Emoji extends StatelessWidget {
  const Emoji(this.char, {super.key, this.size = 20});
  final String char;
  final double size;

  @override
  Widget build(BuildContext context) {
    final f = _files[char];
    if (f == null) {
      return Text(char, style: TextStyle(fontSize: size * 0.9));
    }
    return Image.asset(
      'assets/emoji/$f.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      semanticLabel: char,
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
