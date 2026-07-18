import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../services/supabase_service.dart';
import '../../../theme/app_theme.dart';

class MemberAttendanceTabWidget extends StatefulWidget {
  final Map<String, dynamic> member;

  const MemberAttendanceTabWidget({required this.member, super.key});

  @override
  State<MemberAttendanceTabWidget> createState() =>
      _MemberAttendanceTabWidgetState();
}

class _MemberAttendanceTabWidgetState extends State<MemberAttendanceTabWidget> {
  List<Map<String, dynamic>> _records = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAttendance();
  }

  Future<void> _loadAttendance() async {
    setState(() => _isLoading = true);
    final memberId = widget.member['id'] as String? ?? '';
    if (memberId.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }
    final data = await SupabaseService.instance.getAttendanceForMember(
      memberId,
    );
    if (mounted) {
      setState(() {
        _records = data;
        _isLoading = false;
      });
    }
  }

  String _formatTime(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return '—';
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final presentCount = _records.where((a) => a['present'] == true).length;
    final totalDays = _records.length;
    final attendanceRate = totalDays > 0
        ? (presentCount / totalDays * 100).round()
        : 0;

    // Calculate streak
    int streak = 0;
    for (final r in _records) {
      if (r['present'] == true) {
        streak++;
      } else {
        break;
      }
    }

    // Last seen
    final lastSeen = _records.isNotEmpty && _records.first['present'] == true
        ? _formatTime(_records.first['check_in_time'] as String?)
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Attendance summary
          Container(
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
            child: Row(
              children: [
                Expanded(
                  child: _AttendanceStat(
                    value: '$presentCount',
                    label: 'Days Present',
                    color: AppTheme.success,
                  ),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: AppTheme.surfaceVariantLight,
                ),
                Expanded(
                  child: _AttendanceStat(
                    value: '${totalDays - presentCount}',
                    label: 'Days Absent',
                    color: AppTheme.error,
                  ),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: AppTheme.surfaceVariantLight,
                ),
                Expanded(
                  child: _AttendanceStat(
                    value: '$attendanceRate%',
                    label: 'Rate',
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (streak > 0)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.successContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: AppTheme.warning,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$streak-day current streak',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.success,
                        ),
                      ),
                      if (lastSeen != null)
                        Text(
                          'Last seen: Today $lastSeen',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: AppTheme.success.withAlpha(179),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          Text(
            'Recent Check-ins',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (_records.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariantLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  'No attendance records yet',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            )
          else
            ..._records.map(
              (a) => _AttendanceRow(record: a, formatTime: _formatTime),
            ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

class _AttendanceStat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _AttendanceStat({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            color: AppTheme.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _AttendanceRow extends StatelessWidget {
  final Map<String, dynamic> record;
  final String Function(String?) formatTime;

  const _AttendanceRow({required this.record, required this.formatTime});

  @override
  Widget build(BuildContext context) {
    final isPresent = record['present'] as bool? ?? false;
    final date = record['check_in_date'] as String? ?? '';
    final time = formatTime(record['check_in_time'] as String?);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPresent
              ? AppTheme.success.withAlpha(51)
              : AppTheme.error.withAlpha(38),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isPresent ? AppTheme.success : AppTheme.error,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              date,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Text(
            isPresent ? time : 'Absent',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: isPresent ? AppTheme.textSecondary : AppTheme.error,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            isPresent ? Icons.check_circle_rounded : Icons.cancel_rounded,
            size: 16,
            color: isPresent ? AppTheme.success : AppTheme.error,
          ),
        ],
      ),
    );
  }
}
