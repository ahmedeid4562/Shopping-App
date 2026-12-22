// lib/features/presentation/view/widgets/app_ui.dart
import 'package:flutter/material.dart';
import 'package:shopping_app/core/constants/app_colors.dart';

const kRadius = 16.0;

class AppButton extends StatelessWidget {
  const AppButton({super.key, required this.text, required this.onPressed, this.loading = false, this.outlined = false});
  final String text;
  final VoidCallback? onPressed;
  final bool loading, outlined;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius));
    const size = Size.fromHeight(54);
    const textStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
    final child = loading
        ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
        : Text(text);
    final action = loading ? null : onPressed;
    return outlined
        ? OutlinedButton(
            onPressed: action,
            style: OutlinedButton.styleFrom(minimumSize: size, shape: shape, textStyle: textStyle,
                foregroundColor: AppColors.primaryColor,
                side: const BorderSide(color: AppColors.primaryColor, width: 1.4)),
            child: child)
        : FilledButton(
            onPressed: action,
            style: FilledButton.styleFrom(minimumSize: size, shape: shape, textStyle: textStyle,
                backgroundColor: AppColors.primaryColor, foregroundColor: Colors.white),
            child: child);
  }
}

InputDecoration appInput(BuildContext context, {String? label, String? hint, required IconData icon, Widget? suffix}) {
  final colors = Theme.of(context).colorScheme;
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(kRadius), borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(icon, size: 22),
    suffixIcon: suffix,
    filled: true,
    fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.35),
    enabledBorder: border(colors.outlineVariant.withValues(alpha: 0.6)),
    focusedBorder: border(AppColors.primaryColor, 1.6),
  );
}

/// البانر المستخدم في الرئيسية وإنشاء الحساب
class AppBanner extends StatelessWidget {
  const AppBanner({super.key, required this.title, required this.subtitle});
  final String title, subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [AppColors.primaryColor, Color(0xFF7188FF)]),
      ),
      child: Stack(children: [
        PositionedDirectional(
            end: -24, bottom: -28,
            child: Icon(Icons.shopping_bag_rounded, size: 140, color: Colors.white.withValues(alpha: 0.14))),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 24, 70, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 23, height: 1.3, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(subtitle, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5)),
          ]),
        ),
      ]),
    );
  }
}

/// أسعار الـ API بالدولار. السعر التقريبي يوم 15 ديسمبر 2026
const kUsdToEgp = 54.3;
String formatEgp(num usd) => '${(usd * kUsdToEgp).toStringAsFixed(0)} ج.م';

/// منتجات المتجر (Firestore) متسعّرة بالمصري، ومنتجات الـ API بالدولار
String formatPrice(num price, {required bool isStoreProduct}) =>
    isStoreProduct ? '${price.toStringAsFixed(0)} ج.م' : formatEgp(price);