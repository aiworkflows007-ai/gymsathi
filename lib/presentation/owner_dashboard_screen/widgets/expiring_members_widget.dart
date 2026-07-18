import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../routes/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/custom_image_widget.dart';

class ExpiringMembersWidget extends StatelessWidget {
  final List<Map<String, dynamic>> members;

  const ExpiringMembersWidget({required this.members, super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Expiring This Week',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            TextButton(
              onPressed: () => context.go(AppRoutes.memberListScreen),
              child: Text(
                'See All',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...members.map((m) => _ExpiringMemberRow(member: m)),
      ],
    );
  }
}

class _ExpiringMemberRow extends StatelessWidget {
  final Map<String, dynamic> member;

  const _ExpiringMemberRow({required this.member});

  void _sendWhatsApp(String phone, String name, int daysLeft) {
    // TODO: Replace with actual url_launcher wa.me deep link
    // url_launcher: launch('https://wa.me/91$phone?text=...')
  }

  @override
  Widget build(BuildContext context) {
    final daysLeft = member['daysLeft'] as int;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: daysLeft <= 2
              ? AppTheme.error.withAlpha(77)
              : AppTheme.warning.withAlpha(77),
          width: 1,
        ),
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
          // Avatar
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: CustomImageWidget(
              imageUrl: member['photoUrl'] as String,
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              semanticLabel: member['semanticLabel'] as String,
            ),
          ),
          const SizedBox(width: 12),
          // Name + plan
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
                const SizedBox(height: 3),
                Text(
                  '${member['plan']} • Expires in $daysLeft day${daysLeft == 1 ? '' : 's'}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: daysLeft <= 2 ? AppTheme.error : AppTheme.warning,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // WhatsApp button
          GestureDetector(
            onTap: () => _sendWhatsApp(
              member['phone'] as String,
              member['name'] as String,
              daysLeft,
            ),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.chat_rounded,
                size: 18,
                color: Color(0xFF25D366),
              ),
            ),
          ),
        ],
      ),
    );
  }
}