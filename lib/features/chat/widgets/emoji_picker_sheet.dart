import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/chat_reaction_service.dart';

class EmojiPickerSheet extends StatefulWidget {
  const EmojiPickerSheet({super.key, required this.onSelected});
  final ValueChanged<String> onSelected;
  @override
  State<EmojiPickerSheet> createState() => _EmojiPickerSheetState();
}

class _EmojiPickerSheetState extends State<EmojiPickerSheet> {
  int _category = 0;
  final _recent = ChatReactionService();
  static const _categories = ['Recent', 'Smileys', 'Love', 'Gestures'];
  static const _emoji = [
    ['😀', '😂', '🥰', '😍', '😎', '🤔', '😢', '😮', '😴', '🥳', '😅', '🤍'],
    ['😀', '😁', '😂', '🤣', '😊', '😍', '😘', '😎', '🤗', '🤔', '😮', '😭', '😡', '🥳', '🤩', '😴'],
    ['❤️', '💕', '💖', '💜', '💙', '💚', '🧡', '💛', '🤍', '💔', '🌹', '✨', '🫶', '💋', '🥰', '😍'],
    ['👍', '👎', '👏', '🙏', '🔥', '💯', '🙌', '🤝', '👋', '🤞', '✌️', '💪', '👌', '🫶', '🎉', '✅'],
  ];
  @override
  Widget build(BuildContext context) {
    final items = _category == 0 && _recent.recentEmojis.isNotEmpty ? _recent.recentEmojis : _emoji[_category];
    return SafeArea(top: false, child: SizedBox(height: 350, child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
      child: Column(children: [
        Container(width: 38, height: 4, decoration: BoxDecoration(color: AppColors.textSecondary.withValues(alpha: .45), borderRadius: BorderRadius.circular(9))),
        const SizedBox(height: 16),
        Row(children: List.generate(_categories.length, (index) => Expanded(child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: ChoiceChip(label: Text(_categories[index]), selected: _category == index, onSelected: (_) => setState(() => _category = index)),
        )))),
        const SizedBox(height: 14),
        Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 180), child: GridView.builder(
          key: ValueKey(_category), itemCount: items.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8),
          itemBuilder: (context, index) => InkResponse(
            radius: 25, onTap: () { _recent.recordRecent(items[index]); widget.onSelected(items[index]); Navigator.pop(context); },
            child: Center(child: Text(items[index], style: const TextStyle(fontSize: 27))),
          ),
        ))),
      ]),
    )));
  }
}
