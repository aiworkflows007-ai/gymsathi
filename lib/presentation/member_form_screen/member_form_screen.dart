import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/workout_engine.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';

/// Add / edit a member. All training preferences (timing, goal, level,
/// plan mode) are set here at registration and drive the daily
/// check-in prompt + auto workout plans.
class MemberFormScreen extends StatefulWidget {
  final Map<String, dynamic>? memberData;

  const MemberFormScreen({this.memberData, super.key});

  @override
  State<MemberFormScreen> createState() => _MemberFormScreenState();
}

class _MemberFormScreenState extends State<MemberFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController(text: '1234');
  final _priceController = TextEditingController();

  String _plan = 'Monthly';
  DateTime _joinDate = DateTime.now();
  String _timing = 'morning';
  String _goal = 'general_fitness';
  String _level = 'beginner';
  String _planMode = 'auto';
  bool _saving = false;

  static const Map<String, int> _defaultPrices = {
    'Monthly': 800,
    'Quarterly': 2100,
    'Half-Yearly': 4000,
    'Yearly': 7000,
  };

  static const Map<String, int> _planDays = {
    'Monthly': 30,
    'Quarterly': 90,
    'Half-Yearly': 180,
    'Yearly': 365,
  };

  bool get _isEdit => widget.memberData != null;

  @override
  void initState() {
    super.initState();
    final m = widget.memberData;
    if (m != null) {
      _nameController.text = m['name'] as String? ?? '';
      _phoneController.text = m['phone'] as String? ?? '';
      _pinController.text = m['member_pin'] as String? ?? '1234';
      _plan = m['plan'] as String? ?? 'Monthly';
      _priceController.text = '${m['planPrice'] ?? m['plan_price'] ?? 800}';
      _timing = m['timing'] as String? ?? 'morning';
      _goal = m['goal'] as String? ?? 'general_fitness';
      _level = m['fitness_level'] as String? ?? 'beginner';
      _planMode = m['plan_mode'] as String? ?? 'auto';
      final joinStr = (m['joinDate'] ?? m['join_date']) as String? ?? '';
      _joinDate = DateTime.tryParse(joinStr) ?? DateTime.now();
    } else {
      _priceController.text = '${_defaultPrices[_plan]}';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _pinController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final expiry = _joinDate.add(Duration(days: _planDays[_plan] ?? 30));
    final daysLeft = expiry.difference(DateTime.now()).inDays;
    final status = daysLeft < 0
        ? 'expired'
        : daysLeft <= 7
        ? 'expiring'
        : 'active';

    final data = {
      'name': _nameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'member_pin': _pinController.text.trim(),
      'plan': _plan,
      'plan_price': int.tryParse(_priceController.text.trim()) ?? 0,
      'join_date': _joinDate.toIso8601String().substring(0, 10),
      'expiry_date': expiry.toIso8601String().substring(0, 10),
      'status': status,
      'timing': _timing,
      'goal': _goal,
      'fitness_level': _level,
      'plan_mode': _planMode,
    };

    bool ok;
    if (_isEdit) {
      final id = widget.memberData!['id'] as String;
      try {
        await SupabaseService.instance.updateMember(id, data);
        ok = true;
      } catch (_) {
        ok = false;
      }
    } else {
      ok = await SupabaseService.instance.insertMember(data) != null;
    }

    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? '✓ Member updated'
                : '✓ ${_nameController.text.trim()} registered! '
                      'Login: phone + PIN ${_pinController.text.trim()}',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppTheme.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      context.pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not save member. Check the details and try again.',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text(
          _isEdit ? 'Edit Member' : 'New Member',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        backgroundColor: AppTheme.surfaceLight,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _sectionLabel('Basic Details'),
              _card(
                children: [
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: _input('Full Name', Icons.person_rounded),
                    validator: (v) =>
                        (v == null || v.trim().length < 3) ? 'Enter name' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _input(
                      'Phone (used for member login)',
                      Icons.phone_rounded,
                    ),
                    validator: (v) => (v == null || v.trim().length != 10)
                        ? 'Enter 10-digit phone'
                        : null,
                  ),
                  TextFormField(
                    controller: _pinController,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _input(
                      'App PIN (member login password)',
                      Icons.pin_rounded,
                    ),
                    validator: (v) => (v == null || v.trim().length != 4)
                        ? 'Enter 4-digit PIN'
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 18),

              _sectionLabel('Membership Plan'),
              _card(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _plan,
                    decoration: _input('Plan', Icons.card_membership_rounded),
                    items: _defaultPrices.keys
                        .map(
                          (p) => DropdownMenuItem(value: p, child: Text(p)),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _plan = v;
                        _priceController.text = '${_defaultPrices[v]}';
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _input('Price (₹)', Icons.currency_rupee_rounded),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Enter price' : null,
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _joinDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(
                          const Duration(days: 30),
                        ),
                      );
                      if (picked != null) setState(() => _joinDate = picked);
                    },
                    child: InputDecorator(
                      decoration: _input(
                        'Join Date',
                        Icons.calendar_today_rounded,
                      ),
                      child: Text(
                        '${_joinDate.day}/${_joinDate.month}/${_joinDate.year}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              _sectionLabel('Training Profile'),
              _card(
                children: [
                  _choiceLabel('Gym Timing (daily reminder slot)'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _choiceChip(
                        '🌅 Morning',
                        _timing == 'morning',
                        () => setState(() => _timing = 'morning'),
                      ),
                      const SizedBox(width: 8),
                      _choiceChip(
                        '🌆 Evening',
                        _timing == 'evening',
                        () => setState(() => _timing = 'evening'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _choiceLabel('Fitness Goal'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: WorkoutEngine.goals
                        .map(
                          (g) => _choiceChip(
                            WorkoutEngine.goalLabels[g] ?? g,
                            _goal == g,
                            () => setState(() => _goal = g),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  _choiceLabel('Fitness Level'),
                  const SizedBox(height: 8),
                  Row(
                    children: WorkoutEngine.levels
                        .map(
                          (l) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _choiceChip(
                              l[0].toUpperCase() + l.substring(1),
                              _level == l,
                              () => setState(() => _level = l),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  _choiceLabel('Workout Plan Mode'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _choiceChip(
                        '⚡ Auto (by goal)',
                        _planMode == 'auto',
                        () => setState(() => _planMode = 'auto'),
                      ),
                      const SizedBox(width: 8),
                      _choiceChip(
                        '👑 Owner sets daily',
                        _planMode == 'owner',
                        () => setState(() => _planMode = 'owner'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _planMode == 'auto'
                        ? 'Member automatically gets a daily workout based on '
                              'their goal. You can still override any day.'
                        : 'No auto plans — you set each day\'s workout from '
                              'the member\'s profile.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(
                    _isEdit ? 'Save Changes' : 'Register Member',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10, left: 2),
    child: Text(
      text,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: AppTheme.textPrimary,
      ),
    ),
  );

  Widget _choiceLabel(String text) => Text(
    text,
    style: GoogleFonts.plusJakartaSans(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: AppTheme.textSecondary,
    ),
  );

  Widget _card({required List<Widget> children}) => Container(
    padding: const EdgeInsets.all(16),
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  InputDecoration _input(String label, IconData icon) => InputDecoration(
    labelText: label,
    labelStyle: GoogleFonts.plusJakartaSans(fontSize: 14),
    prefixIcon: Icon(icon, size: 20, color: AppTheme.primary),
    counterText: '',
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppTheme.textMuted.withAlpha(80)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppTheme.textMuted.withAlpha(80)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
    ),
  );

  Widget _choiceChip(String label, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : AppTheme.surfaceVariantLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppTheme.primary
                : AppTheme.textMuted.withAlpha(60),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}
