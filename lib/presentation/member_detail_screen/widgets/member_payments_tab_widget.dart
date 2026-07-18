import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../services/supabase_service.dart';
import '../../../theme/app_theme.dart';
import '../../../routes/app_routes.dart';

class MemberPaymentsTabWidget extends StatefulWidget {
  final Map<String, dynamic> member;
  final VoidCallback? onPaymentRecorded;

  const MemberPaymentsTabWidget({
    required this.member,
    this.onPaymentRecorded,
    super.key,
  });

  @override
  State<MemberPaymentsTabWidget> createState() =>
      _MemberPaymentsTabWidgetState();
}

class _MemberPaymentsTabWidgetState extends State<MemberPaymentsTabWidget> {
  List<Map<String, dynamic>> _payments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    setState(() => _isLoading = true);
    final memberId = widget.member['id'] as String? ?? '';
    if (memberId.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }
    final data = await SupabaseService.instance.getPaymentsForMember(memberId);
    if (mounted) {
      setState(() {
        _payments = data;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPaid = _payments.fold<int>(
      0,
      (sum, p) => sum + (p['amount'] as int? ?? 0),
    );
    final balanceDue = widget.member['balanceDue'] as int? ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary row
          Row(
            children: [
              Expanded(
                child: _PaymentSummaryCard(
                  label: 'Total Paid',
                  value: '₹$totalPaid',
                  icon: Icons.check_circle_rounded,
                  color: AppTheme.success,
                  bgColor: AppTheme.successContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PaymentSummaryCard(
                  label: 'Balance Due',
                  value: '₹$balanceDue',
                  icon: Icons.account_balance_wallet_rounded,
                  color: AppTheme.pendingColor,
                  bgColor: AppTheme.pendingContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Record payment CTA
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () async {
                await context.push(
                  AppRoutes.paymentRecordingScreen,
                  extra: widget.member,
                );
                // Refresh after returning
                await _loadPayments();
                widget.onPaymentRecorded?.call();
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                'Record New Payment',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Payment History',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_payments.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariantLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  'No payments recorded yet',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            )
          else
            ..._payments.map((p) => _PaymentHistoryItem(payment: p)),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

class _PaymentSummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bgColor;

  const _PaymentSummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: color.withAlpha(179),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentHistoryItem extends StatelessWidget {
  final Map<String, dynamic> payment;

  const _PaymentHistoryItem({required this.payment});

  @override
  Widget build(BuildContext context) {
    final mode = payment['mode'] as String? ?? 'cash';
    final isUpi = mode == 'upi';
    final balanceDue = payment['balance_due_after'] as int? ?? 0;
    final note = payment['note'] as String? ?? 'Payment';
    final amount = payment['amount'] as int? ?? 0;
    final createdAt = payment['created_at'] as String? ?? '';
    final date = createdAt.isNotEmpty ? createdAt.substring(0, 10) : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppTheme.textPrimary.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isUpi
                  ? const Color(0xFFEEF2FF)
                  : AppTheme.successContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isUpi ? Icons.phone_android_rounded : Icons.payments_rounded,
              size: 20,
              color: isUpi ? AppTheme.primary : AppTheme.success,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note.isNotEmpty ? note : 'Payment',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isUpi
                            ? AppTheme.primaryContainer
                            : AppTheme.successContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isUpi ? 'UPI' : mode.toUpperCase(),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isUpi ? AppTheme.primary : AppTheme.success,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      date,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
                if (balanceDue > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      '₹$balanceDue still due',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppTheme.warning,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Text(
            '₹$amount',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.success,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
