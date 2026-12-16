import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shopping_app/core/constants/app_colors.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/theme/locale_controller.dart';
import '../../../../l10n/app_localizations.dart';
import 'orders_screen.dart';
import 'edit_profile_screen.dart';
import 'my_addresses_screen.dart';
import 'payment_methods_screen.dart';
import 'notifications_screen.dart';
import 'help_support_screen.dart';
import 'about_app_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = FirebaseAuth.instance.currentUser;
    final themeController = ThemeController.instance;
    final name = user?.displayName ?? l10n.user;
    final email = user?.email ?? l10n.noEmailAvailable;
    final smallColor = Theme.of(context).textTheme.bodySmall?.color;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.myProfile), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildProfileHeader(l10n, name, email, user?.photoURL),
          const SizedBox(height: 24),
          _buildSectionTitle(l10n.myAccount),
          _buildMenuItem(
            context,
            icon: Icons.person_outline,
            title: l10n.editProfile,
            subtitle: l10n.updatePersonalInfo,
            onTap: () => _open(context, const EditProfileScreen()),
          ),
          _buildMenuItem(
            context,
            icon: Icons.lock_outline,
            title: l10n.changePassword,
            subtitle: l10n.updateAccountPassword,
            onTap: () => _changePassword(context),
          ),
          _buildMenuItem(
            context,
            icon: Icons.shopping_bag_outlined,
            title: l10n.myOrders,
            subtitle: l10n.viewOrderHistory,
            onTap: () => _open(context, const OrdersScreen()),
          ),
          _buildMenuItem(
            context,
            icon: Icons.location_on_outlined,
            title: l10n.myAddresses,
            subtitle: l10n.manageAddresses,
            onTap: () => _open(context, const MyAddressesScreen()),
          ),
          _buildMenuItem(
            context,
            icon: Icons.payment_outlined,
            title: l10n.paymentMethods,
            subtitle: l10n.managePaymentOptions,
            onTap: () => _open(context, const PaymentMethodsScreen()),
          ),
          const AdminDashboardMenuItem(),
          const SizedBox(height: 24),
          _buildSectionTitle(l10n.preferences),
          AnimatedBuilder(
            animation: themeController,
            builder: (context, _) {
              final isDark = themeController.isDarkMode;

              return _tileCard(
                context,
                child: SwitchListTile(
                  secondary: _buildIcon(Icons.dark_mode_outlined),
                  title: Text(l10n.darkMode),
                  subtitle: Text(
                    isDark
                        ? l10n.darkAppearanceEnabled
                        : l10n.lightAppearanceEnabled,
                  ),
                  value: isDark,
                  activeThumbColor: AppColors.primaryColor,
                  onChanged: (value) => themeController.toggleTheme(value),
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: LocaleController.instance,
            builder: (context, _) {
              final code = LocaleController.instance.locale.languageCode;

              return _tileCard(
                context,
                child: ListTile(
                  leading: _buildIcon(Icons.language),
                  title: Text(l10n.language),
                  subtitle: Text(code == 'ar' ? l10n.arabic : l10n.english),
                  trailing: DropdownButton<String>(
                    value: code,
                    underline: const SizedBox(),
                    items: [
                      DropdownMenuItem(value: 'en', child: Text(l10n.english)),
                      DropdownMenuItem(value: 'ar', child: Text(l10n.arabic)),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        LocaleController.instance.changeLocale(value);
                      }
                    },
                  ),
                ),
              );
            },
          ),
          _buildMenuItem(
            context,
            icon: Icons.notifications_outlined,
            title: l10n.notifications,
            subtitle: l10n.manageNotifications,
            onTap: () => _open(context, const NotificationsScreen()),
          ),
          const SizedBox(height: 24),
          _buildSectionTitle(l10n.support),
          _buildMenuItem(
            context,
            icon: Icons.help_outline,
            title: l10n.helpSupport,
            subtitle: l10n.getHelpAccount,
            onTap: () => _open(context, const HelpSupportScreen()),
          ),
          _buildMenuItem(
            context,
            icon: Icons.info_outline,
            title: l10n.aboutApp,
            subtitle: l10n.learnAboutApp,
            onTap: () => _open(context, const AboutAppScreen()),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
            label: Text(l10n.logout),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              '${l10n.appTitle} v1.0.0',
              style: TextStyle(color: smallColor, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Widget _buildProfileHeader(
    AppLocalizations l10n,
    String name,
    String email,
    String? photoUrl,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 35,
            backgroundColor: Colors.white,
            backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
            child: photoUrl == null
                ? Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      color: AppColors.primaryColor,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  email,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.shoppingMember,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 4, bottom: 12, top: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return _tileCard(
      context,
      child: ListTile(
        leading: _buildIcon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }

  Widget _buildIcon(IconData icon) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: AppColors.primaryColor, size: 22),
    );
  }

  void _changePassword(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = FirebaseAuth.instance.currentUser;
    final messenger = ScaffoldMessenger.of(context);

    if (user == null || user.email == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.pleaseLoginAgain)));
      return;
    }

    if (!user.providerData.any((p) => p.providerId == 'password')) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.accountNoEmailPassword)),
      );
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ChangePasswordDialog(user: user),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.logout),
        content: Text(l10n.logoutConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.logout, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.login,
        (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.logoutFailed)));
    }
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({required this.user});

  final User user;

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  // الترتيب: الحالية، الجديدة، التأكيد
  final _controllers = List.generate(3, (_) => TextEditingController());
  final _visible = [false, false, false];
  bool _isLoading = false;

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final [current, newPassword, confirm] = _controllers
        .map((controller) => controller.text)
        .toList();

    String? error;
    if (current.isEmpty || newPassword.isEmpty || confirm.isEmpty) {
      error = l10n.fillAllFields;
    } else if (newPassword.length < 6) {
      error = l10n.passwordMinLength;
    } else if (newPassword != confirm) {
      error = l10n.passwordsDoNotMatch;
    } else if (current == newPassword) {
      error = l10n.newPasswordDifferent;
    }

    if (error != null) {
      _showMessage(error);
      return;
    }

    setState(() => _isLoading = true);

    try {
      await widget.user.reauthenticateWithCredential(
        EmailAuthProvider.credential(
          email: widget.user.email!,
          password: current,
        ),
      );
      await widget.user.updatePassword(newPassword);

      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.passwordChangedSuccessfully)),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);
      _showMessage(switch (e.code) {
        'wrong-password' ||
        'invalid-credential' => l10n.incorrectCurrentPassword,
        'weak-password' => l10n.chooseStrongerPassword,
        'requires-recent-login' => l10n.pleaseLoginAgain,
        _ => l10n.somethingWentWrong,
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);
      _showMessage(l10n.somethingWentWrong);
    }
  }

  Widget _passwordField(int index, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: _controllers[index],
        obscureText: !_visible[index],
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: IconButton(
            icon: Icon(
              _visible[index] ? Icons.visibility : Icons.visibility_off,
            ),
            onPressed: () {
              setState(() => _visible[index] = !_visible[index]);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      canPop: !_isLoading,
      child: AlertDialog(
        title: Text(l10n.changePassword),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _passwordField(0, l10n.currentPassword),
              _passwordField(1, l10n.newPassword),
              _passwordField(2, l10n.confirmNewPassword),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : _submit,
            child: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.changePassword),
          ),
        ],
      ),
    );
  }
}

class AdminDashboardMenuItem extends StatefulWidget {
  const AdminDashboardMenuItem({super.key});

  @override
  State<AdminDashboardMenuItem> createState() => _AdminDashboardMenuItemState();
}

class _AdminDashboardMenuItemState extends State<AdminDashboardMenuItem> {
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkAdminAccess();
  }

  Future<void> _checkAdminAccess() async {
    try {
      final token = await FirebaseAuth.instance.currentUser?.getIdTokenResult(
        true,
      );

      if (!mounted) return;

      setState(() => _isAdmin = token?.claims?['admin'] == true);
    } catch (e) {
      debugPrint('Admin check failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdmin) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;

    return _tileCard(
      context,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.admin_panel_settings_outlined,
            color: Colors.orange,
          ),
        ),
        title: Text(
          l10n.adminDashboard,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(l10n.manageStoreOrders),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => Navigator.pushNamed(context, AppRoutes.admin),
      ),
    );
  }
}

/// كارت مبني بـ Material عشان خلفية وتأثير ضغط الـ ListTile يظهروا.
Widget _tileCard(BuildContext context, {required Widget child}) {
  final theme = Theme.of(context);

  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: theme.cardColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.2)),
      ),
      child: child,
    ),
  );
}