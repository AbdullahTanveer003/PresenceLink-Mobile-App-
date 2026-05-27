import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/custom_button.dart';
import '../../../shared/widgets/custom_textfield.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../providers/profile_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/presentation/login_screen.dart';
import 'privacy_settings_screen.dart';
import 'app_settings_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _bioController;
  late TextEditingController _phoneController;
  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _bioController = TextEditingController();
    _phoneController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _populateControllers(Map<String, dynamic> data) {
    _nameController.text = data['full_name'] ?? '';
    _bioController.text = data['bio'] ?? '';
    _phoneController.text = data['phone'] ?? '';
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await ref.read(profileProvider.notifier).updateDetails(
            fullName: _nameController.text.trim(),
            bio: _bioController.text.trim(),
            phone: _phoneController.text.trim(),
          );
      setState(() {
        _isEditing = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: AppColors.secondary),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update: $e'), backgroundColor: AppColors.lowBattery),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out? Your presence status will go offline.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.lowBattery),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await ref.read(authProvider.notifier).logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.close : Icons.edit),
            onPressed: () {
              if (profileAsync.hasValue) {
                _populateControllers(profileAsync.value!);
              }
              setState(() {
                _isEditing = !_isEditing;
              });
            },
          ),
        ],
      ),
      body: profileAsync.when(
        data: (profile) {
          if (!_isEditing && _nameController.text.isEmpty) {
            _populateControllers(profile);
          }

          final username = profile['username'] ?? 'username';

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Profile Avatar & Card
                  Center(
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 46,
                          backgroundImage: profile['avatar_url'] != null
                              ? NetworkImage(profile['avatar_url'])
                              : null,
                          backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                          child: profile['avatar_url'] == null
                              ? const Icon(Icons.person, color: AppColors.primary, size: 46)
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          profile['full_name'] ?? 'Display Name',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '@$username',
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // 2. Profile Editor / Metadata Display
                  if (_isEditing) ...[
                    CustomTextField(
                      controller: _nameController,
                      labelText: 'Display Name',
                      prefixIcon: Icons.person_outline,
                      validator: (value) => value!.trim().isEmpty ? 'Enter a valid name' : null,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _bioController,
                      labelText: 'Status Bio',
                      prefixIcon: Icons.chat_bubble_outline,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _phoneController,
                      labelText: 'Phone Number (Optional)',
                      prefixIcon: Icons.phone_android_outlined,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 24),
                    CustomButton(
                      text: 'Save Details',
                      onPressed: _saveProfile,
                      isLoading: _isSaving,
                    ),
                  ] else ...[
                    // 3. QR code invitation card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          children: [
                            const Text(
                              'MY INVITE CARD',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: AppColors.primary),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: QrImageView(
                                data: username,
                                version: QrVersions.auto,
                                size: 160.0,
                              ),
                            ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: () {
                                Share.share("Let's connect on PresenceLink! My username is @$username.");
                              },
                              icon: const Icon(Icons.share, size: 18),
                              label: const Text('Share Invite Code'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 4. Navigation Settings list
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.security, color: AppColors.secondary),
                            title: const Text('Privacy & Sharing'),
                            subtitle: const Text('Configure online, battery and logs exposure.'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const PrivacySettingsScreen()),
                              );
                            },
                          ),
                          const Divider(height: 0.5, indent: 56),
                          ListTile(
                            leading: const Icon(Icons.settings, color: AppColors.primary),
                            title: const Text('App Parameters'),
                            subtitle: const Text('Manage dark mode, sync periods and account.'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const AppSettingsScreen()),
                              );
                            },
                          ),
                          const Divider(height: 0.5, indent: 56),
                          ListTile(
                            leading: const Icon(Icons.logout, color: AppColors.lowBattery),
                            title: const Text('Sign Out', style: TextStyle(color: AppColors.lowBattery)),
                            subtitle: const Text('Shut down connection session.'),
                            onTap: _logout,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
        loading: () => ShimmerLoading.buildListSkeleton(context),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Error loading profile: $err', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign Out / Reset'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
