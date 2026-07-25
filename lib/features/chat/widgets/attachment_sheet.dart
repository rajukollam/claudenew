import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import 'attachment_button.dart';

class AttachmentSheet extends StatelessWidget {
  const AttachmentSheet({super.key, required this.onPhotoPressed, required this.onVideoPressed, required this.onDocumentPressed, required this.onCameraPressed, required this.onLocationPressed, required this.onVoicePressed});
  final Future<void> Function() onPhotoPressed;
  final Future<void> Function() onVideoPressed;
  final Future<void> Function() onDocumentPressed;
  final Future<void> Function() onCameraPressed;
  final Future<void> Function() onLocationPressed;
  final Future<void> Function() onVoicePressed;
  Future<void> _select(BuildContext context, Future<void> Function() action) async { Navigator.of(context).pop(); await action(); }
  @override
  Widget build(BuildContext context) => SafeArea(top: false, child: Padding(
    padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textSecondary.withValues(alpha: .45), borderRadius: BorderRadius.circular(99))),
      const SizedBox(height: 22),
      Align(alignment: Alignment.centerLeft, child: Text('Share', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -.4))),
      const SizedBox(height: 18),
      Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        AttachmentButton(icon: Icons.photo_rounded, label: 'Photo', color: const Color(0xFF9B7BFF), onPressed: () => _select(context, onPhotoPressed)),
        AttachmentButton(icon: Icons.videocam_rounded, label: 'Video', color: const Color(0xFF4F9CFF), onPressed: () => _select(context, onVideoPressed)),
        AttachmentButton(icon: Icons.description_rounded, label: 'Document', color: const Color(0xFF37C777), onPressed: () => _select(context, onDocumentPressed)),
      ]),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        AttachmentButton(icon: Icons.photo_camera_rounded, label: 'Camera', color: const Color(0xFFFFA249), onPressed: () => _select(context, onCameraPressed)),
        AttachmentButton(icon: Icons.location_on_rounded, label: 'Location', color: const Color(0xFFFF657B), onPressed: () => _select(context, onLocationPressed)),
        AttachmentButton(icon: Icons.mic_rounded, label: 'Voice', color: const Color(0xFFFF6AB0), onPressed: () => _select(context, onVoicePressed)),
      ]),
    ]),
  ));
}
