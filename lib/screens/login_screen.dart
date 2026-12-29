import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/design_system.dart';
import '../services/auth_service.dart';
import '../widgets/iniato_button.dart';
import '../widgets/iniato_components.dart';
import '../widgets/iniato_illustrations.dart';
import 'otp_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final phoneController = TextEditingController();
  bool isLoading = false;
  String? errorMessage;

  @override
  void dispose() {
    phoneController.dispose();
    super.dispose();
  }

  Future<void> sendLoginOtp() async {
    final phone = phoneController.text.trim();
    if (phone.isEmpty) {
      setState(() => errorMessage = 'Please enter your mobile number');
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final success = await AuthService.sendOtp(phone, isLogin: true);
      if (!mounted) return;
      if (success) {
        Navigator.push(
          context,
          _fadeRoute(OtpScreen(phoneNumber: phone, isLogin: true)),
        );
      } else {
        setState(
            () => errorMessage = 'Failed to send OTP. Are you registered?');
      }
    } catch (e) {
      if (mounted) {
        setState(() => errorMessage = 'Error connecting to server');
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Route _fadeRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
    );
  }

  void _showInfoSheet(String title, String body) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(IniatoRadius.sheet)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: IniatoColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(title, style: IniatoTypography.sectionHeading),
            const SizedBox(height: 10),
            Text(body, style: IniatoTypography.secondary),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top-left logo + Hero illustration
                      Stack(
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 16),
                            child: LoginHeroIllustration(height: 230),
                          ),
                          const Positioned(
                            top: 12,
                            left: 20,
                            child: IniatoLogo(height: 46),
                          ),
                        ],
                      ),

                      // Form section
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Welcome to Iniato',
                              style: IniatoTypography.displayHeading,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Enter your mobile number to get started.',
                              style: IniatoTypography.secondary,
                            ),
                            const SizedBox(height: 24),

                            // Country code + phone input matching 01-welcome.png
                            Container(
                              height: 58,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius:
                                    BorderRadius.circular(IniatoRadius.input),
                                border: Border.all(
                                  color: errorMessage != null
                                      ? IniatoColors.error
                                      : IniatoColors.border,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Padding(
                                    padding:
                                        EdgeInsets.only(left: 14, right: 10),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text('🇮🇳',
                                            style: TextStyle(fontSize: 20)),
                                        SizedBox(width: 4),
                                        Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 18,
                                          color: IniatoColors.textSecondary,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          '+91',
                                          style: TextStyle(
                                            fontFamily:
                                                IniatoTypography.fontFamily,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: IniatoColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 28,
                                    color: IniatoColors.border,
                                  ),
                                  Expanded(
                                    child: TextField(
                                      controller: phoneController,
                                      keyboardType: TextInputType.phone,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(10),
                                      ],
                                      onChanged: (_) {
                                        if (errorMessage != null) {
                                          setState(() => errorMessage = null);
                                        }
                                      },
                                      onSubmitted: (_) => sendLoginOtp(),
                                      style: IniatoTypography.body.copyWith(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      decoration: const InputDecoration(
                                        hintText: 'Mobile number',
                                        hintStyle: TextStyle(
                                          fontFamily:
                                              IniatoTypography.fontFamily,
                                          color: IniatoColors.textHint,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            if (errorMessage != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                errorMessage!,
                                style: IniatoTypography.caption.copyWith(
                                  color: IniatoColors.error,
                                ),
                              ),
                            ],

                            const SizedBox(height: 18),

                            // Primary green Send OTP CTA with right arrow
                            IniatoButton(
                              label: 'Send OTP',
                              trailingIcon: Icons.arrow_forward_rounded,
                              onPressed: sendLoginOtp,
                              isLoading: isLoading,
                              height: 56,
                            ),

                            const SizedBox(height: 14),
                            Center(
                              child: Text(
                                "We'll send a verification code by SMS.",
                                style: IniatoTypography.caption,
                              ),
                            ),

                            const SizedBox(height: 12),
                            Center(
                              child: TextButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const SignupScreen(),
                                    ),
                                  );
                                },
                                child: RichText(
                                  text: TextSpan(
                                    text: 'New to Iniato? ',
                                    style: IniatoTypography.secondary,
                                    children: [
                                      TextSpan(
                                        text: 'Create an account',
                                        style:
                                            IniatoTypography.secondary.copyWith(
                                          color: IniatoColors.primaryGreen,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),

                      // Footer: Terms of use | Privacy policy
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton(
                              onPressed: () => _showInfoSheet(
                                'Terms of use',
                                'By using Iniato, you agree to share rides responsibly and follow local transport guidelines.',
                              ),
                              child: Text(
                                'Terms of use',
                                style: IniatoTypography.caption.copyWith(
                                  color: IniatoColors.primaryGreen,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 14,
                              color: IniatoColors.border,
                            ),
                            TextButton(
                              onPressed: () => _showInfoSheet(
                                'Privacy policy',
                                'Your mobile number and trip location are used solely to match shared auto rides and keep you safe.',
                              ),
                              child: Text(
                                'Privacy policy',
                                style: IniatoTypography.caption.copyWith(
                                  color: IniatoColors.primaryGreen,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
