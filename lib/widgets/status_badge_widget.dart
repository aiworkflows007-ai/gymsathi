import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

enum MemberStatus { active, expiring, expired, pending }

class StatusBadgeWidget extends StatelessWidget {
  final MemberStatus status;
  final String? customLabel;

  const StatusBadgeWidget({required this.status, this.customLabel, super.key});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;
    IconData icon;

    switch (status) {
      case MemberStatus.active:
        bg = AppTheme.successContainer;
        fg = AppTheme.success;
        label = customLabel ?? 'Active';
        icon = Icons.check_circle_rounded;
        break;
      case MemberStatus.expiring:
        bg = AppTheme.warningContainer;
        fg = AppTheme.warning;
        label = customLabel ?? 'Expiring';
        icon = Icons.schedule_rounded;
        break;
      case MemberStatus.expired:
        bg = AppTheme.errorContainer;
        fg = AppTheme.error;
        label = customLabel ?? 'Expired';
        icon = Icons.cancel_rounded;
        break;
      case MemberStatus.pending:
        bg = AppTheme.pendingContainer;
        fg = AppTheme.pendingColor;
        label = customLabel ?? 'Pending';
        icon = Icons.hourglass_bottom_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
