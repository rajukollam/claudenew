import 'package:hive_flutter/hive_flutter.dart';

/// Per-account chat preferences stored locally. They never change the
/// partner's connection, message history, or chat list.
class ChatPreferencesService {
  static const _boxName = 'chat_preferences';

  Box<dynamic> get _box => Hive.box<dynamic>(_boxName);

  static Future<void> init() => Hive.openBox<dynamic>(_boxName);

  String _key(String userId, String preference) => '$userId:$preference';

  Set<String> _ids(String userId, String preference) =>
      Set<String>.from(_box.get(_key(userId, preference), defaultValue: const <String>[]) as List);

  bool isPinned(String userId, String partnerId) => _ids(userId, 'pinned').contains(partnerId);
  bool isBlocked(String userId, String partnerId) => _ids(userId, 'blocked').contains(partnerId);
  bool isHidden(String userId, String partnerId) => _ids(userId, 'hidden').contains(partnerId);

  Future<bool> togglePinned(String userId, String partnerId) async {
    final ids = _ids(userId, 'pinned');
    final isNowPinned = !ids.remove(partnerId);
    if (isNowPinned) ids.add(partnerId);
    await _box.put(_key(userId, 'pinned'), ids.toList());
    return isNowPinned;
  }

  Future<void> block(String userId, String partnerId) async {
    final blocked = _ids(userId, 'blocked')..add(partnerId);
    final hidden = _ids(userId, 'hidden')..add(partnerId);
    await _box.put(_key(userId, 'blocked'), blocked.toList());
    await _box.put(_key(userId, 'hidden'), hidden.toList());
  }

  Future<void> hide(String userId, String partnerId) async {
    final hidden = _ids(userId, 'hidden')..add(partnerId);
    await _box.put(_key(userId, 'hidden'), hidden.toList());
  }
}
