import 'package:sizer/sizer.dart';
import '../../services/supabase_service.dart';
import '../../core/app_export.dart';

class GymSettingsScreen extends StatefulWidget {
  const GymSettingsScreen({super.key});

  @override
  State<GymSettingsScreen> createState() => _GymSettingsScreenState();
}

class _GymSettingsScreenState extends State<GymSettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  final _gymNameCtrl = TextEditingController();
  final _logoUrlCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _timezoneCtrl = TextEditingController();
  final _currencyCtrl = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  static const List<String> _timezones = [
    'Asia/Kolkata',
    'Asia/Dubai',
    'Asia/Singapore',
    'Asia/Tokyo',
    'Europe/London',
    'Europe/Paris',
    'America/New_York',
    'America/Chicago',
    'America/Los_Angeles',
    'Australia/Sydney',
  ];

  static const List<String> _currencies = [
    'INR',
    'USD',
    'EUR',
    'GBP',
    'AED',
    'SGD',
    'JPY',
    'AUD',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _gymNameCtrl.dispose();
    _logoUrlCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _timezoneCtrl.dispose();
    _currencyCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final profile = await SupabaseService.instance.getGymProfile();
      if (profile != null) {
        _gymNameCtrl.text = profile['gym_name'] as String? ?? '';
        _logoUrlCtrl.text = profile['logo_url'] as String? ?? '';
        _phoneCtrl.text = profile['phone'] as String? ?? '';
        _addressCtrl.text = profile['address'] as String? ?? '';
        _timezoneCtrl.text = profile['timezone'] as String? ?? 'Asia/Kolkata';
        _currencyCtrl.text = profile['currency'] as String? ?? 'INR';
      } else {
        _timezoneCtrl.text = 'Asia/Kolkata';
        _currencyCtrl.text = 'INR';
      }
    } catch (e) {
      setState(() => _errorMessage = 'Failed to load gym profile.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await SupabaseService.instance.upsertGymProfile({
        'gym_name': _gymNameCtrl.text.trim(),
        'logo_url': _logoUrlCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'timezone': _timezoneCtrl.text.trim(),
        'currency': _currencyCtrl.text.trim(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Settings saved successfully'),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10.0),
            ),
          ),
        );
      }
    } catch (e) {
      setState(
        () => _errorMessage = 'Failed to save settings. Please try again.',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Gym Settings'),
        backgroundColor: AppTheme.surfaceLight,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                children: [
                  if (_errorMessage != null) ...[
                    _ErrorBanner(message: _errorMessage!),
                    SizedBox(height: 2.h),
                  ],
                  _SectionCard(
                    title: 'Branding',
                    icon: Icons.storefront_rounded,
                    children: [
                      _SettingsField(
                        controller: _gymNameCtrl,
                        label: 'Gym Name',
                        hint: 'e.g. PowerFit Gym',
                        icon: Icons.fitness_center_rounded,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Gym name is required'
                            : null,
                      ),
                      SizedBox(height: 1.5.h),
                      _SettingsField(
                        controller: _logoUrlCtrl,
                        label: 'Logo URL',
                        hint: 'https://example.com/logo.png',
                        icon: Icons.image_rounded,
                        keyboardType: TextInputType.url,
                      ),
                      if (_logoUrlCtrl.text.isNotEmpty) ...[
                        SizedBox(height: 1.5.h),
                        _LogoPreview(url: _logoUrlCtrl.text),
                      ],
                    ],
                  ),
                  SizedBox(height: 2.h),
                  _SectionCard(
                    title: 'Contact',
                    icon: Icons.contact_phone_rounded,
                    children: [
                      _SettingsField(
                        controller: _phoneCtrl,
                        label: 'Phone Number',
                        hint: 'e.g. +91 98765 43210',
                        icon: Icons.phone_rounded,
                        keyboardType: TextInputType.phone,
                      ),
                      SizedBox(height: 1.5.h),
                      _SettingsField(
                        controller: _addressCtrl,
                        label: 'Address',
                        hint: 'Full gym address',
                        icon: Icons.location_on_rounded,
                        maxLines: 3,
                      ),
                    ],
                  ),
                  SizedBox(height: 2.h),
                  _SectionCard(
                    title: 'Regional',
                    icon: Icons.language_rounded,
                    children: [
                      _DropdownField(
                        controller: _timezoneCtrl,
                        label: 'Timezone',
                        icon: Icons.schedule_rounded,
                        options: _timezones,
                      ),
                      SizedBox(height: 1.5.h),
                      _DropdownField(
                        controller: _currencyCtrl,
                        label: 'Currency',
                        icon: Icons.currency_rupee_rounded,
                        options: _currencies,
                      ),
                    ],
                  ),
                  SizedBox(height: 3.h),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 1.8.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                      child: _isSaving
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Save Settings',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                  SizedBox(height: 1.5.h),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _confirmLogout,
                      icon: const Icon(Icons.logout_rounded, size: 20),
                      label: Text(
                        'Logout',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.error,
                        side: BorderSide(
                          color: AppTheme.error.withAlpha(120),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 1.8.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 2.h),
                ],
              ),
            ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Logout?',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'You will need to sign in again to manage the gym.',
          style: GoogleFonts.plusJakartaSans(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Logout',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await SupabaseService.instance.signOut();
    if (mounted) context.go(AppRoutes.signUpLoginScreen);
  }
}

// ─── Section Card ─────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFEEEEF4), width: 1),
      ),
      padding: EdgeInsets.all(4.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Icon(icon, color: AppTheme.primary, size: 18),
              ),
              SizedBox(width: 3.w),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          ...children,
        ],
      ),
    );
  }
}

// ─── Settings Field ───────────────────────────────────────────────────────────

class _SettingsField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final int maxLines;
  final String? Function(String?)? validator;

  const _SettingsField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: AppTheme.textSecondary, size: 20),
      ),
    );
  }
}

// ─── Dropdown Field ───────────────────────────────────────────────────────────

class _DropdownField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final List<String> options;

  const _DropdownField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.options,
  });

  @override
  State<_DropdownField> createState() => _DropdownFieldState();
}

class _DropdownFieldState extends State<_DropdownField> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentValue = widget.options.contains(widget.controller.text)
        ? widget.controller.text
        : widget.options.first;

    return DropdownButtonFormField<String>(
      initialValue: currentValue,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: Icon(widget.icon, color: AppTheme.textSecondary, size: 20),
      ),
      items: widget.options
          .map((o) => DropdownMenuItem(value: o, child: Text(o)))
          .toList(),
      onChanged: (val) {
        if (val != null) {
          widget.controller.text = val;
        }
      },
      style: theme.textTheme.bodyLarge?.copyWith(color: AppTheme.textPrimary),
      dropdownColor: AppTheme.surfaceLight,
      borderRadius: BorderRadius.circular(12.0),
    );
  }
}

// ─── Logo Preview ─────────────────────────────────────────────────────────────

class _LogoPreview extends StatelessWidget {
  final String url;
  const _LogoPreview({required this.url});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'Logo Preview:',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppTheme.textSecondary),
        ),
        SizedBox(width: 3.w),
        ClipRRect(
          borderRadius: BorderRadius.circular(8.0),
          child: Image.network(
            url,
            height: 40,
            width: 40,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariantLight,
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: const Icon(
                Icons.broken_image_rounded,
                color: AppTheme.textMuted,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Error Banner ─────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
      decoration: BoxDecoration(
        color: AppTheme.errorContainer,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: AppTheme.error.withAlpha(60)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppTheme.error,
            size: 18,
          ),
          SizedBox(width: 2.w),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppTheme.error),
            ),
          ),
        ],
      ),
    );
  }
}
