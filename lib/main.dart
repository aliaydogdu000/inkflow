import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'core/config/app_config.dart';
import 'core/services/analytics_service.dart';
import 'core/services/push_notification_service.dart';
import 'data/repositories/customer_repository.dart';
import 'data/repositories/appointment_repository.dart';
import 'data/repositories/artist_repository.dart';
import 'data/repositories/consent_form_repository.dart';
import 'data/repositories/device_token_repository.dart';
import 'data/repositories/expense_repository.dart';
import 'data/repositories/payout_repository.dart';
import 'data/repositories/day_closing_repository.dart';
import 'data/repositories/change_request_repository.dart';
import 'data/repositories/audit_repository.dart';
import 'data/repositories/location_repository.dart';
import 'data/repositories/service_repository.dart';
import 'data/repositories/inbox_repository.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/customers/bloc/customer_bloc.dart';
import 'features/appointments/bloc/appointment_bloc.dart';
import 'features/staff/bloc/staff_bloc.dart';
import 'features/consent_forms/bloc/consent_form_bloc.dart';
import 'features/inbox/bloc/inbox_bloc.dart';
import 'features/inbox/bloc/inbox_event.dart';
import 'data/repositories/inventory_repository.dart';
import 'data/repositories/payment_repository.dart';
import 'data/repositories/studio_repository.dart';
import 'data/repositories/subscription_repository.dart';
import 'features/inventory/bloc/inventory_bloc.dart';
import 'features/finance/bloc/expense_bloc.dart';
import 'features/settings/bloc/service_bloc.dart';
import 'features/finance/bloc/payment_bloc.dart';
import 'features/finance/bloc/payout_bloc.dart';
import 'features/finance/bloc/day_closing_bloc.dart';
import 'features/appointments/bloc/change_request_bloc.dart';
import 'features/settings/bloc/location_cubit.dart';
import 'features/finance/bloc/reports_bloc.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/bloc/locale_cubit.dart';
import 'features/settings/bloc/studio_bloc.dart';
import 'features/settings/bloc/theme_cubit.dart';
import 'features/subscription/bloc/subscription_bloc.dart';
import 'features/subscription/views/paywall_screen.dart';
import 'features/auth/views/login_screen.dart';
import 'features/home/views/home_screen.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );

  // Config files (GoogleService-Info.plist / google-services.json) are in the
  // repo, but a misconfigured or revoked Firebase project must still not stop
  // the app from starting — push and crash reporting are both best-effort.
  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (_) {}

  final analytics = AnalyticsService();
  if (firebaseReady) {
    await _setUpCrashReporting();
    await analytics.setEnabled();
  }

  runApp(InkFlowApp(analytics: analytics));
}

/// Routes uncaught errors to Crashlytics.
///
/// Off in dev builds on purpose: crashes produced while developing would
/// otherwise mix into the same dashboard as real tester reports and make the
/// numbers meaningless.
///
/// Two handlers are needed and they catch different things —
/// [FlutterError.onError] covers errors thrown inside the framework (build,
/// layout, paint), while [PlatformDispatcher.instance.onError] catches
/// uncaught asynchronous errors that never reach the framework at all.
Future<void> _setUpCrashReporting() async {
  try {
    final crashlytics = FirebaseCrashlytics.instance;
    await crashlytics.setCrashlyticsCollectionEnabled(AppConfig.isProd);
    if (!AppConfig.isProd) return;

    FlutterError.onError = crashlytics.recordFlutterFatalError;

    PlatformDispatcher.instance.onError = (error, stack) {
      crashlytics.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (_) {
    // Never let reporting setup be the thing that breaks startup.
  }
}

class InkFlowApp extends StatelessWidget {
  const InkFlowApp({super.key, required this.analytics});

  final AnalyticsService analytics;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<CustomerRepository>(
          create: (_) => CustomerRepository(),
        ),
        RepositoryProvider<AppointmentRepository>(
          create: (_) => AppointmentRepository(),
        ),
        RepositoryProvider<ArtistRepository>(
          create: (_) => ArtistRepository(),
        ),
        RepositoryProvider<ConsentFormRepository>(
          create: (_) => ConsentFormRepository(),
        ),
        RepositoryProvider<InboxRepository>(
          create: (_) => InboxRepository(),
        ),
        RepositoryProvider<InventoryRepository>(
          create: (_) => InventoryRepository(),
        ),
        RepositoryProvider<PaymentRepository>(
          create: (_) => PaymentRepository(),
        ),
        RepositoryProvider<StudioRepository>(
          create: (_) => StudioRepository(),
        ),
        RepositoryProvider<SubscriptionRepository>(
          create: (_) => SubscriptionRepository(),
        ),
        RepositoryProvider<AnalyticsService>.value(value: analytics),
        RepositoryProvider<ServiceRepository>(
          create: (_) => ServiceRepository(),
        ),
        RepositoryProvider<ExpenseRepository>(
          create: (_) => ExpenseRepository(),
        ),
        RepositoryProvider<PayoutRepository>(
          create: (_) => PayoutRepository(),
        ),
        RepositoryProvider<DayClosingRepository>(
          create: (_) => DayClosingRepository(),
        ),
        RepositoryProvider<ChangeRequestRepository>(
          create: (_) => ChangeRequestRepository(),
        ),
        RepositoryProvider<AuditRepository>(
          create: (_) => AuditRepository(),
        ),
        RepositoryProvider<LocationRepository>(
          create: (_) => LocationRepository(),
        ),
        RepositoryProvider<DeviceTokenRepository>(
          create: (_) => DeviceTokenRepository(),
        ),
        RepositoryProvider<PushNotificationService>(
          create: (context) => PushNotificationService(
            repository: context.read<DeviceTokenRepository>(),
          ),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => AuthBloc(
              pushService: context.read<PushNotificationService>(),
            )..add(const AuthCheckRequested()),
          ),
          BlocProvider(
            create: (context) => CustomerBloc(
              repository: context.read<CustomerRepository>(),
            )..add(const LoadCustomers()),
          ),
          BlocProvider(
            create: (context) => StaffBloc(
              repository: context.read<ArtistRepository>(),
            )..add(const LoadArtists()),
          ),
          BlocProvider(
            create: (context) => AppointmentBloc(
              repository: context.read<AppointmentRepository>(),
            )..add(LoadAppointments(DateTime.now())),
          ),
          BlocProvider(
            create: (context) => ConsentFormBloc(
              repository: context.read<ConsentFormRepository>(),
            ),
          ),
          BlocProvider(
            create: (context) => InboxBloc(
              inboxRepository: context.read<InboxRepository>(),
              customerRepository: context.read<CustomerRepository>(),
              appointmentRepository: context.read<AppointmentRepository>(),
            )..add(const LoadRequests()),
          ),
          BlocProvider(
            create: (context) => InventoryBloc(
              inventoryRepository: context.read<InventoryRepository>(),
            )..add(const LoadInventory()),
          ),
          BlocProvider(
            create: (context) => PaymentBloc(
              paymentRepository: context.read<PaymentRepository>(),
            ),
          ),
          // Lazy: yalnızca Ayarlar > Hizmetler açıldığında ve randevu formu
          // seçiciyi doldururken yükleniyor.
          BlocProvider(
            create: (context) => ServiceBloc(
              repository: context.read<ServiceRepository>(),
            ),
          ),
          // Lazy like the reports bloc: expenses are only fetched when the
          // Finance tab's Expenses view is first opened.
          BlocProvider(
            create: (context) => ExpenseBloc(
              expenseRepository: context.read<ExpenseRepository>(),
            ),
          ),
          // Loaded after sign-in (below); branch pickers read it everywhere.
          BlocProvider(
            create: (context) => LocationCubit(
              repository: context.read<LocationRepository>(),
            ),
          ),
          // Loaded after sign-in (below) and on entering Calendar / Inbox.
          BlocProvider(
            create: (context) => ChangeRequestBloc(
              repository: context.read<ChangeRequestRepository>(),
            ),
          ),
          // Lazy: closings are fetched when the Payments view first builds.
          BlocProvider(
            create: (context) => DayClosingBloc(
              repository: context.read<DayClosingRepository>(),
            ),
          ),
          // Lazy like the expense bloc: hakediş is fetched when the Finance
          // shell first builds its Payouts view.
          BlocProvider(
            create: (context) => PayoutBloc(
              payoutRepository: context.read<PayoutRepository>(),
              artistRepository: context.read<ArtistRepository>(),
            ),
          ),
          // Lazy: nothing is fetched until the Finance Overview tab first
          // dispatches LoadReports.
          BlocProvider(
            create: (context) => ReportsBloc(
              paymentRepository: context.read<PaymentRepository>(),
              appointmentRepository: context.read<AppointmentRepository>(),
              artistRepository: context.read<ArtistRepository>(),
              expenseRepository: context.read<ExpenseRepository>(),
              payoutRepository: context.read<PayoutRepository>(),
            ),
          ),
          BlocProvider(
            create: (context) => SubscriptionBloc(
              studioRepository: context.read<StudioRepository>(),
              subscriptionRepository: context.read<SubscriptionRepository>(),
            ),
          ),
          BlocProvider(
            create: (context) => StudioBloc(
              repository: context.read<StudioRepository>(),
            ),
          ),
          BlocProvider(create: (_) => ThemeCubit()),
          BlocProvider(create: (_) => LocaleCubit()),
        ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return BlocBuilder<LocaleCubit, Locale?>(
            builder: (context, localeOverride) {
              return MaterialApp(
                title: 'InkFlow',
                debugShowCheckedModeBanner: false,
                // Otomatik ekran görüntüleme olayları.
                navigatorObservers: [analytics.observer],

                // ── Localization ──
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                ],
                supportedLocales: const [
                  Locale('en'),
                  Locale('tr'),
                ],
                // Explicit in-app choice wins; null falls through to the
                // device-language resolution below (pre-existing behavior).
                locale: localeOverride,
                localeResolutionCallback: (deviceLocale, supportedLocales) {
                  if (deviceLocale != null && deviceLocale.languageCode == 'tr') {
                    return const Locale('tr');
                  }
                  return const Locale('en');
                },

                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: themeMode,

                // Corner ribbon on dev builds. Cheap insurance against the
                // classic mistake of demoing — or worse, writing test data —
                // against the production backend without noticing.
                builder: AppConfig.isDev
                    ? (context, child) => Banner(
                          message: 'DEV',
                          location: BannerLocation.topEnd,
                          color: Colors.deepOrange,
                          child: child ?? const SizedBox.shrink(),
                        )
                    : null,
                home: const _AppGate(),
              );
            },
          );
        },
      ),
      ),
    );
  }
}

/// Single lock point of the app.
///
/// Decision chain (see PROJECT_MASTER_GUIDELINES.md §4.2):
///   Unauthenticated              → LoginScreen
///   Authenticated + Unknown      → SplashScreen (entitlement resolving)
///   Authenticated + Trial/Active → HomeScreen
///   Authenticated + Expired      → PaywallScreen (all tabs locked)
class _AppGate extends StatelessWidget {
  const _AppGate();

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          previous.runtimeType != current.runtimeType,
      listener: (context, state) {
        final subscriptionBloc = context.read<SubscriptionBloc>();
        if (state is Authenticated) {
          subscriptionBloc.add(const SubscriptionCheckRequested());
          // Blocs live above this gate for the whole app lifetime, so their
          // caches survive sign-out. Without these reloads, signing into a
          // different account kept showing the previous session's data
          // (stale staff list, wrong isOwner → Finance tab visible to a
          // plain artist, previous studio's customers, ...).
          context.read<StaffBloc>().add(const LoadArtists());
          context.read<CustomerBloc>().add(const LoadCustomers());
          context.read<AppointmentBloc>().add(LoadAppointments(DateTime.now()));
          context.read<InboxBloc>().add(const LoadRequests());
          context.read<ChangeRequestBloc>().add(const LoadChangeRequests());
          context.read<LocationCubit>().load();
          context.read<InventoryBloc>().add(const LoadInventory());
          context.read<StudioBloc>().add(const LoadStudio());
          final l10n = AppLocalizations.of(context)!;
          context.read<PushNotificationService>().initialize(
                channelName: l10n.notificationChannelName,
                channelDescription: l10n.notificationChannelDescription,
              );
        } else if (state is Unauthenticated) {
          subscriptionBloc.add(const SubscriptionResetRequested());
        }
      },
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, authState) {
          if (authState is! Authenticated) {
            // For Initial, Loading, Unauthenticated, and AuthError
            // show the login screen.
            return const LoginScreen();
          }
          return BlocBuilder<SubscriptionBloc, SubscriptionState>(
            builder: (context, subscriptionState) {
              return switch (subscriptionState) {
                SubscriptionTrial() ||
                SubscriptionActive() =>
                  const HomeScreen(),
                SubscriptionExpired() => const PaywallScreen(),
                SubscriptionCheckFailed() => const _SubscriptionRetryScreen(),
                _ => const _SplashScreen(),
              };
            },
          );
        },
      ),
    );
  }
}

/// Shown while the subscription entitlement is being resolved.
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

/// Shown when the entitlement check failed (e.g. no network).
class _SubscriptionRetryScreen extends StatelessWidget {
  const _SubscriptionRetryScreen();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 56,
              color: colors.onSurfaceAt(0.4),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.subscriptionCheckFailed,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceAt(0.7)),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context
                  .read<SubscriptionBloc>()
                  .add(const SubscriptionCheckRequested()),
              child: Text(l10n.retry),
            ),
            TextButton(
              onPressed: () =>
                  context.read<AuthBloc>().add(const SignOutRequested()),
              child: Text(
                l10n.signOut,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.error),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
