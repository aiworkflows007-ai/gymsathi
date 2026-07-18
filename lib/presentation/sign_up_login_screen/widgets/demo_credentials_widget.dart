import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

class DemoCredentialsWidget extends StatelessWidget {
  const DemoCredentialsWidget({super.key});

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied: $text'),
        duration: const Duration(seconds: 1),
        backgroundColor: AppTheme.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primary.withAlpha(51)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: AppTheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Demo Credentials',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _CredentialRow(
            role: 'Gym Owner',
            phone: '9876543210',
            otp: '123456',
            onCopy: (text) => _copyToClipboard(context, text),
          ),
          const SizedBox(height: 8),
          _CredentialRow(
            role: 'Trainer',
            phone: '9876543211',
            otp: '123456',
            onCopy: (text) => _copyToClipboard(context, text),
          ),
        ],
      ),
    );
  }
}

class _CredentialRow extends StatelessWidget {
  final String role;
  final String phone;
  final String otp;
  final Function(String) onCopy;

  const _CredentialRow({
    required this.role,
    required this.phone,
    required this.otp,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            role,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '+91 $phone  •  OTP: $otp',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
              fontFeatures: [const FontFeature.tabularFigures()],
            ),
          ),
        ),
        GestureDetector(
          onTap: () => onCopy(phone),
          child: const Icon(
            Icons.copy_rounded,
            size: 16,
            color: AppTheme.primary,
          ),
        ),
      ],
    );
  }
}
