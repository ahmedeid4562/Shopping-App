import 'package:flutter/material.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/features/presentation/view/widgets/app_ui.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final last = _page == 3;
    final image = switch (_page) { 1 => 'onboarding_2', 2 => 'onboarding_1', _ => 'rafiki' };
    final title = switch (_page) { 1 => l.menOnboardingTitle, 2 => l.womenOnboardingTitle, _ => '${l.welcomeTo} ShopIn' };
    final body = switch (_page) { 1 => l.menOnboardingDescription, 2 => l.womenOnboardingDescription, _ => l.welcomeDescription };

    return PopScope(
      canPop: _page == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _page--);
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      child: Column(key: ValueKey(_page), children: [
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.primaryColor.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(32),
                            ),
                            child: Image.asset('assets/images/$image.png', fit: BoxFit.contain),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(title, textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        Text(body, textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(height: 1.6, color: theme.colorScheme.onSurfaceVariant)),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 28),
                  if (!last) ...[
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (final i in [1, 2])
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: _page == i ? 28 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _page == i ? AppColors.primaryColor : theme.colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 24),
                    AppButton(text: l.next, onPressed: () => setState(() => _page++)),
                  ] else ...[
                    AppButton(text: l.signup, onPressed: () => Navigator.pushNamed(context, '/signup')),
                    const SizedBox(height: 12),
                    AppButton(text: l.login, outlined: true, onPressed: () => Navigator.pushNamed(context, '/login')),
                  ],
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}