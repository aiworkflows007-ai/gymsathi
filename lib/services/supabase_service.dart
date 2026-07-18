import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static SupabaseService? _instance;
  static SupabaseService get instance => _instance ??= SupabaseService._();

  SupabaseService._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static Future<void> initialize() async {
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      throw Exception(
        'SUPABASE_URL and SUPABASE_ANON_KEY must be defined using --dart-define.',
      );
    }
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }

  SupabaseClient get client => Supabase.instance.client;

  // ─── Auth ────────────────────────────────────────────────────────────────

  User? get currentUser => client.auth.currentUser;
  String? get currentUserId => client.auth.currentUser?.id;

  Future<AuthResponse> signInWithEmail(String email, String password) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange;

  // ─── Gym Profile ─────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> getGymProfile() async {
    final uid = currentUserId;
    if (uid == null) return null;
    try {
      final response = await client
          .from('gym_profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();
      return response;
    } catch (_) {
      return null;
    }
  }

  Future<void> upsertGymProfile(Map<String, dynamic> data) async {
    final uid = currentUserId;
    if (uid == null) return;
    await client.from('gym_profiles').upsert({...data, 'id': uid});
  }

  // ─── Members ─────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getMembers() async {
    final uid = currentUserId;
    if (uid == null) return [];
    try {
      final response = await client
          .from('members')
          .select()
          .eq('gym_id', uid)
          .order('name', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>?> getMemberById(String memberId) async {
    try {
      final response = await client
          .from('members')
          .select()
          .eq('id', memberId)
          .maybeSingle();
      return response;
    } catch (_) {
      return null;
    }
  }

  /// Training-profile columns added by the workout/attendance migration.
  /// Stripped as a fallback so member registration still works on databases
  /// where that migration hasn't been applied yet.
  static const List<String> _trainingColumns = [
    'timing',
    'goal',
    'fitness_level',
    'plan_mode',
  ];

  Future<Map<String, dynamic>?> insertMember(Map<String, dynamic> data) async {
    final uid = currentUserId;
    if (uid == null) return null;
    try {
      final response = await client
          .from('members')
          .insert({...data, 'gym_id': uid})
          .select()
          .single();
      return response;
    } catch (_) {
      try {
        final basic = {...data, 'gym_id': uid}
          ..removeWhere((k, _) => _trainingColumns.contains(k));
        final response = await client
            .from('members')
            .insert(basic)
            .select()
            .single();
        return response;
      } catch (_) {
        return null;
      }
    }
  }

  Future<void> updateMember(String memberId, Map<String, dynamic> data) async {
    try {
      await client.from('members').update(data).eq('id', memberId);
    } catch (_) {
      final basic = {...data}
        ..removeWhere((k, _) => _trainingColumns.contains(k));
      await client.from('members').update(basic).eq('id', memberId);
    }
  }

  Future<void> deleteMember(String memberId) async {
    await client.from('members').delete().eq('id', memberId);
  }

  // ─── Payments ────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getPaymentsForMember(
    String memberId,
  ) async {
    try {
      final response = await client
          .from('payments')
          .select()
          .eq('member_id', memberId)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAllPayments() async {
    final uid = currentUserId;
    if (uid == null) return [];
    try {
      final response = await client
          .from('payments')
          .select()
          .eq('gym_id', uid)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>?> recordPayment({
    required String memberId,
    required int amount,
    required String mode,
    required String note,
    required int balanceDueAfter,
  }) async {
    final uid = currentUserId;
    if (uid == null) return null;
    try {
      final response = await client
          .from('payments')
          .insert({
            'member_id': memberId,
            'gym_id': uid,
            'amount': amount,
            'mode': mode,
            'note': note,
            'balance_due_after': balanceDueAfter,
          })
          .select()
          .single();
      // Update member balance_due
      await client
          .from('members')
          .update({'balance_due': balanceDueAfter})
          .eq('id', memberId);
      return response;
    } catch (_) {
      return null;
    }
  }

  // ─── Attendance ──────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getTodayAttendance() async {
    final uid = currentUserId;
    if (uid == null) return [];
    final today = DateTime.now().toIso8601String().substring(0, 10);
    try {
      final response = await client
          .from('attendance')
          .select('*, members(name, phone, plan, photo_url, semantic_label)')
          .eq('gym_id', uid)
          .eq('check_in_date', today)
          .eq('present', true)
          .eq('verified', true)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (_) {
      // Fallback for databases where the verification migration isn't applied yet
      try {
        final response = await client
            .from('attendance')
            .select('*, members(name, phone, plan, photo_url, semantic_label)')
            .eq('gym_id', uid)
            .eq('check_in_date', today)
            .eq('present', true)
            .order('created_at', ascending: false);
        return List<Map<String, dynamic>>.from(response);
      } catch (_) {
        return [];
      }
    }
  }

  Future<List<Map<String, dynamic>>> getAttendanceForMember(
    String memberId,
  ) async {
    try {
      final response = await client
          .from('attendance')
          .select()
          .eq('member_id', memberId)
          .order('check_in_date', ascending: false)
          .limit(30);
      return List<Map<String, dynamic>>.from(response);
    } catch (_) {
      return [];
    }
  }

  Future<bool> checkInMember(String memberId) async {
    final uid = currentUserId;
    if (uid == null) return false;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    final timeStr = '$hour:$minute:00';
    try {
      await client.from('attendance').upsert({
        'member_id': memberId,
        'gym_id': uid,
        'check_in_date': today,
        'check_in_time': timeStr,
        'present': true,
        'source': 'owner',
        'verified': true,
      }, onConflict: 'member_id,check_in_date');
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Self-marked check-ins awaiting owner verification (today).
  Future<List<Map<String, dynamic>>> getPendingAttendance() async {
    final uid = currentUserId;
    if (uid == null) return [];
    final today = DateTime.now().toIso8601String().substring(0, 10);
    try {
      final response = await client
          .from('attendance')
          .select('*, members(name, phone, plan, photo_url, semantic_label)')
          .eq('gym_id', uid)
          .eq('check_in_date', today)
          .eq('verified', false)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (_) {
      return [];
    }
  }

  /// Owner finalizes a self-marked record: approve keeps the member's answer,
  /// reject flips them to absent. Either way the row becomes verified.
  Future<bool> verifyAttendance(String attendanceId, {required bool approve}) async {
    try {
      await client
          .from('attendance')
          .update({'verified': true, if (!approve) 'present': false})
          .eq('id', attendanceId);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ─── Workout Plans (owner) ───────────────────────────────────────────────

  Future<Map<String, dynamic>?> getWorkoutPlan(
    String memberId,
    DateTime date,
  ) async {
    try {
      final response = await client
          .from('workout_plans')
          .select()
          .eq('member_id', memberId)
          .eq('plan_date', date.toIso8601String().substring(0, 10))
          .maybeSingle();
      return response;
    } catch (_) {
      return null;
    }
  }

  Future<bool> setWorkoutPlan({
    required String memberId,
    required DateTime date,
    required String title,
    required String focus,
    required List<Map<String, String>> exercises,
    String? imageUrl,
    String note = '',
  }) async {
    final uid = currentUserId;
    if (uid == null) return false;
    try {
      await client.from('workout_plans').upsert({
        'gym_id': uid,
        'member_id': memberId,
        'plan_date': date.toIso8601String().substring(0, 10),
        'title': title,
        'focus': focus,
        'exercises': exercises,
        'image_url': imageUrl,
        'note': note,
        'source': 'owner',
      }, onConflict: 'member_id,plan_date');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> clearWorkoutPlan(String memberId, DateTime date) async {
    try {
      await client
          .from('workout_plans')
          .delete()
          .eq('member_id', memberId)
          .eq('plan_date', date.toIso8601String().substring(0, 10));
      return true;
    } catch (_) {
      return false;
    }
  }

  // ─── Dashboard KPIs ──────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getDashboardKpis() async {
    final uid = currentUserId;
    if (uid == null) {
      return {
        'totalMembers': 0,
        'activeMembers': 0,
        'expiringThisWeek': 0,
        'expiredMembers': 0,
        'pendingFees': 0,
        'todayCheckins': 0,
      };
    }
    try {
      final members = await getMembers();
      final today = DateTime.now();
      final weekLater = today.add(const Duration(days: 7));

      int totalMembers = members.length;
      int activeMembers = 0;
      int expiringThisWeek = 0;
      int expiredMembers = 0;
      int pendingFees = 0;

      for (final m in members) {
        final status = m['status'] as String;
        final balanceDue = (m['balance_due'] as int?) ?? 0;
        final expiryStr = m['expiry_date'] as String?;

        if (status == 'active') activeMembers++;
        if (status == 'expired') expiredMembers++;
        if (status == 'expiring') expiringThisWeek++;
        pendingFees += balanceDue;

        // Also count active members expiring within 7 days
        if (expiryStr != null && status == 'active') {
          final expiry = DateTime.tryParse(expiryStr);
          if (expiry != null &&
              expiry.isAfter(today) &&
              expiry.isBefore(weekLater)) {
            expiringThisWeek++;
          }
        }
      }

      final todayStr = today.toIso8601String().substring(0, 10);
      final todayAttendance = await client
          .from('attendance')
          .select('id')
          .eq('gym_id', uid)
          .eq('check_in_date', todayStr)
          .eq('present', true);
      final todayCheckins = todayAttendance.length;

      return {
        'totalMembers': totalMembers,
        'activeMembers': activeMembers,
        'expiringThisWeek': expiringThisWeek,
        'expiredMembers': expiredMembers,
        'pendingFees': pendingFees,
        'todayCheckins': todayCheckins,
      };
    } catch (_) {
      return {
        'totalMembers': 0,
        'activeMembers': 0,
        'expiringThisWeek': 0,
        'expiredMembers': 0,
        'pendingFees': 0,
        'todayCheckins': 0,
      };
    }
  }

  Future<List<Map<String, double>>> getMonthlyCollectionData() async {
    final uid = currentUserId;
    if (uid == null) return [];
    try {
      final now = DateTime.now();
      final sixMonthsAgo = DateTime(now.year, now.month - 5, 1);
      final response = await client
          .from('payments')
          .select('amount, created_at')
          .eq('gym_id', uid)
          .gte('created_at', sixMonthsAgo.toIso8601String());

      final Map<int, double> monthlyTotals = {};
      for (final p in response) {
        final date = DateTime.parse(p['created_at'] as String);
        final monthKey = date.month;
        monthlyTotals[monthKey] =
            (monthlyTotals[monthKey] ?? 0) + (p['amount'] as int).toDouble();
      }

      final result = <Map<String, double>>[];
      for (int i = 5; i >= 0; i--) {
        final month = DateTime(now.year, now.month - i, 1);
        result.add({
          'month': month.month.toDouble(),
          'amount': monthlyTotals[month.month] ?? 0,
        });
      }
      return result;
    } catch (_) {
      return [];
    }
  }

  // ─── Absent Members ──────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAbsentMembers() async {
    final uid = currentUserId;
    if (uid == null) return [];
    try {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      // Get members who haven't checked in today and are active/expiring
      final allMembers = await client
          .from('members')
          .select()
          .eq('gym_id', uid)
          .inFilter('status', ['active', 'expiring', 'expired']);

      final todayCheckins = await client
          .from('attendance')
          .select('member_id')
          .eq('gym_id', uid)
          .eq('check_in_date', today)
          .eq('present', true);

      final checkedInIds = Set<String>.from(
        todayCheckins.map((a) => a['member_id'] as String),
      );

      final absentMembers = allMembers
          .where((m) => !checkedInIds.contains(m['id'] as String))
          .toList();

      // Calculate days absent (days since last check-in)
      final result = <Map<String, dynamic>>[];
      for (final m in absentMembers) {
        final lastAttendance = await client
            .from('attendance')
            .select('check_in_date')
            .eq('member_id', m['id'] as String)
            .eq('present', true)
            .order('check_in_date', ascending: false)
            .limit(1);

        int daysAbsent = 1;
        if (lastAttendance.isNotEmpty) {
          final lastDate = DateTime.tryParse(
            lastAttendance[0]['check_in_date'] as String,
          );
          if (lastDate != null) {
            daysAbsent = DateTime.now().difference(lastDate).inDays;
          }
        }
        result.add({...m, 'daysAbsent': daysAbsent});
      }
      return result;
    } catch (_) {
      return [];
    }
  }
}

// ─── Member Self-Service ─────────────────────────────────────────────────────

class MemberSessionService {
  static MemberSessionService? _instance;
  static MemberSessionService get instance =>
      _instance ??= MemberSessionService._();
  MemberSessionService._();

  Map<String, dynamic>? _currentMember;
  String? _pin;
  Map<String, dynamic>? get currentMember => _currentMember;
  bool get isLoggedIn => _currentMember != null;

  void setMember(Map<String, dynamic> member) {
    _currentMember = member;
  }

  void clearMember() {
    _currentMember = null;
    _pin = null;
  }

  SupabaseClient get _client => Supabase.instance.client;

  /// Authenticate member by phone + PIN using SECURITY DEFINER function
  Future<Map<String, dynamic>?> loginMember(String phone, String pin) async {
    try {
      final result = await _client.rpc(
        'authenticate_member',
        params: {'p_phone': phone, 'p_pin': pin},
      );
      if (result == null) return null;
      final memberId = result as String;
      final dashboard = await getMemberDashboard(memberId);
      if (dashboard != null) {
        _currentMember = dashboard['member'] as Map<String, dynamic>?;
        _pin = pin;
      }
      return dashboard;
    } catch (_) {
      return null;
    }
  }

  /// Today's bundle: attendance row + owner-set workout plan + preferences.
  Future<Map<String, dynamic>?> getMemberToday() async {
    final memberId = _currentMember?['id'] as String?;
    if (memberId == null || _pin == null) return null;
    try {
      final result = await _client.rpc(
        'get_member_today',
        params: {'p_member_id': memberId, 'p_pin': _pin},
      );
      if (result == null) return null;
      final map = Map<String, dynamic>.from(result as Map);
      if (map['ok'] != true) return null;
      return map;
    } catch (_) {
      return null;
    }
  }

  /// Answer the daily prompt: 'yes' = coming (pending owner verification),
  /// 'no' = resting today.
  Future<bool> checkInToday(String response) async {
    final memberId = _currentMember?['id'] as String?;
    if (memberId == null || _pin == null) return false;
    try {
      final result = await _client.rpc(
        'member_check_in',
        params: {
          'p_member_id': memberId,
          'p_pin': _pin,
          'p_response': response,
        },
      );
      if (result == null) return false;
      final map = Map<String, dynamic>.from(result as Map);
      return map['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Fetch full member dashboard data
  Future<Map<String, dynamic>?> getMemberDashboard(String memberId) async {
    try {
      final result = await _client.rpc(
        'get_member_dashboard',
        params: {'p_member_id': memberId},
      );
      if (result == null) return null;
      return Map<String, dynamic>.from(result as Map);
    } catch (_) {
      return null;
    }
  }
}
