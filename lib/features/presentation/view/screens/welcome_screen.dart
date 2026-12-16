import 'package:flutter/material.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  int _currentPage = 1;

  void _nextPage() {
    if (_currentPage < 3) {
      setState(() => _currentPage++);
    }
  }

  Widget _buildOnboardingScreen({
    Key? key,
    required String image,
    required String title,
    required String description,
    required String buttonText,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Expanded(
            child: Image.asset(
              image,
              width: double.infinity,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildIndicator(_currentPage == 1),
              const SizedBox(width: 8),
              _buildIndicator(_currentPage == 2),
            ],
          ),
          const SizedBox(height: 24),
          _buildPrimaryButton(buttonText, _nextPage),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildPrimaryButton(String text, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildIndicator(bool isActive) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: isActive ? 28 : 9,
      height: 9,
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.primaryColor
            : Theme.of(context).colorScheme.outlineVariant,
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  Widget _buildWelcomeScreen() {
    final l = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return Padding(
      key: const ValueKey('welcome'),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Expanded(
            child: Image.asset(
              'assets/images/rafiki.png',
              width: double.infinity,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 25),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${l.welcomeTo}\n'),
                const TextSpan(text: 'Shop'),
                const TextSpan(
                  text: 'In',
                  style: TextStyle(color: AppColors.primaryColor),
                ),
              ],
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l.welcomeDescription,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              height: 1.5,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 40),
          _buildPrimaryButton(
            l.signup,
            () => Navigator.pushNamed(context, '/signup'),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: OutlinedButton(
              onPressed: () => Navigator.pushNamed(context, '/login'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryColor,
                side: const BorderSide(
                  color: AppColors.primaryColor,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                l.login,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return PopScope(
      // زرار الرجوع يرجّع للصفحة اللي قبلها بدل ما يقفل التطبيق
      canPop: _currentPage == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _currentPage--);
      },
      child: Scaffold(
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            switchInCurve: Curves.easeInOut,
            switchOutCurve: Curves.easeInOut,
            child: _currentPage == 3
                ? _buildWelcomeScreen()
                : _buildOnboardingScreen(
                    key: ValueKey(_currentPage),
                    image: _currentPage == 1
                        ? 'assets/images/onboarding_2.png'
                        : 'assets/images/onboarding_1.png',
                    title: _currentPage == 1
                        ? l.menOnboardingTitle
                        : l.womenOnboardingTitle,
                    description: _currentPage == 1
                        ? l.menOnboardingDescription
                        : l.womenOnboardingDescription,
                    buttonText: l.next,
                  ),
          ),
        ),
      ),
    );
  }
}