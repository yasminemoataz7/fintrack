import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/settings/settings_providers.dart';
import 'core/sync/sync_providers.dart';
import 'core/theme/app_theme.dart';
import 'core/validation/validators.dart';
import 'features/notifications/logic/notification_providers.dart';
import 'features/receipts/logic/receipt_providers.dart';
import 'features/recurring/logic/recurring_providers.dart';
import 'l10n/app_localizations.dart';

class FinTrackApp extends ConsumerWidget {
  const FinTrackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    //it has to start the bg jobs that need to be run at all time
    ref.watch(syncLifecycleProvider); // offline sync runs while signed in
    ref.watch(notificationCoordinatorProvider); // budget alerts + reminders (M3)
    ref.watch(recurringLifecycleProvider); // adds due recurring transactions
    ref.watch(receiptUploadLifecycleProvider); // uploads waiting receipt photos
    ref.watch(settingsPersistenceProvider); // saves theme + language (M4)
    final router = ref.watch(routerProvider); //btro7 3nd apptouter ashan tshof anhe creen tft7ha
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);


    //al widget de btwrap the whole app
    return MaterialApp.router(
      title: 'FinTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      // Read here because the language may come from the phone's settings.
      builder: (context, child) {
        Validators.l10n = AppLocalizations.of(context);
        return Localizations.localeOf(context).languageCode == 'ar'
            ? Theme(data: AppTheme.arabic(Theme.of(context).brightness), child: child!)
            : child!;
      },
    );
  }
}
