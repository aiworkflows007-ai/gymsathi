import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/custom_image_widget.dart';
import '../../../widgets/status_badge_widget.dart';

class MemberHeaderCardWidget extends StatelessWidget {
  final Map<String, dynamic> member;

  const MemberHeaderCardWidget({required this.member, super.key});

  MemberStatus _getStatus(String s) {
    switch (s) {
      case 'active':
        return MemberStatus.active;
      case 'expiring':
        return MemberStatus.expiring;
      case 'expired':
        return MemberStatus.expired;
      default:
        return MemberStatus.active;
    }
  }

  @override
  Widget build(BuildContext context) {
    final balanceDue = member['balanceDue'] as int;
    final daysLeft = member['daysLeft'] as int;
    final status = member['status'] as String;

    return Container(
      color: AppTheme.surfaceLight,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          // Member photo
          Hero(
            tag: 'member-photo-${member['id']}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: CustomImageWidget(
                imageUrl: member['photoUrl'] as String,
                width: 72,
                height: 72,
                fit: BoxFit.cover,
                semanticLabel: member['semanticLabel'] as String,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member['name'] as String,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.phone_rounded,
                      size: 13,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '+91 ${member['phone']}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    StatusBadgeWidget(status: _getStatus(status)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        member['plan'] as String,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Right side: expiry + balance
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: daysLeft <= 0
                      ? AppTheme.errorContainer
                      : daysLeft <= 7
                      ? AppTheme.warningContainer
                      : AppTheme.successContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  daysLeft > 0 ? '$daysLeft days left' : 'Expired',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: daysLeft <= 0
                        ? AppTheme.error
                        : daysLeft <= 7
                        ? AppTheme.warning
                        : AppTheme.success,
                  ),
                ),
              ),
              if (balanceDue > 0) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.pendingContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Due ₹$balanceDue',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.pendingColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}