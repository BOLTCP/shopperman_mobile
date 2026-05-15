import 'package:flutter/material.dart';

/// Shows a dialog letting the user choose between QPay QR code payment
/// or the normal (existing) checkout flow.
///
/// Returns `'qpay'` or `'normal'`, or `null` if dismissed.
Future<String?> showPaymentFlowDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (_) => const _PaymentFlowChoiceDialog(),
  );
}

class _PaymentFlowChoiceDialog extends StatelessWidget {
  const _PaymentFlowChoiceDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header icon
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.payment_rounded,
                  size: 28, color: Color(0xFF2563EB)),
            ),
            const SizedBox(height: 16),
            const Text(
              'Төлбөрийн арга сонгох',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B)),
            ),
            const SizedBox(height: 6),
            const Text(
              'Та хэрхэн төлбөрөө хийхийг сонгоно уу',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 24),

            // ── QPay QR option ──────────────────────────────────────
            _OptionCard(
              icon: Icons.qr_code_2_rounded,
              iconBg: const Color(0xFFF0FDF4),
              iconColor: const Color(0xFF059669),
              title: 'QPay QR код',
              subtitle: 'QR код уншуулж банкны апп-аар төлөх',
              borderColor: const Color(0xFF059669),
              onTap: () => Navigator.pop(context, 'qpay'),
            ),
            const SizedBox(height: 12),

            // ── Normal checkout option ──────────────────────────────
            _OptionCard(
              icon: Icons.credit_card_rounded,
              iconBg: const Color(0xFFEFF6FF),
              iconColor: const Color(0xFF2563EB),
              title: 'Энгийн төлбөр',
              subtitle: 'Банкны карт эсвэл хэтэвчээр төлөх',
              borderColor: const Color(0xFF2563EB),
              onTap: () => Navigator.pop(context, 'normal'),
            ),
            const SizedBox(height: 16),

            // Cancel
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Болих',
                  style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color borderColor;
  final VoidCallback onTap;

  const _OptionCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor.withValues(alpha: 0.35), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: borderColor.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B))),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xFF94A3B8))),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              size: 20, color: borderColor.withValues(alpha: 0.6)),
        ]),
      ),
    );
  }
}

/// Shows a placeholder QPay QR code dialog.
/// In production, this will display a real QR code generated via the QPay API.
///
/// QPay API Flow (for future implementation):
/// 1. POST /v2/auth/token — authenticate with merchant credentials (Basic Auth)
/// 2. POST /v2/invoice — create invoice, returns QR code image
/// 3. Display QR in this dialog
/// 4. Poll POST /v2/payment/check or listen for webhook callback
/// 5. On success → create order + navigate to success screen
Future<void> showQPayQrDialog(
  BuildContext context, {
  required double amount,
  VoidCallback? onPaymentSuccess,
}) async {
  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _QPayQrDialog(
      amount: amount,
      onPaymentSuccess: onPaymentSuccess,
    ),
  );
}

class _QPayQrDialog extends StatefulWidget {
  final double amount;
  final VoidCallback? onPaymentSuccess;

  const _QPayQrDialog({
    required this.amount,
    this.onPaymentSuccess,
  });

  @override
  State<_QPayQrDialog> createState() => _QPayQrDialogState();
}

class _QPayQrDialogState extends State<_QPayQrDialog> {
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _createInvoice();
  }

  Future<void> _createInvoice() async {
    // TODO: Replace with actual QPay API call via Supabase Edge Function
    // The flow would be:
    //   1. Call your Supabase Edge Function that authenticates with QPay
    //   2. Edge Function creates invoice via POST /v2/invoice
    //   3. Returns QR code image (base64) and invoice_id
    //   4. Display QR and start polling for payment confirmation
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      setState(() {
        _loading = false;
      });
    }
  }

  String _fmt(double v) {
    if (v >= 1000) {
      final s = v.toStringAsFixed(0);
      final buf = StringBuffer();
      for (int i = 0; i < s.length; i++) {
        if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
        buf.write(s[i]);
      }
      return '${buf}₮';
    }
    return '${v.toStringAsFixed(0)}₮';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.qr_code_2_rounded,
                      size: 18, color: Color(0xFF059669)),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('QPay төлбөр',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B))),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.close_rounded,
                        size: 16, color: Color(0xFF64748B)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Amount
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(children: [
                const Text('Төлөх дүн',
                    style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                const SizedBox(height: 4),
                Text(_fmt(widget.amount),
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E293B))),
              ]),
            ),
            const SizedBox(height: 20),

            // QR Code area
            if (_loading)
              const SizedBox(
                height: 200,
                child: Center(
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Color(0xFF059669)),
                ),
              )
            else if (_error != null)
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            size: 32, color: Color(0xFFEF4444)),
                        const SizedBox(height: 8),
                        Text(_error!,
                            style: const TextStyle(
                                fontSize: 13, color: Color(0xFFEF4444))),
                      ]),
                ),
              )
            else
              // Placeholder QR — will be replaced with real QPay QR image
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.qr_code_2_rounded,
                        size: 80, color: Color(0xFFCBD5E1)),
                    SizedBox(height: 12),
                    Text('QPay QR код',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF94A3B8))),
                    SizedBox(height: 4),
                    Text('API холболт хийгдэх үед\nQR код энд харагдана',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 11, color: Color(0xFFCBD5E1))),
                  ],
                ),
              ),
            const SizedBox(height: 16),

            // Instructions
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: const Color(0xFF059669).withValues(alpha: 0.2)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded,
                      size: 16, color: Color(0xFF059669)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Банкны аппликэйшн-ээр QR кодыг уншуулж төлбөрөө хийнэ үү.',
                      style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF059669),
                          height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Cancel button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF64748B),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Цуцлах',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
