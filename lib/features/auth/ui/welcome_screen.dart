import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/illustration.dart';
import '../../../l10n/app_localizations.dart';

/// First screen a signed-out user sees: logo, illustration,
/// "Your Personal Finance Assistant" and a round arrow button.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ink = Theme.of(context).colorScheme.onSurface;
    final headline = Theme.of(context).textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          height: 1.3,
        );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 32),
              const BrandLogo(),
              const Spacer(),
              const Illustration(
                asset: 'assets/illustrations/welcome.png',
                icons: [
                  Icons.account_balance_wallet_outlined,
                  Icons.payments_outlined,
                  Icons.attach_money,
                  Icons.payments_outlined,
                  Icons.savings_outlined,
                ],
                height: 240,
              ),
              const SizedBox(height: 40),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  Text(t.welcomeTitleStart, style: headline),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        t.welcomeTitleHighlight,
                        style: headline?.copyWith(color: AppColors.mint),
                      ),
                      Swoosh(width: 96, color: ink, strokeWidth: 1.6),
                    ],
                  ),
                ],
              ),
              Text(t.welcomeTitleEnd, style: headline),
              const Spacer(),
              _NextButton(
                key: const Key('welcome-next'),
                onTap: () => context.go(Routes.signUp),
              ),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mint circle with a lighter ring and an arrow.
class _NextButton extends StatelessWidget {
  const _NextButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? AppColors.mint.withValues(alpha: 0.2) : AppColors.mintSoft,
      ),
      child: Material(
        color: AppColors.mint,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const SizedBox.square(
            dimension: 60,
            child: Icon(Icons.arrow_forward, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
