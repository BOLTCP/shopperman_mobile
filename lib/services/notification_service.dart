import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationService {
  static final _db = Supabase.instance.client;

  static Future<List<Map<String, dynamic>>> getNotifications() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return [];

    final data = await _db
        .from('notifications')
        .select()
        .eq('user_uuid', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(data);
  }

  static Future<void> markAsRead(String uuid) async {
    await _db
        .from('notifications')
        .update({'is_read': true})
        .eq('uuid', uuid);
  }

  static Future<void> markAllAsRead() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return;
    await _db
        .from('notifications')
        .update({'is_read': true})
        .eq('user_uuid', userId)
        .eq('is_read', false);
  }

  static Future<int> getUnreadCount() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return 0;
    final data = await _db
        .from('notifications')
        .select('uuid')
        .eq('user_uuid', userId)
        .eq('is_read', false);
    return (data as List).length;
  }
}
