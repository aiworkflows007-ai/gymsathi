import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/custom_image_widget.dart';
import '../../../widgets/status_badge_widget.dart';

class AbsentAlertWidget extends StatelessWidget {
  final List<Map<String, dynamic>> absentMembers;

  const AbsentAlertWidget({required this.absentMembers, super.key});

  void _sendWhatsAppMissYou(String phone, String name) {
    // TODO: Replace with url_launcher wa.me deep link
    // Message: "Rathore Fitness Gym: $name ji, aapko miss kar rahe hain! Aiye gym mein..."
  }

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
    if (absentMembers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.celebration_rounded,
              size: 56,
              color: AppTheme.success,
            ),
            const SizedBox(height: 12),
            Text(
              'Great attendance!',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'No members absent for 7+ days',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Alert header
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.errorContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppTheme.error,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${absentMembers.length} members absent for 7+ days — call them!',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...absentMembers.map(
            (m) => _AbsentMemberCard(
              member: m,
              onWhatsApp: () => _sendWhatsAppMissYou(
                m['phone'] as String,
                m['name'] as String,
              ),
              statusWidget: StatusBadgeWidget(
                status: _getStatus(m['status'] as String),
              ),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

class _AbsentMemberCard extends StatelessWidget {
  final Map<String, dynamic> member;
  final VoidCallback onWhatsApp;
  final Widget statusWidget;

  const _AbsentMemberCard({
    required this.member,
    required this.onWhatsApp,
    required this.statusWidget,
  });

  @override
  Widget build(BuildContext context) {
    final daysAbsent = member['daysAbsent'] as int;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.error.withAlpha(51), width: 1),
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
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: CustomImageWidget(
              imageUrl: member['photoUrl'] as String,
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              semanticLabel: member['semanticLabel'] as String,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member['name'] as String,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.errorContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$daysAbsent days absent',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.error,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    statusWidget,
                  ],
                ),
              ],
            ),
          ),
          // WhatsApp "We Miss You" button
          GestureDetector(
            onTap: onWhatsApp,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.chat_rounded,
                    size: 15,
                    color: Color(0xFF25D366),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Miss You',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF25D366),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}