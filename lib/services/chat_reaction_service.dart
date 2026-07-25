import 'package:hive_flutter/hive_flutter.dart';

class ChatReactionService {
  static const _boxName = 'chat_reactions';
  Box<dynamic> get _box => Hive.box<dynamic>(_boxName);
  static Future<void> init() => Hive.openBox<dynamic>(_boxName);

  String? reactionFor(String userId, String messageId) => _box.get('$userId:$messageId') as String?;

  Future<String?> toggle({required String userId, required String messageId, required String emoji}) async {
    final key = '$userId:$messageId';
    if (reactionFor(userId, messageId) == emoji) {
      await _box.delete(key);
      return null;
    }
    await _box.put(key, emoji);
    final recent = List<String>.from(_box.get('recent_emojis', defaultValue: const <String>[]) as List)
      ..remove(emoji)
      ..insert(0, emoji);
    await _box.put('recent_emojis', recent.take(18).toList());
    return emoji;
  }

  List<String> get recentEmojis => List<String>.from(_box.get('recent_emojis', defaultValue: const <String>[]) as List);

  Future<void> recordRecent(String emoji) async {
    final recent = recentEmojis..remove(emoji)..insert(0, emoji);
    await _box.put('recent_emojis', recent.take(18).toList());
  }
}
