import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class EmojiPickerPanel extends StatelessWidget {
  const EmojiPickerPanel({
    super.key,
    required this.onEmojiSelected,
    required this.onClose,
  });

  final ValueChanged<String> onEmojiSelected;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF17131D),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 315,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.sentiment_satisfied_alt_rounded,
                      color: AppColors.heart,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Emojis',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      onPressed: onClose,
                      icon: const Icon(Icons.keyboard_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: EmojiPicker(
                  onEmojiSelected: (_, emoji) => onEmojiSelected(emoji.emoji),
                  config: const Config(
                    height: 270,
                    checkPlatformCompatibility: true,
                    emojiViewConfig: EmojiViewConfig(emojiSizeMax: 29),
                    categoryViewConfig: CategoryViewConfig(
                      indicatorColor: AppColors.heart,
                      iconColorSelected: AppColors.heart,
                      iconColor: Colors.white54,
                      backgroundColor: Color(0xFF17131D),
                    ),
                    bottomActionBarConfig: BottomActionBarConfig(enabled: false),
                    searchViewConfig: SearchViewConfig(
                      backgroundColor: Color(0xFF17131D),
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'GIFs & stickers are ready for the media tray',
                  style: TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
