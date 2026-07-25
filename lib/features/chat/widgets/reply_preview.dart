import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/message_model.dart';

class ReplyPreview extends StatelessWidget {
  const ReplyPreview({super.key, required this.message, required this.onClose});
  final MessageModel message;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0), padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
    decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(14), border: Border(left: BorderSide(color: AppColors.primary, width: 4))),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Replying to', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12)), const SizedBox(height: 3), Text(message.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textSecondary))])),
      IconButton(tooltip: 'Cancel reply', onPressed: onClose, icon: const Icon(Icons.close_rounded)),
    ]),
  );
}
