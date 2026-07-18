import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/custom_image_widget.dart';
import '../../../widgets/status_badge_widget.dart';

class MemberListItemWidget extends StatefulWidget {
  final Map<String, dynamic> member;
  final VoidCallback onTap;
  final Duration animationDelay;

  const MemberListItemWidget({
    required this.member,
    required this.onTap,
    this.animationDelay = Duration.zero,
    super.key,
  });

  @override
  State<MemberListItemWidget> createState() => _MemberListItemWidgetState();
}

class _MemberListItemWidgetState extends State<MemberListItemWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _opacity = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    Future.delayed(widget.animationDelay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  MemberStatus _getStatus(String status) {
    switch (status) {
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

  void _sendWhatsApp(String phone) {
    // TODO: Replace with url_launcher wa.me deep link
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final balanceDue = member['balanceDue'] as int;
    final status = member['status'] as String;
    final daysLeft = member['daysLeft'] as int;

    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: AppTheme.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.textPrimary.withAlpha(13),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(16),
              splashColor: AppTheme.primary.withAlpha(20),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    // Avatar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: CustomImageWidget(
                        imageUrl: member['photoUrl'] as String,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        semanticLabel: member['semanticLabel'] as String,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Name + plan info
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
                                  color: AppTheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  member['plan'] as String,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                daysLeft > 0
                                    ? 'Expires in $daysLeft days'
                                    : 'Expired ${(-daysLeft)} days ago',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: daysLeft <= 0
                                      ? AppTheme.error
                                      : daysLeft <= 7
                                      ? AppTheme.warning
                                      : AppTheme.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          if (balanceDue > 0) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.account_balance_wallet_rounded,
                                  size: 12,
                                  color: AppTheme.pendingColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Due: ₹$balanceDue',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.pendingColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    // Right side: status + whatsapp
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        StatusBadgeWidget(status: _getStatus(status)),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () => _sendWhatsApp(member['phone'] as String),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.chat_rounded,
                              size: 15,
                              color: Color(0xFF25D366),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}