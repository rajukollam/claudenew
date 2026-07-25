import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/message_model.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message, required this.isMine, required this.isSeenByPartner, required this.isDeliveredToPartner, required this.onLongPress, required this.onReactionTap});
  final MessageModel message;
  final bool isMine, isSeenByPartner, isDeliveredToPartner;

  /// Called with the long-press's global position, so the action sheet can
  /// anchor itself next to this bubble instead of the middle of the screen.
  final ValueChanged<Offset> onLongPress;
  final ValueChanged<String> onReactionTap;

  @override
  Widget build(BuildContext context) {
    final timestamp = message.sentAt == null ? 'Sending...' : DateFormat.jm().format(message.sentAt!);
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
        GestureDetector(
          onLongPressStart: (details) => onLongPress(details.globalPosition),
          child: Container(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            padding: message.isImageAttachment
                ? const EdgeInsets.all(4)
                : const EdgeInsets.fromLTRB(14, 10, 12, 7),
            decoration: BoxDecoration(
              color: isMine ? AppColors.primary : AppColors.surfaceLight,
              borderRadius: BorderRadius.only(topLeft: const Radius.circular(18), topRight: const Radius.circular(18), bottomLeft: Radius.circular(isMine ? 18 : 4), bottomRight: Radius.circular(isMine ? 4 : 18)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (message.forwardedFromId != null) const Align(alignment: Alignment.centerLeft, child: Padding(padding: EdgeInsets.only(bottom: 4), child: Text('\u{21AA} Forwarded', style: TextStyle(color: Colors.white70, fontSize: 11, fontStyle: FontStyle.italic)))),
              if (message.replyText != null) _ReplyReference(text: message.replyText!),
              if (message.isImageAttachment)
                _ImageAttachment(message: message)
              else if (message.isFileAttachment)
                _FileAttachment(message: message),
              if (message.text.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(
                    top: message.hasAttachment ? 6 : 0,
                    left: message.isImageAttachment ? 8 : 0,
                    right: message.isImageAttachment ? 8 : 0,
                  ),
                  child: Align(alignment: Alignment.centerLeft, child: Text(message.text, style: TextStyle(color: message.deletedAt != null ? Colors.white60 : Colors.white, height: 1.3, fontStyle: message.deletedAt != null ? FontStyle.italic : null))),
                ),
              const SizedBox(height: 4),
              Padding(
                padding: EdgeInsets.only(
                  left: message.isImageAttachment ? 8 : 0,
                  right: message.isImageAttachment ? 8 : 0,
                  bottom: message.isImageAttachment ? 4 : 0,
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(timestamp, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                  if (isMine) ...[const SizedBox(width: 4), Icon(isSeenByPartner || isDeliveredToPartner ? Icons.done_all : Icons.done, size: 16, color: isSeenByPartner ? Colors.lightBlueAccent : Colors.white70)],
                ]),
              ),
            ]),
          ),
        ),
        if (message.reactions.isNotEmpty) Padding(
          padding: EdgeInsets.only(left: isMine ? 0 : 22, right: isMine ? 22 : 0, top: 2),
          child: Wrap(spacing: 4, children: message.reactions.entries.map((entry) {
            return InkWell(
              onTap: () => onReactionTap(entry.key),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFF322A3B), border: Border.all(color: AppColors.heart.withValues(alpha: .5)), borderRadius: BorderRadius.circular(14)),
                child: Text('${entry.key} ${entry.value.length}', style: const TextStyle(fontSize: 12)),
              ),
            );
          }).toList()),
        ),
        if (message.pinnedAt != null) Padding(
          padding: EdgeInsets.only(left: isMine ? 0 : 22, right: isMine ? 22 : 0, top: 3),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.push_pin_rounded, size: 13, color: AppColors.heart), SizedBox(width: 3), Text('Pinned', style: TextStyle(fontSize: 11, color: Colors.white60))]),
        ),
      ]),
    );
  }
}

class _ReplyReference extends StatelessWidget {
  const _ReplyReference({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.only(left: 9, top: 6, bottom: 6),
    decoration: BoxDecoration(border: const Border(left: BorderSide(color: AppColors.heart, width: 3)), color: Colors.black12, borderRadius: BorderRadius.circular(5)),
    child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.white70)),
  );
}

class _ImageAttachment extends StatelessWidget {
  const _ImageAttachment({required this.message});
  final MessageModel message;

  @override
  Widget build(BuildContext context) {
    final url = message.attachmentUrl;
    if (url == null || url.isEmpty) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => _FullscreenImageViewer(imageUrl: url)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 260),
          child: Image.network(
            url,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const SizedBox(height: 180, width: 220, child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
            },
            errorBuilder: (context, error, stackTrace) => const SizedBox(
              height: 140, width: 220,
              child: Center(child: Icon(Icons.broken_image_outlined, color: Colors.white70)),
            ),
          ),
        ),
      ),
    );
  }
}

class _FileAttachment extends StatelessWidget {
  const _FileAttachment({required this.message});
  final MessageModel message;

  String _formatSize(int? bytes) {
    if (bytes == null) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final url = message.attachmentUrl;

    return GestureDetector(
      onTap: url == null ? null : () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      child: Container(
        constraints: const BoxConstraints(minWidth: 200),
        padding: const EdgeInsets.all(10),
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
            child: const Icon(Icons.insert_drive_file_outlined, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(message.attachmentName ?? 'Document', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13.5)),
              if (message.attachmentSize != null)
                Text(_formatSize(message.attachmentSize), style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _FullscreenImageViewer extends StatelessWidget {
  const _FullscreenImageViewer({required this.imageUrl});
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)),
      body: Center(child: InteractiveViewer(child: Image.network(imageUrl))),
    );
  }
}