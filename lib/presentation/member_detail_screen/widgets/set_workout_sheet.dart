import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/workout_engine.dart';
import '../../../services/supabase_service.dart';
import '../../../theme/app_theme.dart';

/// Owner control: set or override a member's workout for today.
/// Saved plans show in the member's app with a "Coach's Plan" badge and
/// always take priority over the auto plan.
class SetWorkoutSheet extends StatefulWidget {
  final String memberId;
  final String memberName;

  const SetWorkoutSheet({
    required this.memberId,
    required this.memberName,
    super.key,
  });

  static Future<void> show(
    BuildContext context, {
    required String memberId,
    required String memberName,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          SetWorkoutSheet(memberId: memberId, memberName: memberName),
    );
  }

  @override
  State<SetWorkoutSheet> createState() => _SetWorkoutSheetState();
}

class _SetWorkoutSheetState extends State<SetWorkoutSheet> {
  String _focus = 'full_body';
  final _noteController = TextEditingController();
  bool _saving = false;
  bool _hasExistingPlan = false;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final plan = await SupabaseService.instance.getWorkoutPlan(
      widget.memberId,
      DateTime.now(),
    );
    if (plan != null && mounted) {
      setState(() {
        _hasExistingPlan = true;
        _focus = plan['focus'] as String? ?? 'full_body';
        _noteController.text = plan['note'] as String? ?? '';
      });
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await SupabaseService.instance.setWorkoutPlan(
      memberId: widget.memberId,
      date: DateTime.now(),
      title: WorkoutEngine.focusLabels[_focus] ?? 'Workout',
      focus: _focus,
      exercises: WorkoutEngine.exercisesFor(_focus),
      imageUrl: WorkoutEngine.imageFor(_focus),
      note: _noteController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '👑 Today\'s workout set for ${widget.memberName}'
              : 'Could not save workout. Run the latest database migration?',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
        ),
        backgroundColor: ok ? AppTheme.success : AppTheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _resetToAuto() async {
    setState(() => _saving = true);
    await SupabaseService.instance.clearWorkoutPlan(
      widget.memberId,
      DateTime.now(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '⚡ ${widget.memberName} is back on the auto plan today',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppTheme.textSecondary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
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
          const SizedBox(height: 16),
          Text(
            'Set Today\'s Workout',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          Text(
            'For ${widget.memberName} — overrides the auto plan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: WorkoutEngine.focusLabels.entries
                .map(
                  (entry) => InkWell(
                    onTap: () => setState(() => _focus = entry.key),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: _focus == entry.key
                            ? AppTheme.primary
                            : AppTheme.surfaceVariantLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        entry.value,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _focus == entry.key
                              ? Colors.white
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _noteController,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Coach note (optional)',
              hintText: 'e.g. Go heavy on squats today!',
              labelStyle: GoogleFonts.plusJakartaSans(fontSize: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              if (_hasExistingPlan)
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : _resetToAuto,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textSecondary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Reset to Auto'),
                  ),
                ),
              if (_hasExistingPlan) const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 18),
                  label: Text(
                    '👑 Set Workout',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
