import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'data/repositories/customer_repository.dart';
import 'data/repositories/appointment_repository.dart';
import 'data/repositories/consent_form_repository.dart';
import 'data/repositories/inbox_repository.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/customers/bloc/customer_bloc.dart';
import 'features/appointments/bloc/appointment_bloc.dart';
import 'features/consent_forms/bloc/consent_form_bloc.dart';
import 'features/inbox/bloc/inbox_bloc.dart';
import 'features/inbox/bloc/inbox_event.dart';
import 'data/repositories/inventory_repository.dart';
import 'data/repositories/payment_repository.dart';
import 'features/inventory/bloc/inventory_bloc.dart';
import 'features/finance/bloc/payment_bloc.dart';
import 'features/auth/views/login_screen.dart';
import 'features/home/views/home_screen.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://qzchujgzsurrlgjwungd.supabase.co',
    publishableKey: 'sb_publishable_YFHkmAtvywJiQzwc0BikRw_6gUl8W_v',
  );

  runApp(const InkFlowApp());
}

class InkFlowApp extends StatelessWidget {
  const InkFlowApp({super.key});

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
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => AuthBloc()..add(const AuthCheckRequested()),
          ),
          BlocProvider(
            create: (context) => CustomerBloc(
              repository: context.read<CustomerRepository>(),
            )..add(const LoadCustomers()),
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
        ],
      child: MaterialApp(
        title: 'InkFlow',
        debugShowCheckedModeBanner: false,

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
        localeResolutionCallback: (deviceLocale, supportedLocales) {
          if (deviceLocale != null && deviceLocale.languageCode == 'tr') {
            return const Locale('tr');
          }
          return const Locale('en');
        },

        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF0D0D0D),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFBB86FC),
            secondary: Color(0xFF03DAC6),
            surface: Color(0xFF1E1E1E),
            error: Color(0xFFCF6679),
          ),
          fontFamily: 'Roboto',
        ),
        home: const _AuthGate(),
      ),
      ),
    );
  }
}

/// Decides which screen to show based on the current [AuthState].
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is Authenticated) {
          return const HomeScreen();
        }
        // For Initial, Loading, Unauthenticated, and AuthError
        // show the login screen.
        return const LoginScreen();
      },
    );
  }
}
