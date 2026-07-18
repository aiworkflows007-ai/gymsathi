import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../routes/app_routes.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loading_skeleton_widget.dart';
import './widgets/collection_chart_widget.dart';
import './widgets/dashboard_app_bar_widget.dart';
import './widgets/expiring_members_widget.dart';
import './widgets/kpi_grid_widget.dart';

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  bool _isLoading = true;
  String? _error;

  Map<String, dynamic> _gymData = {
    'name': 'My Gym',
    'ownerName': 'Owner',
    'logoInitials': 'GS',
  };

  Map<String, dynamic> _kpiData = {
    'totalMembers': 0,
    'activeMembers': 0,
    'expiringThisWeek': 0,
    'expiredMembers': 0,
    'pendingFees': 0,
    'todayCheckins': 0,
  };

  List<Map<String, double>> _collectionData = [];
  List<Map<String, dynamic>> _expiringMembers = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        SupabaseService.instance.getGymProfile(),
        SupabaseService.instance.getDashboardKpis(),
        SupabaseService.instance.getMonthlyCollectionData(),
        SupabaseService.instance.getMembers(),
      ]);

      final gymProfile = results[0] as Map<String, dynamic>?;
      final kpis = results[1] as Map<String, dynamic>;
      final collection = results[2] as List<Map<String, double>>;
      final members = results[3] as List<Map<String, dynamic>>;

      // Expiring members (status == expiring)
      final expiring = members
          .where((m) => m['status'] == 'expiring')
          .take(5)
          .map((m) {
            final expiryDate = m['expiry_date'] as String? ?? '';
            final expiry = DateTime.tryParse(expiryDate);
            final daysLeft = expiry != null
                ? expiry.difference(DateTime.now()).inDays
                : 0;
            return {
              'id': m['id'],
              'name': m['name'],
              'phone': m['phone'],
              'plan': m['plan'],
              'expiryDate': expiryDate,
              'daysLeft': daysLeft,
              'status': m['status'],
              'photoUrl': m['photo_url'] ?? '',
              'semanticLabel': m['semantic_label'] ?? '',
            };
          })
          .toList();

      if (mounted) {
        setState(() {
          if (gymProfile != null) {
            _gymData = {
              'name': gymProfile['gym_name'] ?? 'My Gym',
              'ownerName': gymProfile['owner_name'] ?? 'Owner',
              'logoInitials': gymProfile['logo_initials'] ?? 'GS',
            };
          }
          _kpiData = kpis;
          _collectionData = collection.isNotEmpty
              ? collection
              : [
                  {'month': 1.0, 'amount': 0},
                  {'month': 2.0, 'amount': 0},
                ];
          _expiringMembers = expiring;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load dashboard data';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width >= 600;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: _isLoading
            ? const DashboardSkeletonWidget()
            : _error != null
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: AppTheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: GoogleFonts.plusJakartaSans(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadData,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadData,
                color: AppTheme.primary,
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: DashboardAppBarWidget(gymData: _gymData),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isTablet ? 24 : 16,
                        vertical: 16,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          KpiGridWidget(kpiData: _kpiData, isTablet: isTablet),
                          const SizedBox(height: 20),
                          CollectionChartWidget(
                            collectionData: _collectionData,
                          ),
                          const SizedBox(height: 20),
                          ExpiringMembersWidget(members: _expiringMembers),
                          const SizedBox(height: 80),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.memberListScreen),
        icon: const Icon(Icons.person_add_rounded),
        label: Text(
          'Add Member',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
    );
  }
}
