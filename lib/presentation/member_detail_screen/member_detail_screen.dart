import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import './widgets/member_attendance_tab_widget.dart';
import './widgets/member_header_card_widget.dart';
import './widgets/member_overview_tab_widget.dart';
import './widgets/member_payments_tab_widget.dart';
import './widgets/set_workout_sheet.dart';

class MemberDetailScreen extends StatefulWidget {
  final Map<String, dynamic>? memberData;

  const MemberDetailScreen({this.memberData, super.key});

  @override
  State<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState extends State<MemberDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Map<String, dynamic> _member;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _member = _normalizeData(widget.memberData ?? {});
    if (widget.memberData != null && widget.memberData!.containsKey('id')) {
      _refreshMember();
    }
  }

  Map<String, dynamic> _normalizeData(Map<String, dynamic> raw) {
    // Accept both camelCase (from list screen) and snake_case (from Supabase)
    final expiryStr = (raw['expiryDate'] ?? raw['expiry_date'] ?? '') as String;
    final expiry = DateTime.tryParse(expiryStr);
    final daysLeft = expiry != null
        ? expiry.difference(DateTime.now()).inDays
        : 0;
    return {
      'id': raw['id'] ?? '',
      'name': raw['name'] ?? '',
      'phone': raw['phone'] ?? '',
      'plan': raw['plan'] ?? 'Monthly',
      'planPrice': raw['planPrice'] ?? raw['plan_price'] ?? 0,
      'joinDate': raw['joinDate'] ?? raw['join_date'] ?? '',
      'expiryDate': expiryStr,
      'status': raw['status'] ?? 'active',
      'balanceDue': raw['balanceDue'] ?? raw['balance_due'] ?? 0,
      'photoUrl': raw['photoUrl'] ?? raw['photo_url'] ?? '',
      'semanticLabel': raw['semanticLabel'] ?? raw['semantic_label'] ?? '',
      'daysLeft': raw['daysLeft'] ?? daysLeft,
      'notes': raw['notes'] ?? '',
    };
  }

  Future<void> _refreshMember() async {
    final id = _member['id'] as String;
    if (id.isEmpty) return;
    setState(() => _isLoading = true);
    final fresh = await SupabaseService.instance.getMemberById(id);
    if (fresh != null && mounted) {
      setState(() {
        _member = _normalizeData(fresh);
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width >= 600;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Custom AppBar
            Container(
              color: AppTheme.surfaceLight,
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.surfaceVariantLight,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Member Profile',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  _ActionIconButton(
                    icon: Icons.fitness_center_rounded,
                    color: AppTheme.primary,
                    bgColor: AppTheme.primaryContainer,
                    onTap: () => SetWorkoutSheet.show(
                      context,
                      memberId: _member['id'] as String,
                      memberName: _member['name'] as String,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _ActionIconButton(
                    icon: Icons.refresh_rounded,
                    color: AppTheme.textSecondary,
                    bgColor: AppTheme.surfaceVariantLight,
                    onTap: _refreshMember,
                  ),
                ],
              ),
            ),
            // Header card
            _isLoading
                ? const LinearProgressIndicator(minHeight: 2)
                : const SizedBox(height: 2),
            MemberHeaderCardWidget(member: _member),
            // Tabs
            Container(
              color: AppTheme.surfaceLight,
              child: TabBar(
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
                tabs: const [
                  Tab(text: 'Overview'),
                  Tab(text: 'Payments'),
                  Tab(text: 'Attendance'),
                ],
              ),
            ),
            // Tab content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  MemberOverviewTabWidget(member: _member),
                  MemberPaymentsTabWidget(
                    member: _member,
                    onPaymentRecorded: _refreshMember,
                  ),
                  MemberAttendanceTabWidget(member: _member),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _ActionIconButton({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}
