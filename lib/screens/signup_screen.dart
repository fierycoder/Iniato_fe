import 'package:flutter/material.dart';
import '../config/design_system.dart';
import '../services/auth_service.dart';
import '../widgets/iniato_button.dart';
import '../widgets/iniato_components.dart';
import '../widgets/iniato_text_field.dart';
import 'login_screen.dart';
import 'otp_screen.dart';
import 'main_nav_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  String selectedGender = 'MALE';
  String selectedPayment = 'CASH';
  bool isLoading = false;
  bool obscurePassword = true;

  final List<String> genders = ['MALE', 'FEMALE', 'OTHER'];
  final List<String> paymentMethods = ['CASH', 'UPI', 'WALLET'];

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> registerRider() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final phone = phoneController.text.trim();
    setState(() => isLoading = true);
    try {
      // 1. Send OTP first (backend requires Redis OTP-verified flag before register)
      final otpSent = await AuthService.sendOtp(phone, isLogin: false);
      if (!mounted) return;
      if (!otpSent) {
        _showSnackBar('Could not send OTP. Please check your phone number.');
        return;
      }

      // 2. Verify OTP in OtpScreen
      final verified = await Navigator.push<bool>(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => OtpScreen(
            phoneNumber: phone,
            isLogin: false,
          ),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
      if (!mounted || verified != true) return;

      // 3. Complete registration now that phone is verified
      setState(() => isLoading = true);
      final success = await AuthService.registerRider(
        phone: phone,
        fullName: nameController.text.trim(),
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
        gender: selectedGender,
        preferredPaymentMethod: selectedPayment,
      );
      if (!mounted) return;

      if (success) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainNavScreen()),
          (route) => false,
        );
      } else {
        _showSnackBar('Registration failed. Phone or email may already exist.');
      }
    } catch (_) {
      if (mounted) {
        _showSnackBar('Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: IniatoSpacing.xxl,
            vertical: IniatoSpacing.lg,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: IniatoColors.textPrimary,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: IniatoColors.lightMint,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const Spacer(),
                    const IniatoLogo(height: 38),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Create your account',
                  style: IniatoTypography.displayHeading,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Join Iniato for simpler shared auto journeys.',
                  style: IniatoTypography.secondary,
                ),
                const SizedBox(height: 24),
                IniatoTextField(
                  controller: nameController,
                  label: 'Full Name',
                  icon: Icons.person_outline_rounded,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Please enter your name'
                      : null,
                ),
                const SizedBox(height: 14),
                IniatoTextField(
                  controller: emailController,
                  label: 'Email',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!v.contains('@')) return 'Enter a valid email';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                IniatoTextField(
                  controller: phoneController,
                  label: 'Mobile Number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().length < 10)
                      ? 'Enter a valid 10-digit number'
                      : null,
                ),
                const SizedBox(height: 14),
                IniatoTextField(
                  controller: passwordController,
                  label: 'Password',
                  icon: Icons.lock_outline_rounded,
                  obscureText: obscurePassword,
                  validator: (v) => (v == null || v.trim().length < 6)
                      ? 'Password must be at least 6 characters'
                      : null,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: IniatoColors.primaryGreen,
                    ),
                    onPressed: () =>
                        setState(() => obscurePassword = !obscurePassword),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildDropdown(
                        value: selectedGender,
                        items: genders,
                        label: 'Gender',
                        onChanged: (v) => setState(() => selectedGender = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDropdown(
                        value: selectedPayment,
                        items: paymentMethods,
                        label: 'Payment',
                        onChanged: (v) => setState(() => selectedPayment = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                IniatoButton(
                  label: 'Create account',
                  trailingIcon: Icons.arrow_forward_rounded,
                  onPressed: registerRider,
                  isLoading: isLoading,
                  height: 56,
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                    child: RichText(
                      text: TextSpan(
                        text: 'Already have an account? ',
                        style: IniatoTypography.secondary,
                        children: [
                          TextSpan(
                            text: 'Log in',
                            style: IniatoTypography.secondary.copyWith(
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
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required String label,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      onChanged: onChanged,
      style: IniatoTypography.body,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: IniatoTypography.caption,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(IniatoRadius.input),
          borderSide: const BorderSide(color: IniatoColors.border, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(IniatoRadius.input),
          borderSide:
              const BorderSide(color: IniatoColors.primaryGreen, width: 2),
        ),
      ),
      items:
          items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
    );
  }
}
