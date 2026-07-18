import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../routes/app_routes.dart';
import '../../../services/supabase_service.dart';
import '../../../theme/app_theme.dart';

class DashboardAppBarWidget extends StatelessWidget {
  final Map<String, dynamic> gymData;

  const DashboardAppBarWidget({required this.gymData, super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime(2026, 7, 18);
    final hour = now.hour;
    String greeting;
    if (hour < 12) {
      greeting = 'Good Morning ☀️';
    } else if (hour < 17) {
      greeting = 'Good Afternoon 🌤️';
    } else {
      greeting = 'Good Evening 🌙';
    }

    return Container(
      color: AppTheme.surfaceLight,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        children: [
          // Gym logo avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primary, AppTheme.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                gymData['logoInitials'] as String,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  gymData['name'] as String,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Calendar → attendance tracking
          _IconButton(
            icon: Icons.calendar_today_rounded,
            onTap: () => context.go(AppRoutes.attendanceTrackingScreen),
          ),
          const SizedBox(width: 8),
          // Notifications → alerts panel
          Stack(
            children: [
              _IconButton(
                icon: Icons.notifications_outlined,
                onTap: () => _showNotifications(context),
              ),
              Positioned(
                right: 4,
                top: 4,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppTheme.error,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showNotifications(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _NotificationsSheet(),
    );
  }
}

/// Alerts panel: pending verifications, expiring memberships, unpaid dues.
class _NotificationsSheet extends StatelessWidget {
  const _NotificationsSheet();

  Future<Map<String, dynamic>> _loadAlerts() async {
    final members = await SupabaseService.instance.getMembers();
    final pending = await SupabaseService.instance.getPendingAttendance();
    final expiring =
        members.where((m) => m['status'] == 'expiring').toList();
    final dues = members
        .where((m) => ((m['balance_due'] as int?) ?? 0) > 0)
        .toList();
    return {'pending': pending, 'expiring': expiring, 'dues': dues};
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: FutureBuilder<Map<String, dynamic>>(
        future: _loadAlerts(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const SizedBox(
              height: 160,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final pending =
              (snapshot.data!['pending'] as List).cast<Map<String, dynamic>>();
          final expiring =
              (snapshot.data!['expiring'] as List).cast<Map<String, dynamic>>();
          final dues =
              (snapshot.data!['dues'] as List).cast<Map<String, dynamic>>();
          final isEmpty = pending.isEmpty && expiring.isEmpty && dues.isEmpty;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.textMuted.withAlpha(80),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Notifications',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              if (isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      '🎉 All clear! No alerts right now.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      if (pending.isNotEmpty)
                        _alertTile(
                          context,
                          emoji: '⏳',
                          color: AppTheme.pendingContainer,
                          title:
                              '${pending.length} attendance check-in${pending.length == 1 ? '' : 's'} to verify',
                          subtitle: pending
                              .map((p) =>
                                  (p['members'] as Map?)?['name'] ?? 'Member')
                              .take(3)
                              .join(', '),
                          route: AppRoutes.attendanceTrackingScreen,
                        ),
                      if (expiring.isNotEmpty)
                        _alertTile(
                          context,
                          emoji: '⚠️',
                          color: AppTheme.warningContainer,
                          title:
                              '${expiring.length} membership${expiring.length == 1 ? '' : 's'} expiring soon',
                          subtitle: expiring
                              .map((m) => m['name'] as String? ?? '')
                              .take(3)
                              .join(', '),
                          route: AppRoutes.memberListScreen,
                        ),
                      if (dues.isNotEmpty)
                        _alertTile(
                          context,
                          emoji: '💰',
                          color: AppTheme.errorContainer,
                          title:
                              '${dues.length} member${dues.length == 1 ? '' : 's'} with pending fees',
                          subtitle: dues
                              .map((m) => m['name'] as String? ?? '')
                              .take(3)
                              .join(', '),
                          route: AppRoutes.memberListScreen,
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _alertTile(
    BuildContext context, {
    required String emoji,
    required Color color,
    required String title,
    required String subtitle,
    required String route,
  }) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        context.go(route);
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _IconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.surfaceVariantLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: AppTheme.textPrimary),
      ),
    );
  }
}
