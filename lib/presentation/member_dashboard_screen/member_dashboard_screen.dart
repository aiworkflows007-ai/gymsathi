import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/workout_engine.dart';
import '../../routes/app_routes.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';

const String _heroImageUrl =
    'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=1200&q=60';

class MemberDashboardScreen extends StatefulWidget {
  const MemberDashboardScreen({super.key});

  @override
  State<MemberDashboardScreen> createState() => _MemberDashboardScreenState();
}

class _MemberDashboardScreenState extends State<MemberDashboardScreen> {
  Map<String, dynamic>? _dashboardData;
  Map<String, dynamic>? _todayData;
  bool _isLoading = true;
  bool _isAnswering = false;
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
    final today = await MemberSessionService.instance.getMemberToday();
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
      _todayData = today;
      _isLoading = false;
    });
  }

  Future<void> _answerPrompt(String response) async {
    setState(() => _isAnswering = true);
    final ok = await MemberSessionService.instance.checkInToday(response);
    if (!mounted) return;
    setState(() => _isAnswering = false);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response == 'yes'
                ? '🔥 Attendance marked! Waiting for gym verification.'
                : 'Rest day noted. Come back stronger tomorrow! 💪',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor:
              response == 'yes' ? AppTheme.success : AppTheme.textSecondary,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      _loadDashboard();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not update attendance. Please try again.',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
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
            expandedHeight: 170,
            pinned: true,
            backgroundColor: AppTheme.primaryDark,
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
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: _heroImageUrl,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) =>
                        Container(color: AppTheme.primaryDark),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryDark.withAlpha(120),
                          AppTheme.primaryDark.withAlpha(235),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  Padding(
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
                            color: AppTheme.brandGold,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Daily Check-in Prompt ──
                _buildCheckInCard(member),
                const SizedBox(height: 20),

                // ── Today's Workout ──
                _buildSectionTitle('Today\'s Workout'),
                const SizedBox(height: 10),
                _buildWorkoutCard(member),
                const SizedBox(height: 20),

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

  // ── Daily check-in prompt card ─────────────────────────────────────────
  Widget _buildCheckInCard(Map<String, dynamic> member) {
    final attendance = _todayData?['attendance'] as Map<String, dynamic>?;
    final timing = (_todayData?['timing'] as String?) ??
        (member['timing'] as String?) ??
        'morning';
    final quote = WorkoutEngine.motivationFor(
      DateTime.now(),
      member['id'] as String? ?? '',
    );
    final sessionLabel =
        timing == 'evening' ? 'evening session' : 'morning session';

    Widget inner;
    if (attendance == null) {
      // Not answered yet → ask the question
      inner = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🔔', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Are you coming to your $sessionLabel today?',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            quote,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: Colors.white.withAlpha(220),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed:
                      _isAnswering ? null : () => _answerPrompt('yes'),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Yes, I\'m coming!'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.brandGold,
                    foregroundColor: AppTheme.primaryDark,
                    textStyle: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isAnswering ? null : () => _answerPrompt('no'),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Not today'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withAlpha(140)),
                    textStyle: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    } else {
      final verified = attendance['verified'] == true;
      final present = attendance['present'] == true;
      final String emoji;
      final String title;
      final String subtitle;
      if (present && verified) {
        emoji = '✅';
        title = 'Attendance confirmed!';
        subtitle = 'Verified by the gym. Keep the streak alive! 🔥';
      } else if (present) {
        emoji = '⏳';
        title = 'Marked — awaiting verification';
        subtitle = 'The gym will confirm when you arrive. See you there!';
      } else {
        emoji = '😴';
        title = 'Rest day noted';
        subtitle = 'Recovery matters too. Tomorrow we go again! 💪';
      }
      inner = Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    color: Colors.white.withAlpha(215),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primary, AppTheme.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withAlpha(80),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: inner,
    );
  }

  // ── Today's workout card ───────────────────────────────────────────────
  Widget _buildWorkoutCard(Map<String, dynamic> member) {
    final ownerPlan = _todayData?['workout_plan'] as Map<String, dynamic>?;
    final goal = (_todayData?['goal'] as String?) ??
        (member['goal'] as String?) ??
        'general_fitness';
    final level = (_todayData?['fitness_level'] as String?) ??
        (member['fitness_level'] as String?) ??
        'beginner';

    final Map<String, dynamic> plan = ownerPlan ??
        WorkoutEngine.autoPlan(goal: goal, level: level, date: DateTime.now());

    final title = plan['title'] as String? ?? 'Workout';
    final focus = plan['focus'] as String? ?? 'full_body';
    final note = plan['note'] as String? ?? '';
    final imageUrl =
        plan['image_url'] as String? ?? WorkoutEngine.imageFor(focus);
    final isCoachPlan = plan['source'] == 'owner';
    final exercises = (plan['exercises'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.textPrimary.withAlpha(12),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Workout image banner
          SizedBox(
            height: 140,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) =>
                      Container(color: AppTheme.surfaceVariantLight),
                  errorWidget: (_, __, ___) =>
                      Container(color: AppTheme.primaryDark),
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.black.withAlpha(170),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  bottom: 12,
                  right: 14,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isCoachPlan
                              ? AppTheme.brandGold
                              : Colors.white.withAlpha(50),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isCoachPlan ? '👑 Coach\'s Plan' : '⚡ Auto Plan',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isCoachPlan
                                ? AppTheme.primaryDark
                                : Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...exercises.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.fitness_center_rounded,
                            size: 16,
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e['name'] as String? ?? '',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              Text(
                                e['detail'] as String? ?? '',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.warningContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Text('💡', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            note,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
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
