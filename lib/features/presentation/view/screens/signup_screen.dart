import 'package:flutter/material.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/features/presentation/view/widgets/app_ui.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

import '../../../data/api/auth_api.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _authApi = AuthApi();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _isLoading = false;
  bool _showPassword = false;
  bool _showConfirm = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _signup() async {
    if (_isLoading) return;
    final l = AppLocalizations.of(context)!;
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty || _confirm.text.isEmpty) {
      return _showMessage(l.pleaseFillAllFields);
    }
    if (!email.contains('@') || !email.contains('.')) return _showMessage(l.enterValidEmail);
    if (password.length < 6) return _showMessage(l.passwordMinLength);
    if (password != _confirm.text) return _showMessage(l.passwordsDoNotMatch);

    setState(() => _isLoading = true);
    try {
      await _authApi.signUp(name: name, email: email, password: password);
      if (!mounted) return;
      await _showVerificationDialog(email);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (mounted) _showMessage(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showVerificationDialog(String email) {
    final l = AppLocalizations.of(context)!;
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.mark_email_read_outlined, color: AppColors.primaryColor, size: 55),
        title: Text(l.verifyYourEmail, textAlign: TextAlign.center),
        content: Text(l.verificationEmailInstructions(email), textAlign: TextAlign.center),
        actions: [AppButton(text: l.gotIt, onPressed: () => Navigator.pop(dialogContext))],
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  Widget _field(TextEditingController controller, String label, String hint, IconData icon,
      {TextInputType? keyboard, bool obscure = false, VoidCallback? onToggle, bool isLast = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        textCapitalization: controller == _name ? TextCapitalization.words : TextCapitalization.none,
        obscureText: obscure,
        textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
        onSubmitted: isLast ? (_) => _signup() : null,
        decoration: appInput(context,
            label: label,
            hint: hint,
            icon: icon,
            suffix: onToggle == null
                ? null
                : IconButton(
                    onPressed: onToggle,
                    icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l.signup), centerTitle: true),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppBanner(title: l.joinShoppingApp, subtitle: l.createAccountDescription),
                  const SizedBox(height: 28),
                  _field(_name, l.fullName, l.enterFullName, Icons.person_outline),
                  _field(_email, l.emailAddress, l.enterYourEmail, Icons.email_outlined,
                      keyboard: TextInputType.emailAddress),
                  _field(_password, l.password, l.createPassword, Icons.lock_outline,
                      obscure: !_showPassword,
                      onToggle: () => setState(() => _showPassword = !_showPassword)),
                  _field(_confirm, l.confirmPassword, l.confirmYourPassword, Icons.lock_outline,
                      obscure: !_showConfirm,
                      onToggle: () => setState(() => _showConfirm = !_showConfirm),
                      isLast: true),
                  const SizedBox(height: 8),
                  AppButton(text: l.signup, loading: _isLoading, onPressed: _signup),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(l.alreadyHaveAccount, style: TextStyle(color: colors.onSurfaceVariant)),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(l.login,
                            style: const TextStyle(color: AppColors.primaryColor, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}