import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../routes/app_routes.dart';

class MemberOverviewTabWidget extends StatelessWidget {
  final Map<String, dynamic> member;

  const MemberOverviewTabWidget({required this.member, super.key});

  void _sendWhatsAppReminder(String type, String phone, String name) {
    // TODO: Replace with url_launcher wa.me deep link
    // Gym-branded message templates:
    // fee_due: "Rathore Fitness Gym: Namaskar $name ji, aapki fees ₹X baki hai..."
    // expiry: "Rathore Fitness Gym: aapki membership 3 din me expire ho rahi hai..."
  }

  @override
  Widget build(BuildContext context) {
    final phone = member['phone'] as String;
    final name = member['name'] as String;
    final joinDate = member['joinDate'] as String;
    final expiryDate = member['expiryDate'] as String;
    final planPrice = member['planPrice'] as int;
    final balanceDue = member['balanceDue'] as int;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Plan details card
          _SectionCard(
            title: 'Plan Details',
            child: Column(
              children: [
                _DetailRow(
                  icon: Icons.fitness_center_rounded,
                  label: 'Plan',
                  value: member['plan'] as String,
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  icon: Icons.calendar_today_rounded,
                  label: 'Join Date',
                  value: joinDate,
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  icon: Icons.event_rounded,
                  label: 'Expiry Date',
                  value: expiryDate,
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  icon: Icons.currency_rupee_rounded,
                  label: 'Plan Price',
                  value: '₹$planPrice',
                ),
                if (balanceDue > 0) ...[
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: Icons.account_balance_wallet_rounded,
                    label: 'Balance Due',
                    value: '₹$balanceDue',
                    valueColor: AppTheme.pendingColor,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Quick actions
          _SectionCard(
            title: 'Quick Actions',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.currency_rupee_rounded,
                        label: 'Record Payment',
                        color: AppTheme.primary,
                        bgColor: AppTheme.primaryContainer,
                        onTap: () => context.push(
                          AppRoutes.paymentRecordingScreen,
                          extra: member,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.chat_rounded,
                        label: 'Fee Reminder',
                        color: const Color(0xFF25D366),
                        bgColor: const Color(0xFFE8F5E9),
                        onTap: () =>
                            _sendWhatsAppReminder('fee_due', phone, name),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.refresh_rounded,
                        label: 'Renewal Reminder',
                        color: AppTheme.warning,
                        bgColor: AppTheme.warningContainer,
                        onTap: () =>
                            _sendWhatsAppReminder('expiry', phone, name),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.favorite_rounded,
                        label: 'We Miss You',
                        color: AppTheme.error,
                        bgColor: AppTheme.errorContainer,
                        onTap: () =>
                            _sendWhatsAppReminder('miss_you', phone, name),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Notes
          _SectionCard(
            title: 'Notes',
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariantLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Member prefers morning sessions. Has lower back issue — avoid deadlifts. Regular attendee.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.textPrimary.withAlpha(13),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppTheme.surfaceVariantLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: AppTheme.textSecondary),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: valueColor ?? AppTheme.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
