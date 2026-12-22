import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/features/presentation/view/widgets/app_ui.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/locale_controller.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../l10n/app_localizations.dart';
import 'about_app_screen.dart';
import 'edit_profile_screen.dart';
import 'help_support_screen.dart';
import 'my_addresses_screen.dart';
import 'notifications_screen.dart';
import 'orders_screen.dart';
import 'payment_methods_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final user = FirebaseAuth.instance.currentUser;
    final theme = ThemeController.instance;
    final name = user?.displayName ?? l.user;
    final photo = user?.photoURL;

    Widget item(IconData icon, String title, String subtitle, Widget screen) => _Tile(
        icon: icon,
        title: title,
        subtitle: subtitle,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => screen)));

    return Scaffold(
      appBar: AppBar(title: Text(l.myProfile), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(colors: [AppColors.primaryColor, Color(0xFF7188FF)]),
            ),
            child: Row(children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: Colors.white,
                backgroundImage: photo != null ? NetworkImage(photo) : null,
                child: photo != null
                    ? null
                    : Text(name.isNotEmpty ? name[0].toUpperCase() : 'U',
                        style: const TextStyle(
                            color: AppColors.primaryColor, fontSize: 28, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name,
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(user?.email ?? l.noEmailAvailable,
                      style: const TextStyle(color: Colors.white, fontSize: 13)),
                  const SizedBox(height: 8),
                  Text(l.shoppingMember, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
            ]),
          ),
          _section(l.myAccount),
          item(Icons.person_outline, l.editProfile, l.updatePersonalInfo, const EditProfileScreen()),
          _Tile(
              icon: Icons.lock_outline,
              title: l.changePassword,
              subtitle: l.updateAccountPassword,
              onTap: () => _changePassword(context)),
          item(Icons.shopping_bag_outlined, l.myOrders, l.viewOrderHistory, const OrdersScreen()),
          item(Icons.location_on_outlined, l.myAddresses, l.manageAddresses, const MyAddressesScreen()),
          item(Icons.payment_outlined, l.paymentMethods, l.managePaymentOptions, const PaymentMethodsScreen()),
          const AdminDashboardMenuItem(),
          _section(l.preferences),
          ListenableBuilder(
            listenable: theme,
            builder: (_, _) => _Tile(
              icon: Icons.dark_mode_outlined,
              title: l.darkMode,
              subtitle: theme.isDarkMode ? l.darkAppearanceEnabled : l.lightAppearanceEnabled,
              trailing: Switch(value: theme.isDarkMode, onChanged: (v) => theme.toggleTheme(v)),
            ),
          ),
          ListenableBuilder(
            listenable: LocaleController.instance,
            builder: (_, _) {
              final code = LocaleController.instance.locale.languageCode;
              return _Tile(
                icon: Icons.language,
                title: l.language,
                subtitle: code == 'ar' ? l.arabic : l.english,
                trailing: DropdownButton<String>(
                  value: code,
                  underline: const SizedBox(),
                  items: [
                    DropdownMenuItem(value: 'en', child: Text(l.english)),
                    DropdownMenuItem(value: 'ar', child: Text(l.arabic)),
                  ],
                  onChanged: (v) {
                    if (v != null) LocaleController.instance.changeLocale(v);
                  },
                ),
              );
            },
          ),
          item(Icons.notifications_outlined, l.notifications, l.manageNotifications, const NotificationsScreen()),
          _section(l.support),
          item(Icons.help_outline, l.helpSupport, l.getHelpAccount, const HelpSupportScreen()),
          item(Icons.info_outline, l.aboutApp, l.learnAboutApp, const AboutAppScreen()),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
            label: Text(l.logout),
            style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          ),
          const SizedBox(height: 16),
          Text('${l.appTitle} v1.0.0', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
      padding: const EdgeInsetsDirectional.only(start: 4, top: 24, bottom: 12),
      child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)));

  void _changePassword(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final user = FirebaseAuth.instance.currentUser;
    final hasPassword = user?.providerData.any((p) => p.providerId == 'password') ?? false;
    if (user == null || user.email == null || !hasPassword) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(user?.email == null ? l.pleaseLoginAgain : l.accountNoEmailPassword)));
      return;
    }
    showDialog<void>(
        context: context, barrierDismissible: false, builder: (_) => _PasswordDialog(user: user));
  }

  Future<void> _logout(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l.logout),
        content: Text(l.logoutConfirmation),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(l.cancel)),
          TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(l.logout, style: const TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await FirebaseAuth.instance.signOut();
      if (!context.mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.logoutFailed)));
    }
  }
}

class _Tile extends StatelessWidget {
  const _Tile(
      {required this.icon,
      required this.title,
      required this.subtitle,
      this.onTap,
      this.trailing,
      this.color = AppColors.primaryColor});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.35),
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12), child: Icon(icon, color: color, size: 22)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle),
          trailing: trailing ?? const Icon(Icons.arrow_forward_ios, size: 15),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.user});
  final User user;
  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  // الترتيب: الحالية، الجديدة، التأكيد
  final _controllers = List.generate(3, (_) => TextEditingController());
  final _visible = [false, false, false];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context)!;
    final [current, next, confirm] = _controllers.map((c) => c.text).toList();
    final String? error = current.isEmpty || next.isEmpty || confirm.isEmpty
        ? l.fillAllFields
        : next.length < 6
            ? l.passwordMinLength
            : next != confirm
                ? l.passwordsDoNotMatch
                : current == next
                    ? l.newPasswordDifferent
                    : null;
    setState(() {
      _error = error;
      _loading = error == null;
    });
    if (error != null) return;

    try {
      await widget.user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: widget.user.email!, password: current));
      await widget.user.updatePassword(next);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text(l.passwordChangedSuccessfully)));
    } catch (e) {
      if (!mounted) return;
      final code = e is FirebaseAuthException ? e.code : '';
      setState(() {
        _loading = false;
        _error = switch (code) {
          'wrong-password' || 'invalid-credential' => l.incorrectCurrentPassword,
          'weak-password' => l.chooseStrongerPassword,
          'requires-recent-login' => l.pleaseLoginAgain,
          _ => l.somethingWentWrong,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final labels = [l.currentPassword, l.newPassword, l.confirmNewPassword];
    return PopScope(
      canPop: !_loading,
      child: AlertDialog(
        title: Text(l.changePassword),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: _controllers[i],
                  obscureText: !_visible[i],
                  decoration: appInput(context,
                      label: labels[i],
                      icon: Icons.lock_outline,
                      suffix: IconButton(
                          icon: Icon(_visible[i] ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _visible[i] = !_visible[i]))),
                ),
              ),
            if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
          ]),
        ),
        actions: [
          TextButton(onPressed: _loading ? null : () => Navigator.pop(context), child: Text(l.cancel)),
          FilledButton(
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(l.changePassword),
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
    _check();
  }

  Future<void> _check() async {
    try {
      final token = await FirebaseAuth.instance.currentUser?.getIdTokenResult(true);
      if (mounted) setState(() => _isAdmin = token?.claims?['admin'] == true);
    } catch (e) {
      debugPrint('Admin check failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdmin) return const SizedBox.shrink();
    final l = AppLocalizations.of(context)!;
    return _Tile(
      icon: Icons.admin_panel_settings_outlined,
      color: Colors.orange,
      title: l.adminDashboard,
      subtitle: l.manageStoreOrders,
      onTap: () => Navigator.pushNamed(context, AppRoutes.admin),
    );
  }
}