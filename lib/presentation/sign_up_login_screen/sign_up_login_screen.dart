import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../routes/app_routes.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import './widgets/demo_credentials_widget.dart';
import './widgets/otp_input_widget.dart';
import './widgets/phone_input_widget.dart';

class SignUpLoginScreen extends StatefulWidget {
  const SignUpLoginScreen({super.key});

  @override
  State<SignUpLoginScreen> createState() => _SignUpLoginScreenState();
}

class _SignUpLoginScreenState extends State<SignUpLoginScreen>
    with SingleTickerProviderStateMixin {
  bool _showOtp = false;
  bool _isLoading = false;
  String _phoneNumber = '';
  String _errorMessage = '';
  late AnimationController _logoController;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;

  // Demo credentials for login
  static const String _demoEmail = 'owner@gymsathi.com';
  static const String _demoPassword = 'gym123456';

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _logoScale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOutBack),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );
    _logoController.forward();

    // Check if already signed in
    final user = SupabaseService.instance.currentUser;
    if (user != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(AppRoutes.ownerDashboardScreen);
      });
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    super.dispose();
  }

  void _onPhoneSubmit(String phone) {
    setState(() {
      _phoneNumber = phone;
      _isLoading = true;
      _errorMessage = '';
    });
    // Simulate OTP send (phone auth not configured; use email login)
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _showOtp = true;
        });
      }
    });
  }

  void _onOtpVerify(String otp) async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    // Map demo phone numbers to email credentials
    final Map<String, Map<String, String>> phoneToCredentials = {
      '9876543210': {'email': _demoEmail, 'password': _demoPassword},
      '9876543211': {'email': _demoEmail, 'password': _demoPassword},
    };

    final credentials = phoneToCredentials[_phoneNumber];
    if (credentials == null || otp != '123456') {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Invalid OTP. Use 123456 for demo.';
        });
      }
      return;
    }

    try {
      await SupabaseService.instance.signInWithEmail(
        credentials['email']!,
        credentials['password']!,
      );
      if (mounted) {
        setState(() => _isLoading = false);
        context.go(AppRoutes.ownerDashboardScreen);
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Login failed. Please try again.';
        });
      }
    }
  }

  void _onBack() {
    setState(() {
      _showOtp = false;
      _isLoading = false;
      _errorMessage = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width >= 600;

    return Scaffold(
      backgroundColor: AppTheme.primaryDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Gym background with maroon overlay
          CachedNetworkImage(
            imageUrl:
                'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=1200&q=60',
            fit: BoxFit.cover,
            errorWidget: (_, __, ___) =>
                Container(color: AppTheme.primaryDark),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryDark.withAlpha(215),
                  Colors.black.withAlpha(230),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isTablet ? 480 : double.infinity,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? 0 : 24,
                  vertical: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: size.height * 0.06),
                    // Logo + branding
                    AnimatedBuilder(
                      animation: _logoController,
                      builder: (context, child) => FadeTransition(
                        opacity: _logoOpacity,
                        child: ScaleTransition(scale: _logoScale, child: child),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppTheme.primary,
                                  AppTheme.primaryDark,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primary.withAlpha(89),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(14),
                            child: SvgPicture.asset(
                              'assets/images/rathore_logo.svg',
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Rathore Fitness Gym',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Strength • Discipline • Results',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.brandGold,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: size.height * 0.06),
                    // Form card
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.textPrimary.withAlpha(15),
                            blurRadius: 24,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            transitionBuilder: (child, animation) =>
                                SlideTransition(
                                  position:
                                      Tween<Offset>(
                                        begin: const Offset(0.05, 0),
                                        end: Offset.zero,
                                      ).animate(
                                        CurvedAnimation(
                                          parent: animation,
                                          curve: Curves.easeOutCubic,
                                        ),
                                      ),
                                  child: FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                                ),
                            child: _showOtp
                                ? OtpInputWidget(
                                    key: const ValueKey('otp'),
                                    phoneNumber: _phoneNumber,
                                    isLoading: _isLoading,
                                    onVerify: _onOtpVerify,
                                    onBack: _onBack,
                                  )
                                : PhoneInputWidget(
                                    key: const ValueKey('phone'),
                                    isLoading: _isLoading,
                                    onSubmit: _onPhoneSubmit,
                                  ),
                          ),
                          if (_errorMessage.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.errorContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.error_outline_rounded,
                                    size: 16,
                                    color: AppTheme.error,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMessage,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        color: AppTheme.error,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const DemoCredentialsWidget(),
                    const SizedBox(height: 20),
                    // Member login link
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.push(AppRoutes.memberLoginScreen),
                      icon: const Icon(Icons.person_rounded, size: 18),
                      label: Text(
                        'Member Login',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.brandGold,
                        side: BorderSide(
                          color: AppTheme.brandGold.withAlpha(160),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        minimumSize: const Size(double.infinity, 48),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'By continuing, you agree to our Terms of Service\nand Privacy Policy',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: Colors.white.withAlpha(140),
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
          ),
        ],
      ),
    );
  }
}
