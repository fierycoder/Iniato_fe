import 'package:flutter/material.dart';
import '../config/design_system.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/places_storage.dart';
import '../widgets/iniato_button.dart';
import '../widgets/iniato_components.dart';
import '../widgets/iniato_text_field.dart';
import 'login_screen.dart';
import 'search_screen.dart';

/// User profile, saved places, and settings — Concept C.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  User? _user;
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isSaving = false;

  SavedPlace? _homePlace;
  SavedPlace? _workPlace;
  SavedPlace? _savedPlace;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadSavedPlaces();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedPlaces() async {
    final home = await PlacesStorage.getSavedPlace('home');
    final work = await PlacesStorage.getSavedPlace('work');
    final saved = await PlacesStorage.getSavedPlace('saved');
    if (mounted) {
      setState(() {
        _homePlace = home;
        _workPlace = work;
        _savedPlace = saved;
      });
    }
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final user = await AuthService.getProfile();
      if (user != null && mounted) {
        setState(() {
          _user = user;
          _nameController.text = user.fullName;
          _phoneController.text = user.phoneNumber;
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveProfile() async {
    setState(() => _isSaving = true);
    try {
      final updated = await AuthService.updateProfile(
        fullName: _nameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
      );
      if (updated != null && mounted) {
        if (updated.phoneNumber.isNotEmpty) {
          await ApiService.savePhone(updated.phoneNumber);
        }
        if (!mounted) return;
        setState(() {
          _user = updated;
          _isEditing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update profile')),
        );
      }
    }
    if (mounted) setState(() => _isSaving = false);
  }

  Future<void> _editSavedSlot(String slot) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SearchScreen(saveAsSlot: slot)),
    );
    _loadSavedPlaces();
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IniatoRadius.card),
        ),
        title: const Text('Logout', style: IniatoTypography.sectionHeading),
        content: const Text(
          'Are you sure you want to logout?',
          style: IniatoTypography.secondary,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Logout',
              style: TextStyle(
                  color: IniatoColors.error, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final initial = (_user?.fullName.isNotEmpty ?? false)
        ? _user!.fullName[0].toUpperCase()
        : 'U';

    return Scaffold(
      backgroundColor: IniatoColors.background,
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: IniatoLoadingIndicator(message: 'Loading profile...'),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile header card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(IniatoRadius.card),
                        border: Border.all(color: IniatoColors.border),
                        boxShadow: IniatoShadows.card,
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundColor: IniatoColors.softMint,
                            child: Text(
                              initial,
                              style: IniatoTypography.screenHeading.copyWith(
                                color: IniatoColors.primaryGreen,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _user?.fullName ?? 'Passenger',
                                  style: IniatoTypography.sectionHeading,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _user?.phoneNumber ?? '',
                                  style: IniatoTypography.secondary,
                                ),
                              ],
                            ),
                          ),
                          const IniatoLogo(height: 30),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Personal Info Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(IniatoRadius.card),
                        border: Border.all(color: IniatoColors.border),
                        boxShadow: IniatoShadows.card,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Personal info',
                                style: IniatoTypography.sectionHeading,
                              ),
                              TextButton.icon(
                                onPressed: _isSaving
                                    ? null
                                    : () {
                                        if (_isEditing) {
                                          _saveProfile();
                                        } else {
                                          setState(() => _isEditing = true);
                                        }
                                      },
                                icon: Icon(
                                  _isEditing
                                      ? Icons.check_rounded
                                      : Icons.edit_outlined,
                                  size: 18,
                                  color: IniatoColors.primaryGreen,
                                ),
                                label: Text(
                                  _isEditing ? 'Save' : 'Edit',
                                  style: IniatoTypography.secondary.copyWith(
                                    color: IniatoColors.primaryGreen,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_isEditing) ...[
                            IniatoTextField(
                              controller: _nameController,
                              label: 'Full Name',
                              icon: Icons.person_outline_rounded,
                            ),
                            const SizedBox(height: 12),
                            IniatoTextField(
                              controller: _phoneController,
                              label: 'Phone',
                              icon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                            ),
                          ] else ...[
                            _buildInfoRow(
                              Icons.person_outline_rounded,
                              'Name',
                              _user?.fullName,
                            ),
                            _buildInfoRow(
                              Icons.email_outlined,
                              'Email',
                              _user?.email,
                            ),
                            _buildInfoRow(
                              Icons.phone_outlined,
                              'Phone',
                              _user?.phoneNumber,
                            ),
                            if (_user?.gender != null)
                              _buildInfoRow(
                                Icons.wc_rounded,
                                'Gender',
                                _user!.gender,
                              ),
                            if (_user?.preferredPaymentMethod != null)
                              _buildInfoRow(
                                Icons.payments_outlined,
                                'Preferred payment',
                                _user!.preferredPaymentMethod,
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Saved Places Card
                    const Text(
                      'Saved places',
                      style: IniatoTypography.sectionHeading,
                    ),
                    const SizedBox(height: 10),
                    _buildSettingsGroup([
                      _SettingsItem(
                        icon: Icons.home_outlined,
                        title: 'Home',
                        subtitle: _homePlace?.name ?? 'Tap to set home address',
                        onTap: () => _editSavedSlot('home'),
                      ),
                      _SettingsItem(
                        icon: Icons.work_outline_rounded,
                        title: 'Work',
                        subtitle: _workPlace?.name ?? 'Tap to set work address',
                        onTap: () => _editSavedSlot('work'),
                      ),
                      _SettingsItem(
                        icon: Icons.bookmark_border_rounded,
                        title: 'Saved',
                        subtitle:
                            _savedPlace?.name ?? 'Tap to set a saved place',
                        onTap: () => _editSavedSlot('saved'),
                      ),
                    ]),
                    const SizedBox(height: 16),

                    // App & Support
                    const Text(
                      'Support & legal',
                      style: IniatoTypography.sectionHeading,
                    ),
                    const SizedBox(height: 10),
                    _buildSettingsGroup([
                      _SettingsItem(
                        icon: Icons.help_outline_rounded,
                        title: 'Help & Support',
                        onTap: () {},
                      ),
                      _SettingsItem(
                        icon: Icons.description_outlined,
                        title: 'Terms of use',
                        onTap: () {},
                      ),
                      _SettingsItem(
                        icon: Icons.privacy_tip_outlined,
                        title: 'Privacy policy',
                        onTap: () {},
                      ),
                      _SettingsItem(
                        icon: Icons.info_outline_rounded,
                        title: 'About Iniato',
                        subtitle: 'Version 1.0.0',
                        onTap: () {},
                      ),
                    ]),
                    const SizedBox(height: 24),

                    // Logout clearly separated
                    IniatoButton(
                      label: 'Log out',
                      icon: Icons.logout_rounded,
                      color: IniatoColors.error,
                      outlined: true,
                      onPressed: _logout,
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: IniatoColors.lightMint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: IniatoColors.primaryGreen, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: IniatoTypography.caption),
                Text(
                  value?.isNotEmpty == true ? value! : '—',
                  style: IniatoTypography.body,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsGroup(List<_SettingsItem> items) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(IniatoRadius.card),
        border: Border.all(color: IniatoColors.border),
        boxShadow: IniatoShadows.card,
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final item = entry.value;
          final isLast = entry.key == items.length - 1;
          return Column(
            children: [
              ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: IniatoColors.lightMint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    item.icon,
                    color: IniatoColors.primaryGreen,
                    size: 20,
                  ),
                ),
                title: Text(item.title, style: IniatoTypography.body),
                subtitle: item.subtitle != null
                    ? Text(item.subtitle!, style: IniatoTypography.caption)
                    : null,
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: IniatoColors.textSecondary,
                  size: 20,
                ),
                onTap: item.onTap,
              ),
              if (!isLast)
                const Divider(
                  height: 1,
                  indent: 64,
                  color: IniatoColors.border,
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _SettingsItem {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  _SettingsItem({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });
}
