import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

class MemberSearchBarWidget extends StatefulWidget {
  final Function(String) onChanged;

  const MemberSearchBarWidget({required this.onChanged, super.key});

  @override
  State<MemberSearchBarWidget> createState() => _MemberSearchBarWidgetState();
}

class _MemberSearchBarWidgetState extends State<MemberSearchBarWidget> {
  final _controller = TextEditingController();
  bool _hasText = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: (val) {
        setState(() => _hasText = val.isNotEmpty);
        widget.onChanged(val);
      },
      style: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        color: AppTheme.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: 'Search by name or phone...',
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppTheme.textSecondary,
          size: 20,
        ),
        suffixIcon: _hasText
            ? GestureDetector(
                onTap: () {
                  _controller.clear();
                  setState(() => _hasText = false);
                  widget.onChanged('');
                },
                child: const Icon(
                  Icons.clear_rounded,
                  size: 18,
                  color: AppTheme.textSecondary,
                ),
              )
            : null,
        filled: true,
        fillColor: AppTheme.surfaceVariantLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }
}
