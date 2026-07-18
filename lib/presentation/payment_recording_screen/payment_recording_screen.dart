import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import './widgets/payment_form_widget.dart';
import './widgets/payment_member_info_widget.dart';
import './widgets/receipt_preview_widget.dart';

class PaymentRecordingScreen extends StatefulWidget {
  final Map<String, dynamic>? memberData;

  const PaymentRecordingScreen({this.memberData, super.key});

  @override
  State<PaymentRecordingScreen> createState() => _PaymentRecordingScreenState();
}

class _PaymentRecordingScreenState extends State<PaymentRecordingScreen> {
  String _paymentMode = 'cash';
  int _amountEntered = 0;
  bool _isSubmitting = false;
  bool _receiptVisible = false;
  String _note = '';

  late Map<String, dynamic> _member;

  @override
  void initState() {
    super.initState();
    _member =
        widget.memberData ??
        {
          'id': '',
          'name': 'Member',
          'phone': '',
          'plan': 'Monthly',
          'planPrice': 0,
          'balanceDue': 0,
          'photoUrl': '',
          'semanticLabel': '',
        };
  }

  void _onAmountChanged(int amount) {
    setState(() {
      _amountEntered = amount;
      _receiptVisible = amount > 0;
    });
  }

  void _onModeChanged(String mode) {
    setState(() => _paymentMode = mode);
  }

  void _onNoteChanged(String note) {
    _note = note;
  }

  Future<void> _onSubmit() async {
    if (_amountEntered <= 0) return;
    setState(() => _isSubmitting = true);

    final memberId = _member['id'] as String? ?? '';
    final balanceDue = _member['balanceDue'] as int? ?? 0;
    final newBalance = (balanceDue - _amountEntered).clamp(0, balanceDue);
    final noteText = _note.isNotEmpty
        ? _note
        : (_amountEntered >= balanceDue ? 'Full payment' : 'Partial payment');

    if (memberId.isNotEmpty) {
      final result = await SupabaseService.instance.recordPayment(
        memberId: memberId,
        amount: _amountEntered,
        mode: _paymentMode,
        note: noteText,
        balanceDueAfter: newBalance,
      );

      if (mounted) {
        setState(() => _isSubmitting = false);
        if (result != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Payment of ₹$_amountEntered recorded for ${_member['name']}',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
              ),
              backgroundColor: AppTheme.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
          context.pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Failed to record payment. Please try again.',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
              ),
              backgroundColor: AppTheme.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      }
    } else {
      // No member ID — just show success (demo mode)
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Payment of ₹$_amountEntered recorded',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
            ),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width >= 600;
    final balanceDue = _member['balanceDue'] as int? ?? 0;
    final newBalance = _amountEntered > 0
        ? (balanceDue - _amountEntered).clamp(0, balanceDue)
        : balanceDue;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // AppBar
            Container(
              color: AppTheme.surfaceLight,
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 12),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.surfaceVariantLight,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Record Payment',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? 40 : 16,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PaymentMemberInfoWidget(member: _member),
                    const SizedBox(height: 16),
                    PaymentFormWidget(
                      member: _member,
                      paymentMode: _paymentMode,
                      onAmountChanged: _onAmountChanged,
                      onModeChanged: _onModeChanged,
                    ),
                    const SizedBox(height: 16),
                    if (_amountEntered > 0)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: newBalance == 0
                              ? AppTheme.successContainer
                              : AppTheme.warningContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              newBalance == 0
                                  ? Icons.check_circle_rounded
                                  : Icons.info_rounded,
                              color: newBalance == 0
                                  ? AppTheme.success
                                  : AppTheme.warning,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                newBalance == 0
                                    ? 'Full payment — no balance remaining'
                                    : 'Partial payment — ₹$newBalance still due after this',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: newBalance == 0
                                      ? AppTheme.success
                                      : AppTheme.warning,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (_receiptVisible)
                      ReceiptPreviewWidget(
                        member: _member,
                        amount: _amountEntered,
                        mode: _paymentMode,
                        newBalance: newBalance,
                      ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        onPressed: (_isSubmitting || _amountEntered <= 0)
                            ? null
                            : _onSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.check_rounded, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Record ₹$_amountEntered Payment',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
