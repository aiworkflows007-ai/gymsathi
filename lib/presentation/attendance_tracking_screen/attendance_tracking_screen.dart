import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import './widgets/absent_alert_widget.dart';
import './widgets/attendance_input_widget.dart';
import './widgets/todays_checkins_widget.dart';

class AttendanceTrackingScreen extends StatefulWidget {
  const AttendanceTrackingScreen({super.key});

  @override
  State<AttendanceTrackingScreen> createState() =>
      _AttendanceTrackingScreenState();
}

class _AttendanceTrackingScreenState extends State<AttendanceTrackingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<Map<String, dynamic>> _todayCheckins = [];
  List<Map<String, dynamic>> _absentMembers = [];
  bool _isLoadingCheckins = true;
  bool _isLoadingAbsent = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadTodayCheckins();
    _loadAbsentMembers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTodayCheckins() async {
    setState(() => _isLoadingCheckins = true);
    final data = await SupabaseService.instance.getTodayAttendance();
    if (mounted) {
      final mapped = data.map((a) {
        final member = a['members'] as Map<String, dynamic>? ?? {};
        final timeStr = a['check_in_time'] as String? ?? '';
        return {
          'id': a['member_id'] as String? ?? '',
          'name': member['name'] as String? ?? 'Unknown',
          'phone': member['phone'] as String? ?? '',
          'plan': member['plan'] as String? ?? '',
          'photoUrl': member['photo_url'] as String? ?? '',
          'semanticLabel': member['semantic_label'] as String? ?? '',
          'time': _formatTime(timeStr),
        };
      }).toList();
      setState(() {
        _todayCheckins = mapped;
        _isLoadingCheckins = false;
      });
    }
  }

  Future<void> _loadAbsentMembers() async {
    setState(() => _isLoadingAbsent = true);
    final data = await SupabaseService.instance.getAbsentMembers();
    if (mounted) {
      final mapped = data
          .map(
            (m) => {
              'id': m['id'] as String? ?? '',
              'name': m['name'] as String? ?? '',
              'phone': m['phone'] as String? ?? '',
              'daysAbsent': m['daysAbsent'] as int? ?? 1,
              'status': m['status'] as String? ?? 'active',
              'photoUrl': m['photo_url'] as String? ?? '',
              'semanticLabel': m['semantic_label'] as String? ?? '',
            },
          )
          .toList();
      setState(() {
        _absentMembers = mapped;
        _isLoadingAbsent = false;
      });
    }
  }

  String _formatTime(String timeStr) {
    if (timeStr.isEmpty) return '';
    try {
      final parts = timeStr.split(':');
      final hour = int.parse(parts[0]);
      final minute = parts[1];
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return '$displayHour:$minute $period';
    } catch (_) {
      return timeStr;
    }
  }

  Future<void> _onCheckIn(Map<String, dynamic> member) async {
    final memberId = member['id'] as String? ?? '';
    if (memberId.isEmpty) return;

    final success = await SupabaseService.instance.checkInMember(memberId);
    if (!mounted) return;

    if (success) {
      final now = DateTime.now();
      final hour = now.hour;
      final minute = now.minute.toString().padLeft(2, '0');
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      final timeStr = '$displayHour:$minute $period';

      setState(() {
        _todayCheckins.insert(0, {...member, 'time': timeStr});
        _absentMembers.removeWhere((m) => m['id'] == memberId);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✓ ${member['name']} checked in at $timeStr',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppTheme.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${member['name']} already checked in today',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppTheme.warning,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  String _getTodayDateString() {
    final now = DateTime.now();
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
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
    final dayName = days[now.weekday - 1];
    final monthName = months[now.month - 1];
    return '$dayName, ${now.day} $monthName ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              color: AppTheme.surfaceLight,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Attendance',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.successContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.how_to_reg_rounded,
                              size: 14,
                              color: AppTheme.success,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${_todayCheckins.length} Today',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _getTodayDateString(),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TabBar(
                    controller: _tabController,
                    labelStyle: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    unselectedLabelStyle: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    labelColor: AppTheme.primary,
                    unselectedLabelColor: AppTheme.textSecondary,
                    indicatorColor: AppTheme.primary,
                    indicatorWeight: 2.5,
                    indicatorSize: TabBarIndicatorSize.label,
                    tabs: [
                      const Tab(text: 'Check-in'),
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Absent Alert'),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.errorContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${_absentMembers.length}',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Check-in tab
                  _isLoadingCheckins
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: () async {
                            await _loadTodayCheckins();
                            await _loadAbsentMembers();
                          },
                          color: AppTheme.primary,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: Column(
                              children: [
                                AttendanceInputWidget(onCheckIn: _onCheckIn),
                                TodaysCheckinsWidget(checkins: _todayCheckins),
                                const SizedBox(height: 80),
                              ],
                            ),
                          ),
                        ),
                  // Absent alert tab
                  _isLoadingAbsent
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: _loadAbsentMembers,
                          color: AppTheme.primary,
                          child: AbsentAlertWidget(
                            absentMembers: _absentMembers,
                          ),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
