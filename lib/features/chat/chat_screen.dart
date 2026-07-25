import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import '../../models/message_model.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import 'widgets/attachment_sheet.dart';
import 'widgets/emoji_picker_panel.dart';
import 'widgets/message_action_sheet.dart';
import 'widgets/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.partnerId, required this.partnerName, required this.partnerPhoto});
  final String partnerId, partnerName, partnerPhoto;
  @override State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _chat = ChatService();
  final _auth = AuthService();
  final _imagePicker = ImagePicker();
  bool _sending = false, _emojiOpen = false, _uploadingAttachment = false;
  MessageModel? _reply;

  @override void dispose() { _controller.dispose(); super.dispose(); }

  Future<void> _send() async {
    final user = _auth.currentUser; final text = _controller.text.trim();
    if (user == null || text.isEmpty || _sending) return;
    final reply = _reply; setState(() { _sending = true; _reply = null; }); _controller.clear();
    try { await _chat.sendMessage(currentUserId: user.id, partnerId: widget.partnerId, text: text, replyTo: reply); }
    catch (_) { if (mounted) { _controller.text = text; setState(() => _reply = reply); } }
    finally { if (mounted) setState(() => _sending = false); }
  }

  Future<void> _showAttachmentSheet() async {
    final user = _auth.currentUser;
    if (user == null || _uploadingAttachment) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF17131D),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => AttachmentSheet(
        onPhotoPressed: () => _pickAndSendImage(user.id, ImageSource.gallery),
        onCameraPressed: () => _pickAndSendImage(user.id, ImageSource.camera),
        onDocumentPressed: () => _pickAndSendDocument(user.id),
        onVideoPressed: () => _showComingSoon('Video sharing'),
        onLocationPressed: () => _showComingSoon('Location sharing'),
        onVoicePressed: () => _showComingSoon('Voice messages'),
      ),
    );
  }

  Future<void> _showComingSoon(String feature) async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$feature is coming soon 🚀')));
  }

  Future<void> _pickAndSendImage(String userId, ImageSource source) async {
    final picked = await _imagePicker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;

    setState(() => _uploadingAttachment = true);
    try {
      await _chat.sendAttachmentMessage(
        currentUserId: userId,
        partnerId: widget.partnerId,
        file: File(picked.path),
        type: MessageAttachmentType.image,
      );
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to send photo. Please try again.')));
    } finally {
      if (mounted) setState(() => _uploadingAttachment = false);
    }
  }

  Future<void> _pickAndSendDocument(String userId) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any, withData: false);
    final path = result?.files.single.path;
    if (path == null) return;

    setState(() => _uploadingAttachment = true);
    try {
      await _chat.sendAttachmentMessage(
        currentUserId: userId,
        partnerId: widget.partnerId,
        file: File(path),
        type: MessageAttachmentType.file,
        fileName: result!.files.single.name,
      );
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to send document. Please try again.')));
    } finally {
      if (mounted) setState(() => _uploadingAttachment = false);
    }
  }

  @override Widget build(BuildContext context) {
    final user = _auth.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text('Please sign in again.')));
    return Scaffold(appBar: AppBar(title: Text(widget.partnerName)), body: Column(children: [
      Expanded(child: StreamBuilder<List<MessageModel>>(stream: _chat.messages(currentUserId: user.id, partnerId: widget.partnerId), builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Unable to load this conversation.'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final messages = snapshot.data!;
        return ListView.builder(reverse: true, padding: const EdgeInsets.symmetric(vertical: 12), itemCount: messages.length, itemBuilder: (_, index) {
          final message = messages[index]; final mine = message.senderId == user.id;
          return MessageBubble(message: message, isMine: mine, isSeenByPartner: message.isSeenBy(widget.partnerId), isDeliveredToPartner: message.isDeliveredTo(widget.partnerId), onReactionTap: (emoji) => _chat.toggleReaction(messageId: message.id, userId: user.id, emoji: emoji), onLongPress: (position) => _showActions(message, mine, user.id, position));
        });
      })),
      if (_uploadingAttachment) const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4), child: LinearProgressIndicator(minHeight: 2)),
      if (_reply != null) Container(width: double.infinity, margin: const EdgeInsets.fromLTRB(12, 0, 12, 4), padding: const EdgeInsets.all(10), child: Row(children: [Expanded(child: Text('Replying to: ${_reply!.text}', maxLines: 1, overflow: TextOverflow.ellipsis)), IconButton(onPressed: () => setState(() => _reply = null), icon: const Icon(Icons.close))])),
      Row(children: [
        IconButton(onPressed: _uploadingAttachment ? null : _showAttachmentSheet, icon: const Icon(Icons.add_circle_outline)),
        IconButton(onPressed: () { FocusScope.of(context).unfocus(); setState(() => _emojiOpen = !_emojiOpen); }, icon: Icon(_emojiOpen ? Icons.keyboard : Icons.sentiment_satisfied_alt)),
        Expanded(child: TextField(controller: _controller, minLines: 1, maxLines: 5, onSubmitted: (_) => _send(), decoration: const InputDecoration(hintText: 'Message'))),
        IconButton.filled(onPressed: _sending ? null : _send, icon: const Icon(Icons.send)),
      ]),
      AnimatedSize(duration: const Duration(milliseconds: 200), child: _emojiOpen ? EmojiPickerPanel(onClose: () => setState(() => _emojiOpen = false), onEmojiSelected: (emoji) { _controller.text += emoji; _controller.selection = TextSelection.collapsed(offset: _controller.text.length); }) : const SizedBox.shrink()),
    ]));
  }

  void _showActions(MessageModel message, bool mine, String userId, Offset anchor) {
    showMessageActionSheet(context, message: message, isMine: mine, anchor: anchor, onReaction: (emoji) async {
      try {
        await _chat.toggleReaction(messageId: message.id, userId: userId, emoji: emoji);
      } catch (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reaction could not be saved. Check the Supabase migration and connection.')));
      }
    }, onAction: (action) async {
      if (action == MessageAction.reply) setState(() => _reply = message);
      if (action == MessageAction.copy) await Clipboard.setData(ClipboardData(text: message.text));
      if (action == MessageAction.pin) await _chat.setPinned(messageId: message.id, pinned: message.pinnedAt == null);
      if (action == MessageAction.delete) await _chat.deleteForEveryone(message.id);
      if (action == MessageAction.forward) {
        await _chat.forwardMessage(currentUserId: userId, partnerId: widget.partnerId, source: message);
      }
    });
  }
}