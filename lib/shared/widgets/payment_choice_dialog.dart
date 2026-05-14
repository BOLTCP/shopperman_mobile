import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shopperman_mobile/services/payment_service.dart';

Future<void> showPaymentSetupDialog(
  BuildContext context, {
  VoidCallback? onComplete,
}) async {
  final choice = await showDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (_) => const _PaymentChoiceDialog(),
  );
  if (choice == null || !context.mounted) return;

  if (choice == 'bank_card') {
    await _showBankCardDialog(context);
  } else {
    await _showWalletDialog(context);
  }

  if (context.mounted) onComplete?.call();
}

Future<void> showTopUpDialog(BuildContext context, {VoidCallback? onComplete}) async {
  final amountCtrl = TextEditingController();

  final amount = await showDialog<double>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.add_rounded,
                size: 18, color: Color(0xFF059669)),
          ),
          const SizedBox(width: 10),
          const Text('Хэтэвч цэнэглэх',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 4),
          TextField(
            controller: amountCtrl,
            autofocus: true,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
            ],
            onChanged: (_) => setSt(() {}),
            decoration: InputDecoration(
              labelText: 'Дүн (₮)',
              prefixIcon: const Icon(Icons.monetization_on_outlined, size: 18),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFF059669), width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.credit_card_rounded,
                size: 13, color: Color(0xFF94A3B8)),
            const SizedBox(width: 5),
            const Expanded(
              child: Text(
                'Дараах алхамд банкны картын мэдээлэл оруулна уу.',
                style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF94A3B8),
                    height: 1.4),
              ),
            ),
          ]),
        ]),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF64748B),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final v = double.tryParse(amountCtrl.text.trim());
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Дараах'),
          ),
        ],
      ),
    ),
  );
  amountCtrl.dispose();

  if (amount == null || !context.mounted) return;

  final paid = await _showTopUpCardDialog(context, amount: amount);
  if (!paid || !context.mounted) return;

  try {
    await PaymentService.topUpWallet(amount: amount);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${amount.toStringAsFixed(0)}₮ амжилттай нэмэгдлээ'),
          backgroundColor: const Color(0xFF059669),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      onComplete?.call();
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Алдаа: $e'),
            backgroundColor: const Color(0xFFEF4444)),
      );
    }
  }
}

// ── Choice dialog ─────────────────────────────────────────────────────────────
class _PaymentChoiceDialog extends StatelessWidget {
  const _PaymentChoiceDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.payments_outlined, size: 18, color: Color(0xFF2563EB)),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Төлбөрийн хэрэгсэл', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
                  Text('Нэгийг сонгоно уу', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                ]),
              ),
            ]),
            const SizedBox(height: 20),
            _ChoiceCard(
              icon: Icons.credit_card_rounded,
              color: const Color(0xFF2563EB),
              bgColor: const Color(0xFFEFF6FF),
              label: 'Банк / Карт',
              sub: 'Visa / Mastercard картаа холбох',
              onTap: () => Navigator.pop(context, 'bank_card'),
            ),
            const SizedBox(height: 12),
            _ChoiceCard(
              icon: Icons.account_balance_wallet_rounded,
              color: const Color(0xFF059669),
              bgColor: const Color(0xFFECFDF5),
              label: 'Хэтэвч',
              sub: 'Аппын дотоод хэтэвч ашиглах',
              onTap: () => Navigator.pop(context, 'wallet'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF64748B),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Болих'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;
  final String label;
  final String sub;
  final VoidCallback onTap;
  const _ChoiceCard({required this.icon, required this.color, required this.bgColor, required this.label, required this.sub, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 22, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
              const SizedBox(height: 2),
              Text(sub, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            ]),
          ),
          Icon(Icons.arrow_forward_ios_rounded, size: 14, color: color.withValues(alpha: 0.6)),
        ]),
      ),
    );
  }
}

// ── Bank card dialog ──────────────────────────────────────────────────────────
Future<void> _showBankCardDialog(BuildContext context) async {
  final nameCtrl = TextEditingController();
  final cardCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool saving = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.credit_card_rounded, size: 18, color: Color(0xFF2563EB)),
          ),
          const SizedBox(width: 10),
          const Text('Банкны карт холбох', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ]),
        content: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 4),
            TextFormField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Карт эзэмшигчийн нэр',
                hintText: 'BOLD SURNAME',
                prefixIcon: const Icon(Icons.person_outline_rounded, size: 18),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Нэр оруулна уу' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: cardCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                _CardNumberFormatter(),
              ],
              maxLength: 19,
              decoration: InputDecoration(
                labelText: 'Картын дугаар',
                hintText: 'XXXX XXXX XXXX XXXX',
                prefixIcon: const Icon(Icons.payment_rounded, size: 18),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                counterText: '',
              ),
              validator: (v) {
                final digits = v?.replaceAll(' ', '') ?? '';
                if (digits.length != 16) return '16 оронтой дугаар оруулна уу';
                return null;
              },
            ),
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.lock_outline_rounded, size: 13, color: Color(0xFF94A3B8)),
              const SizedBox(width: 4),
              const Expanded(
                child: Text(
                  'Картын дугаарыг бид хадгалдаггүй. Зөвхөн сүүлийн 4 орон хадгалагдана.',
                  style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8), height: 1.4),
                ),
              ),
            ]),
          ]),
        ),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF64748B),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: saving ? null : () => Navigator.pop(ctx),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: saving
                ? null
                : () async {
                    if (!formKey.currentState!.validate()) return;
                    setSt(() => saving = true);
                    final digits = cardCtrl.text.replaceAll(' ', '');
                    final last4 = digits.substring(digits.length - 4);
                    try {
                      await PaymentService.saveBankCard(
                        cardholderName: nameCtrl.text.trim().toUpperCase(),
                        cardLast4: last4,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    } catch (e) {
                      setSt(() => saving = false);
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text('Алдаа: $e'), backgroundColor: const Color(0xFFEF4444)),
                        );
                      }
                    }
                  },
            child: saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Холбох'),
          ),
        ],
      ),
    ),
  );
  nameCtrl.dispose();
  cardCtrl.dispose();
}

// ── Wallet setup dialog ───────────────────────────────────────────────────────
Future<void> _showWalletDialog(BuildContext context) async {
  bool saving = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.account_balance_wallet_rounded, size: 18, color: Color(0xFF059669)),
          ),
          const SizedBox(width: 10),
          const Text('Хэтэвч үүсгэх', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Дотоод хэтэвч', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF059669))),
              SizedBox(height: 4),
              Text(
                'Та аппын дотоод хэтэвч үүсгэх гэж байна. Хэтэвчэндээ мөнгө нэмснээр захиалга хийх боломжтой болно.',
                style: TextStyle(fontSize: 12, color: Color(0xFF064E3B), height: 1.5),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.lock_outline_rounded, size: 13, color: Color(0xFF94A3B8)),
            const SizedBox(width: 4),
            const Expanded(
              child: Text(
                'Хэтэвчний мэдээлэл шифрлэгдэн хадгалагдана.',
                style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
              ),
            ),
          ]),
        ]),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF64748B),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: saving ? null : () => Navigator.pop(ctx),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: saving
                ? null
                : () async {
                    setSt(() => saving = true);
                    try {
                      await PaymentService.setupWallet();
                      if (ctx.mounted) Navigator.pop(ctx);
                    } catch (e) {
                      setSt(() => saving = false);
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text('Алдаа: $e'), backgroundColor: const Color(0xFFEF4444)),
                        );
                      }
                    }
                  },
            child: saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Үүсгэх'),
          ),
        ],
      ),
    ),
  );
}

// ── Top-up card payment dialog ──────────────────────────────────────────────────
Future<bool> _showTopUpCardDialog(
  BuildContext context, {
  required double amount,
}) async {
  final cardCtrl = TextEditingController();
  final expiryCtrl = TextEditingController();
  final cvvCtrl = TextEditingController();
  final nameCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final amtLabel =
      amount >= 1000000
          ? '${(amount / 1000000).toStringAsFixed(1)}M₮'
          : amount >= 1000
              ? '${(amount / 1000).toStringAsFixed(0)}K₮'
              : '${amount.toStringAsFixed(0)}₮';

  bool processing = false;
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          title: Row(children: [
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.credit_card_rounded,
                  size: 18, color: Color(0xFF1D4ED8)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                const Text('Банкны картаар цэнэглэх',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                Text('Төлөх дүн: $amtLabel',
                    style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF2563EB),
                        fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
          content: Form(
            key: formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(children: [
                  const Icon(Icons.credit_card_rounded,
                      size: 20, color: Colors.white70),
                  const SizedBox(width: 8),
                  Text('VISA / MASTERCARD',
                      style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.85),
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(amtLabel,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: cardCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  _CardNumberFormatter(),
                ],
                maxLength: 19,
                decoration: InputDecoration(
                  labelText: 'Картын дугаар',
                  hintText: 'XXXX XXXX XXXX XXXX',
                  prefixIcon:
                      const Icon(Icons.payment_rounded, size: 18),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                        color: Color(0xFF2563EB), width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  counterText: '',
                ),
                validator: (v) {
                  final d = v?.replaceAll(' ', '') ?? '';
                  if (d.length != 16) return '16 оронтой дугаар оруулна уу';
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: expiryCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _ExpiryFormatter(),
                    ],
                    maxLength: 5,
                    decoration: InputDecoration(
                      labelText: 'Дуусгах огноо',
                      hintText: 'MM/YY',
                      prefixIcon: const Icon(
                          Icons.calendar_month_outlined,
                          size: 18),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                            color: Color(0xFF2563EB), width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      counterText: '',
                    ),
                    validator: (v) {
                      final clean = v?.replaceAll('/', '') ?? '';
                      if (clean.length != 4) {
                        return 'Оруулна уу';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: cvvCtrl,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    decoration: InputDecoration(
                      labelText: 'CVV',
                      hintText: '•••',
                      prefixIcon:
                          const Icon(Icons.lock_outline_rounded, size: 18),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                            color: Color(0xFF2563EB), width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                    validator: (v) {
                      if ((v?.length ?? 0) < 3) return 'Оруулна уу';
                      return null;
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              TextFormField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Карт эзэмшигчийн нэр',
                  hintText: 'BOLD SURNAME',
                  prefixIcon: const Icon(
                      Icons.person_outline_rounded,
                      size: 18),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                        color: Color(0xFF2563EB), width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty)
                        ? 'Нэр оруулна уу'
                        : null,
              ),
              const SizedBox(height: 10),
              Row(children: [
                const Icon(Icons.lock_outline_rounded,
                    size: 13, color: Color(0xFF94A3B8)),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    'Картын мэдээлэл шифрлэгдэн дамжуулагдна. CVV хадгалахгүй.',
                    style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF94A3B8),
                        height: 1.4),
                  ),
                ),
              ]),
            ]),
          ),
          actions: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF64748B),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed:
                  processing ? null : () => Navigator.pop(ctx, false),
              child: const Text('Болих'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: processing
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setSt(() => processing = true);
                      await Future.delayed(
                          const Duration(milliseconds: 800));
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    },
              child: processing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text('Төлөх · $amtLabel',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
            ),
          ],
        );
      },
    ),
  );

  cardCtrl.dispose();
  expiryCtrl.dispose();
  cvvCtrl.dispose();
  nameCtrl.dispose();
  return result == true;
}

// ── Card number formatter ───────────────────────────────────────────────────────
class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) {
    final digits = next.text.replaceAll(' ', '');
    final buf = StringBuffer();
    for (int i = 0; i < digits.length && i < 16; i++) {
      if (i > 0 && i % 4 == 0) buf.write(' ');
      buf.write(digits[i]);
    }
    final s = buf.toString();
    return next.copyWith(
      text: s,
      selection: TextSelection.collapsed(offset: s.length),
    );
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue next) {
    final digits = next.text.replaceAll('/', '');
    final buf = StringBuffer();
    for (int i = 0; i < digits.length && i < 4; i++) {
      if (i == 2) buf.write('/');
      buf.write(digits[i]);
    }
    final s = buf.toString();
    return next.copyWith(
      text: s,
      selection: TextSelection.collapsed(offset: s.length),
    );
  }
}
