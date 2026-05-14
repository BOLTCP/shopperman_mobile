import 'package:supabase_flutter/supabase_flutter.dart';

class PaymentService {
  static final _db = Supabase.instance.client;

  static Future<Map<String, dynamic>?> getPaymentMethod() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return null;

    return await _db
        .from('payment_methods')
        .select()
        .eq('user_uuid', userId)
        .maybeSingle();
  }

  static Future<bool> hasPaymentMethod() async {
    final method = await getPaymentMethod();
    return method != null;
  }

  static Future<void> saveBankCard({
    required String cardholderName,
    required String cardLast4,
  }) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    final masked = '**** **** **** $cardLast4';

    await _db.from('payment_methods').upsert(
      {
        'user_uuid': userId,
        'type': 'bank_card',
        'cardholder_name': cardholderName,
        'card_last4': cardLast4,
        'card_masked': masked,
        'wallet_id': null,
        'wallet_balance': 0,
      },
      onConflict: 'user_uuid',
    );
  }

  static Future<void> setupWallet() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    await _db.from('payment_methods').upsert(
      {
        'user_uuid': userId,
        'type': 'wallet',
        'cardholder_name': null,
        'card_last4': null,
        'card_masked': null,
        'wallet_balance': 0,
      },
      onConflict: 'user_uuid',
    );
  }

  static Future<void> topUpWallet({required double amount}) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    final existing = await getPaymentMethod();
    if (existing == null) throw Exception('Хэтэвч олдсонгүй');

    final currentBalance =
        (existing['wallet_balance'] as num?)?.toDouble() ?? 0;
    final newBalance = currentBalance + amount;

    await _db
        .from('payment_methods')
        .update({'wallet_balance': newBalance})
        .eq('user_uuid', userId);
  }

  static Future<void> deletePaymentMethod() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    await _db.from('payment_methods').delete().eq('user_uuid', userId);
  }
}
