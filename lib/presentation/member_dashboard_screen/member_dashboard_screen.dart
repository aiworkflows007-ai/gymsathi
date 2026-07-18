import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../routes/app_routes.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';

class MemberDashboardScreen extends StatefulWidget {
  const MemberDashboardScreen({super.key});

  @override
  State<MemberDashboardScreen> createState() => _MemberDashboardScreenState();
}

class _MemberDashboardScreenState extends State<MemberDashboardScreen> {
  Map<String, dynamic>? _dashboardData;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    final member = MemberSessionService.instance.currentMember;
    if (member == null) {
      if (mounted) context.go(AppRoutes.memberLoginScreen);
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    final memberId = member['id'] as String?;
    if (memberId == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Member session invalid.';
      });
      return;
    }
    final data = await MemberSessionService.instance.getMemberDashboard(
      memberId,
    );
    if (!mounted) return;
    if (data == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load dashboard. Please try again.';
      });
      return;
    }
    setState(() {
      _dashboardData = data;
      _isLoading = false;
    });
  }

  void _logout() {
    MemberSessionService.instance.clearMember();
    context.go(AppRoutes.memberLoginScreen);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage.isNotEmpty
            ? _buildError()
            : _buildContent(),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
            const SizedBox(height: 16),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadDashboard,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    final data = _dashboardData!;
    final member = data['member'] as Map<String, dynamic>;
    final gym = data['gym'] as Map<String, dynamic>?;
    final payments =
        (data['payments'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final attendance =
        (data['attendance'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final streak = (data['streak'] as num?)?.toInt() ?? 0;

    final memberName = member['name'] as String? ?? 'Member';
    final plan = member['plan'] as String? ?? 'Monthly';
    final expiryStr = member['expiry_date'] as String?;
    final status = member['status'] as String? ?? 'active';
    final balanceDue = (member['balance_due'] as num?)?.toInt() ?? 0;
    final gymName = gym?['gym_name'] as String? ?? 'Your Gym';
    final gymPhone = gym?['phone'] as String? ?? '';

    DateTime? expiryDate;
    if (expiryStr != null) expiryDate = DateTime.tryParse(expiryStr);
    final daysLeft = expiryDate?.difference(DateTime.now()).inDays;

    return RefreshIndicator(
      onRefresh: _loadDashboard,
      color: AppTheme.success,
      child: CustomScrollView(
        slivers: [
          // App bar
          SliverAppBar(
            expandedHeight: 140,
            pinned: true,
            backgroundColor: AppTheme.success,
            foregroundColor: Colors.white,
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.logout_rounded),
                tooltip: 'Logout',
                onPressed: _logout,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.success, const Color(0xFF1A7A55)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Hello, ${memberName.split(' ').first} 👋',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      gymName,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: Colors.white.withAlpha(200),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Membership Status Card ──
                _buildSectionTitle('Membership'),
                const SizedBox(height: 10),
                _buildMembershipCard(
                  plan: plan,
                  status: status,
                  expiryDate: expiryDate,
                  daysLeft: daysLeft,
                  balanceDue: balanceDue,
                ),
                const SizedBox(height: 20),

                // ── Attendance Streak ──
                _buildSectionTitle('Attendance Streak'),
                const SizedBox(height: 10),
                _buildStreakCard(streak, attendance),
                const SizedBox(height: 20),

                // ── Payment History ──
                _buildSectionTitle('Payment History'),
                const SizedBox(height: 10),
                payments.isEmpty
                    ? _buildEmptyCard('No payments recorded yet.')
                    : Column(
                        children: payments
                            .take(10)
                            .map((p) => _buildPaymentTile(p))
                            .toList(),
                      ),
                const SizedBox(height: 20),

                // ── Gym Contact ──
                _buildSectionTitle('Gym Contact'),
                const SizedBox(height: 10),
                _buildGymContactCard(gym),
                const SizedBox(height: 32),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppTheme.textPrimary,
      ),
    );
  }

  Widget _buildMembershipCard({
    required String plan,
    required String status,
    required DateTime? expiryDate,
    required int? daysLeft,
    required int balanceDue,
  }) {
    Color statusColor;
    Color statusBg;
    String statusLabel;
    IconData statusIcon;

    switch (status) {
      case 'active':
        statusColor = AppTheme.success;
        statusBg = AppTheme.successContainer;
        statusLabel = 'Active';
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'expiring':
        statusColor = AppTheme.warning;
        statusBg = AppTheme.warningContainer;
        statusLabel = 'Expiring Soon';
        statusIcon = Icons.warning_rounded;
        break;
      default:
        statusColor = AppTheme.error;
        statusBg = AppTheme.errorContainer;
        statusLabel = 'Expired';
        statusIcon = Icons.cancel_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.textPrimary.withAlpha(10),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      expiryDate != null
                          ? 'Expires: ${_formatDate(expiryDate)}'
                          : 'No expiry date',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, color: statusColor, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (daysLeft != null) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 16,
                  color: daysLeft <= 7
                      ? AppTheme.warning
                      : AppTheme.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  daysLeft > 0
                      ? '$daysLeft days remaining'
                      : daysLeft == 0
                      ? 'Expires today!'
                      : '${daysLeft.abs()} days overdue',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: daysLeft <= 0
                        ? AppTheme.error
                        : daysLeft <= 7
                        ? AppTheme.warning
                        : AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ],
          if (balanceDue > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.errorContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_rounded,
                    size: 16,
                    color: AppTheme.error,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Balance Due: ₹$balanceDue',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStreakCard(int streak, List<Map<String, dynamic>> attendance) {
    final totalDays = attendance.length;
    // Build last 14 days attendance map
    final attendedDates = <String>{};
    for (final a in attendance) {
      final d = a['check_in_date'] as String?;
      if (d != null) attendedDates.add(d);
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.textPrimary.withAlpha(10),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [const Color(0xFFFF6B35), const Color(0xFFFF8C42)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [Text('🔥', style: const TextStyle(fontSize: 20))],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$streak Day${streak == 1 ? '' : 's'} Streak',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '$totalDays total sessions attended',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Last 14 days grid
          _buildAttendanceGrid(attendedDates),
        ],
      ),
    );
  }

  Widget _buildAttendanceGrid(Set<String> attendedDates) {
    final today = DateTime.now();
    final days = List.generate(14, (i) {
      return today.subtract(Duration(days: 13 - i));
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Last 14 days',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: days.map((day) {
            final dateStr = day.toIso8601String().substring(0, 10);
            final attended = attendedDates.contains(dateStr);
            final isToday = dateStr == today.toIso8601String().substring(0, 10);
            return Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                height: 32,
                decoration: BoxDecoration(
                  color: attended
                      ? AppTheme.success
                      : isToday
                      ? AppTheme.backgroundLight
                      : AppTheme.surfaceVariantLight,
                  borderRadius: BorderRadius.circular(6),
                  border: isToday
                      ? Border.all(
                          color: AppTheme.success.withAlpha(100),
                          width: 1.5,
                        )
                      : null,
                ),
                child: attended
                    ? const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 14,
                      )
                    : null,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: days.map((day) {
            return Expanded(
              child: Text(
                _dayLabel(day),
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 9,
                  color: AppTheme.textMuted,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPaymentTile(Map<String, dynamic> payment) {
    final amount = (payment['amount'] as num?)?.toInt() ?? 0;
    final mode = payment['mode'] as String? ?? 'cash';
    final note = payment['note'] as String? ?? '';
    final createdAt = payment['created_at'] as String?;
    DateTime? date;
    if (createdAt != null) date = DateTime.tryParse(createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppTheme.textPrimary.withAlpha(8),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.successContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_modeIcon(mode), color: AppTheme.success, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '₹$amount',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  note.isNotEmpty ? note : _modeLabel(mode),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (date != null)
            Text(
              _formatDate(date),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: AppTheme.textMuted,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGymContactCard(Map<String, dynamic>? gym) {
    if (gym == null) return _buildEmptyCard('Gym contact not available.');

    final gymName = gym['gym_name'] as String? ?? 'Your Gym';
    final ownerName = gym['owner_name'] as String? ?? '';
    final phone = gym['phone'] as String? ?? '';
    final logoInitials = gym['logo_initials'] as String? ?? 'GS';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.textPrimary.withAlpha(10),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primary, AppTheme.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                logoInitials,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gymName,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                if (ownerName.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    ownerName,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.phone_rounded,
                        size: 14,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        phone,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard(String message) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Text(
          message,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: AppTheme.textMuted,
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _dayLabel(DateTime day) {
    const labels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    return labels[day.weekday % 7];
  }

  IconData _modeIcon(String mode) {
    switch (mode) {
      case 'upi':
        return Icons.qr_code_rounded;
      case 'card':
        return Icons.credit_card_rounded;
      case 'bank_transfer':
        return Icons.account_balance_rounded;
      default:
        return Icons.payments_rounded;
    }
  }

  String _modeLabel(String mode) {
    switch (mode) {
      case 'upi':
        return 'UPI Payment';
      case 'card':
        return 'Card Payment';
      case 'bank_transfer':
        return 'Bank Transfer';
      default:
        return 'Cash Payment';
    }
  }
}
