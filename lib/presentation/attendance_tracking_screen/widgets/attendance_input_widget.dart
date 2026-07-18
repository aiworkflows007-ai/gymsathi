import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../services/supabase_service.dart';
import '../../../theme/app_theme.dart';

class AttendanceInputWidget extends StatefulWidget {
  final Function(Map<String, dynamic>) onCheckIn;

  const AttendanceInputWidget({required this.onCheckIn, super.key});

  @override
  State<AttendanceInputWidget> createState() => _AttendanceInputWidgetState();
}

class _AttendanceInputWidgetState extends State<AttendanceInputWidget> {
  String _digits = '';
  String _statusMessage = '';
  bool _isSuccess = false;
  bool _isError = false;
  bool _isLooking = false;

  void _onDigitTap(String digit) {
    if (_digits.length >= 4) return;
    setState(() {
      _digits += digit;
      _statusMessage = '';
      _isSuccess = false;
      _isError = false;
    });
    if (_digits.length == 4) {
      _lookupMember();
    }
  }

  void _onDelete() {
    if (_digits.isEmpty) return;
    setState(() {
      _digits = _digits.substring(0, _digits.length - 1);
      _statusMessage = '';
      _isSuccess = false;
      _isError = false;
    });
  }

  void _onClear() {
    setState(() {
      _digits = '';
      _statusMessage = '';
      _isSuccess = false;
      _isError = false;
    });
  }

  Future<void> _lookupMember() async {
    setState(() => _isLooking = true);
    try {
      final uid = SupabaseService.instance.currentUserId;
      if (uid == null) {
        setState(() {
          _statusMessage = 'Not signed in';
          _isError = true;
          _isLooking = false;
        });
        return;
      }

      // Search members whose phone ends with the 4 digits
      final results = await SupabaseService.instance.client
          .from('members')
          .select()
          .eq('gym_id', uid)
          .like('phone', '%$_digits');

      if (!mounted) return;

      if (results.isEmpty) {
        setState(() {
          _statusMessage = 'No member found with phone ending $_digits';
          _isError = true;
          _isSuccess = false;
          _isLooking = false;
        });
        return;
      }

      final member = results[0];
      final status = member['status'] as String? ?? 'active';

      if (status == 'expired') {
        setState(() {
          _statusMessage =
              '⚠️ ${member['name']} — Membership EXPIRED. Check-in not allowed.';
          _isError = true;
          _isSuccess = false;
          _isLooking = false;
        });
        return;
      }

      final memberMap = {
        'id': member['id'] as String,
        'name': member['name'] as String,
        'phone': member['phone'] as String,
        'plan': member['plan'] as String,
        'status': status,
        'photoUrl': member['photo_url'] as String? ?? '',
        'semanticLabel': member['semantic_label'] as String? ?? '',
      };

      widget.onCheckIn(memberMap);
      setState(() {
        _statusMessage = '✓ ${member['name']} — Checked in!';
        _isSuccess = true;
        _isError = false;
        _isLooking = false;
      });
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) _onClear();
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Lookup failed. Please try again.';
          _isError = true;
          _isLooking = false;
        });
      }
    }
  }

  Widget _buildDigitDisplay() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (i) {
        final filled = i < _digits.length;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 52,
          height: 60,
          decoration: BoxDecoration(
            color: filled
                ? AppTheme.primaryContainer
                : AppTheme.surfaceVariantLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: filled ? AppTheme.primary : AppTheme.primary.withAlpha(51),
              width: filled ? 2 : 1,
            ),
          ),
          child: Center(
            child: Text(
              filled ? '●' : '',
              style: const TextStyle(fontSize: 20, color: AppTheme.primary),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildNumpad() {
    const keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['C', '0', '⌫'],
    ];

    return Column(
      children: keys.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: row.map((key) {
              final isAction = key == 'C' || key == '⌫';
              return GestureDetector(
                onTap: _isLooking
                    ? null
                    : () {
                        if (key == '⌫') {
                          _onDelete();
                        } else if (key == 'C') {
                          _onClear();
                        } else {
                          _onDigitTap(key);
                        }
                      },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  width: 68,
                  height: 56,
                  decoration: BoxDecoration(
                    color: isAction
                        ? AppTheme.surfaceVariantLight
                        : AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: isAction
                        ? null
                        : [
                            BoxShadow(
                              color: AppTheme.textPrimary.withAlpha(15),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                  ),
                  child: Center(
                    child: Text(
                      key,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: key == '⌫' ? 20 : 22,
                        fontWeight: FontWeight.w600,
                        color: isAction
                            ? AppTheme.textSecondary
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.textPrimary.withAlpha(13),
            blurRadius: 16,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Quick Check-in',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Enter last 4 digits of member\'s phone',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          _buildDigitDisplay(),
          const SizedBox(height: 16),
          if (_isLooking)
            const SizedBox(
              height: 44,
              child: Center(child: CircularProgressIndicator()),
            )
          else
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: (_isSuccess || _isError) ? 44 : 0,
              child: AnimatedOpacity(
                opacity: (_isSuccess || _isError) ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _isSuccess
                        ? AppTheme.successContainer
                        : AppTheme.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _statusMessage,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _isSuccess ? AppTheme.success : AppTheme.error,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          _buildNumpad(),
        ],
      ),
    );
  }
}
