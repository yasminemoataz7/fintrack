import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../l10n/app_localizations.dart';
import '../data/group_models.dart';

/// Formats EGP in the app's current language.
String egpOf(BuildContext context, num amount) =>
    formatEgp(amount, locale: Localizations.localeOf(context).toLanguageTag());

/// Friendly, translated message for a group error.
String groupErrorText(BuildContext context, Object error) {
  final t = AppLocalizations.of(context);
  final code = switch (error) {
    GroupFailure(:final code) => code,
    // A connection error the repository didn't wrap is still "offline".
    SocketException() || TimeoutException() => GroupErrorCode.offline,
    _ => GroupErrorCode.unknown,
  };
  return switch (code) {
    GroupErrorCode.userNotFound => t.errUserNotFound,
    GroupErrorCode.alreadyMember => t.errAlreadyMember,
    GroupErrorCode.notAllowed => t.errNotAllowed,
    GroupErrorCode.offline => t.errOffline,
    GroupErrorCode.unknown => t.errGeneric,
  };
}

void showGroupError(BuildContext context, Object error) =>
    showErrorSnackBar(context, groupErrorText(context, error));

/// "You are owed / You owe / Settled up" in mint, red or grey.
(String, Color) balanceLook(BuildContext context, double balance) {
  final t = AppLocalizations.of(context);
  if (balance.abs() < 0.005) return (t.settledUp, Theme.of(context).colorScheme.onSurfaceVariant);
  if (balance > 0) return (t.youAreOwed(egpOf(context, balance)), AppColors.mint);
  return (t.youOwe(egpOf(context, -balance)), Theme.of(context).colorScheme.error);
}

/// Round avatar with the first letter of a name.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar(this.name, {super.key, this.radius = 18});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.mintSoft,
      foregroundColor: AppColors.ink,
      child: Text(letter, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

/// Outlined rounded card used across the group screens.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(14)});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: BorderSide(color: Theme.of(context).dividerTheme.color ?? AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      );
}
