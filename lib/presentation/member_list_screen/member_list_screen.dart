import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../routes/app_routes.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state_widget.dart';
import './widgets/member_filter_chips_widget.dart';
import './widgets/member_list_item_widget.dart';
import './widgets/member_search_bar_widget.dart';

class MemberListScreen extends StatefulWidget {
  const MemberListScreen({super.key});

  @override
  State<MemberListScreen> createState() => _MemberListScreenState();
}

class _MemberListScreenState extends State<MemberListScreen> {
  String _searchQuery = '';
  String _activeFilter = 'All';
  bool _isLoading = true;
  String? _error;

  List<Map<String, dynamic>> _members = [];

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final raw = await SupabaseService.instance.getMembers();
      final now = DateTime.now();
      final mapped = raw.map((m) {
        final expiryStr = m['expiry_date'] as String? ?? '';
        final expiry = DateTime.tryParse(expiryStr);
        final daysLeft = expiry != null ? expiry.difference(now).inDays : 0;
        return {
          'id': m['id'] as String,
          'name': m['name'] as String,
          'phone': m['phone'] as String,
          'plan': m['plan'] as String,
          'planPrice': m['plan_price'] as int? ?? 0,
          'joinDate': m['join_date'] as String? ?? '',
          'expiryDate': expiryStr,
          'status': m['status'] as String,
          'balanceDue': m['balance_due'] as int? ?? 0,
          'photoUrl': m['photo_url'] as String? ?? '',
          'semanticLabel': m['semantic_label'] as String? ?? '',
          'daysLeft': daysLeft,
          'notes': m['notes'] as String? ?? '',
        };
      }).toList();

      if (mounted) {
        setState(() {
          _members = mapped;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load members';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openAddMember() async {
    final result = await context.push(AppRoutes.memberFormScreen);
    if (result == true) _loadMembers();
  }

  List<Map<String, dynamic>> get _filteredMembers {
    return _members.where((m) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          (m['name'] as String).toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ) ||
          (m['phone'] as String).contains(_searchQuery);

      bool matchesFilter = true;
      switch (_activeFilter) {
        case 'Active':
          matchesFilter = m['status'] == 'active';
          break;
        case 'Expiring':
          matchesFilter = m['status'] == 'expiring';
          break;
        case 'Expired':
          matchesFilter = m['status'] == 'expired';
          break;
        case 'Pending Fees':
          matchesFilter = (m['balanceDue'] as int) > 0;
          break;
      }
      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width >= 600;
    final filtered = _filteredMembers;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Fixed header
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
                        'Members',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_members.length} Total',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  MemberSearchBarWidget(
                    onChanged: (q) => setState(() => _searchQuery = q),
                  ),
                  const SizedBox(height: 10),
                  MemberFilterChipsWidget(
                    activeFilter: _activeFilter,
                    onFilterChanged: (f) => setState(() => _activeFilter = f),
                    counts: {
                      'All': _members.length,
                      'Active': _members
                          .where((m) => m['status'] == 'active')
                          .length,
                      'Expiring': _members
                          .where((m) => m['status'] == 'expiring')
                          .length,
                      'Expired': _members
                          .where((m) => m['status'] == 'expired')
                          .length,
                      'Pending Fees': _members
                          .where((m) => (m['balanceDue'] as int) > 0)
                          .length,
                    },
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
            // Scrollable list
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 40,
                            color: AppTheme.error,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: GoogleFonts.plusJakartaSans(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _loadMembers,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : filtered.isEmpty
                  ? EmptyStateWidget(
                      icon: Icons.people_outline_rounded,
                      title: 'No Members Found',
                      subtitle: _searchQuery.isNotEmpty
                          ? 'No members match "$_searchQuery".'
                          : 'No members in this category yet.',
                      actionLabel: 'Add Member',
                      onAction: _openAddMember,
                    )
                  : RefreshIndicator(
                      onRefresh: _loadMembers,
                      color: AppTheme.primary,
                      child: isTablet
                          ? GridView.builder(
                              padding: const EdgeInsets.all(16),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: 2.8,
                                  ),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) =>
                                  MemberListItemWidget(
                                    member: filtered[index],
                                    onTap: () => context.push(
                                      AppRoutes.memberDetailScreen,
                                      extra: filtered[index],
                                    ),
                                    animationDelay: Duration(
                                      milliseconds: index * 40,
                                    ),
                                  ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                12,
                                16,
                                80,
                              ),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) =>
                                  MemberListItemWidget(
                                    member: filtered[index],
                                    onTap: () => context.push(
                                      AppRoutes.memberDetailScreen,
                                      extra: filtered[index],
                                    ),
                                    animationDelay: Duration(
                                      milliseconds: index * 40,
                                    ),
                                  ),
                            ),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddMember,
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_rounded),
        label: Text(
          'Add Member',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
