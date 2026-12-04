import 'package:go_router/go_router.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/core/widgets/shell_pop_scope.dart';
import 'package:punto_venta_app/core/widgets/sidebar/sidebar.dart';
import 'package:punto_venta_app/features/auth/prensetation/bloc/auth_bloc.dart';
import 'package:punto_venta_app/features/auth/prensetation/bloc/auth_event.dart';
import 'package:punto_venta_app/features/auth/prensetation/bloc/auth_state.dart';
import 'package:punto_venta_app/features/auth/prensetation/pages/company_selection_page.dart';
import 'package:punto_venta_app/features/auth/prensetation/pages/credentials_page.dart';
import 'package:punto_venta_app/features/auth/prensetation/pages/login_page.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/bloc/pvs_registration_bloc.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/bloc/pvs_registration_event.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/pages/user_registration_page.dart';
import 'package:punto_venta_app/features/auth/domain/entities/user.dart';
import 'package:punto_venta_app/features/pos/presentation/pages/pending_settlements_page.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/settlements/settlements_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/pages/pos_main_page.dart';
import 'package:punto_venta_app/features/pos/presentation/pages/reports_page.dart';
import 'package:punto_venta_app/features/pos/presentation/pages/product_labels_page.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/reports/reports_bloc.dart';
import 'package:punto_venta_app/features/splash/presentation/pages/splash_page.dart';
import 'package:punto_venta_app/features/stock/presentation/pages/stock_management_page.dart';
import 'package:punto_venta_app/injection_container.dart' as di;
import 'route_paths.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/supplier_payments/supplier_payments_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/supplier_payments/supplier_payments_event.dart';
import 'package:punto_venta_app/features/pos/presentation/pages/supplier_payments_page.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/cash_register/cash_register_cubit.dart';
import 'package:punto_venta_app/features/app_update/presentation/widgets/android_play_update_host.dart';
import 'package:punto_venta_app/features/customer_display/presentation/customer_display_shell_controller.dart';
import 'package:punto_venta_app/features/store/presentation/pages/store_webview_page.dart';

class AppRouter {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  /// Navigator anidado del [ShellRoute] (páginas con sidebar).
  static final GlobalKey<NavigatorState> shellNavigatorKey =
      GlobalKey<NavigatorState>();

  static final GoRouter router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: RoutePaths.splash,
    routes: [
      // Auth routes (sin sidebar)
      GoRoute(
        path: RoutePaths.splash,
        builder: (BuildContext context, GoRouterState state) {
          return const SplashPage();
        },
      ),
      GoRoute(
        path: RoutePaths.login,
        builder: (BuildContext context, GoRouterState state) {
          return const LoginPage();
        },
      ),
      GoRoute(
        path: RoutePaths.companySelection,
        builder: (context, state) => const CompanySelectionPage(),
      ),
      GoRoute(
        path: RoutePaths.credentials,
        builder: (context, state) {
          try {
            AppLogger.info(
              'Ruta credentials extraType=${state.extra.runtimeType} extra=${state.extra}',
            );
            final extra = Map<String, dynamic>.from(state.extra as Map);
            final rawCompanyId = extra['companyId'];
            return CredentialsPage(
              email: extra['email'] as String,
              companyId: rawCompanyId is int
                  ? rawCompanyId
                  : int.parse(rawCompanyId.toString()),
              companyName: extra['companyName'] as String,
            );
          } catch (e, stackTrace) {
            AppLogger.error(
                'Fallo al construir CredentialsPage', e, stackTrace);
            rethrow;
          }
        },
      ),

      // Main app routes (con sidebar)
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) {
          return MainLayoutShell(
            currentRoute: state.matchedLocation,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: RoutePaths.pos,
            builder: (BuildContext context, GoRouterState state) {
              // PosMainPage maneja el back (cierra confirmation panel / diálogo salir).
              return BlocProvider(
                create: (_) => di.sl<CashRegisterCubit>()..fetchStatus(),
                child: const PosMainPage(),
              );
            },
          ),
          GoRoute(
            path: RoutePaths.stock,
            builder: (BuildContext context, GoRouterState state) {
              return const ShellPopScope(child: StockManagementPage());
            },
          ),
          GoRoute(
            path: RoutePaths.reports,
            builder: (BuildContext context, GoRouterState state) {
              return ShellPopScope(
                child: BlocProvider(
                  create: (_) => di.sl<ReportsBloc>(),
                  child: const ReportsPage(),
                ),
              );
            },
          ),
          GoRoute(
            path: RoutePaths.productLabels,
            builder: (BuildContext context, GoRouterState state) {
              return const ShellPopScope(child: ProductLabelsPage());
            },
          ),
          GoRoute(
            path: RoutePaths.userRegistration,
            builder: (BuildContext context, GoRouterState state) {
              return ShellPopScope(
                child: BlocProvider(
                  create: (_) => di.sl<PvsRegistrationBloc>()
                    ..add(const PreloadPvsRegistrationFiscalDataRequested()),
                  child: const UserRegistrationPage(),
                ),
              );
            },
          ),
          GoRoute(
            path: RoutePaths.pendingSettlements,
            builder: (BuildContext context, GoRouterState state) {
              return ShellPopScope(
                child: BlocProvider(
                  create: (_) => di.sl<SettlementsBloc>(),
                  child: const PendingSettlementsPage(),
                ),
              );
            },
          ),
          GoRoute(
            path: RoutePaths.supplierPayments,
            builder: (BuildContext context, GoRouterState state) {
              return ShellPopScope(
                child: BlocProvider(
                  create: (_) =>
                      di.sl<SupplierPaymentsBloc>()..add(LoadSuppliersEvent()),
                  child: const SupplierPaymentsPage(),
                ),
              );
            },
          ),
          GoRoute(
            path: RoutePaths.store,
            builder: (BuildContext context, GoRouterState state) {
              return const StoreWebViewPage();
            },
          ),
          GoRoute(
            path: RoutePaths.settings,
            builder: (BuildContext context, GoRouterState state) {
              // TODO: Crear SettingsPage
              return const ShellPopScope(
                child: Scaffold(
                  body: Center(child: Text('Configuración - Próximamente')),
                ),
              );
            },
          ),
        ],
      ),
    ],
  );
}

/// Shell wrapper que provee el MainLayout con sidebar
class MainLayoutShell extends StatelessWidget {
  final String currentRoute;
  final Widget child;

  const MainLayoutShell({
    super.key,
    required this.currentRoute,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        final user = authState is AuthAuthenticated ? authState.user : null;
        final isAdmin = user?.role == UserRole.admin;

        return AndroidPlayUpdateHost(
          child: CustomerDisplayShellController(
            currentRoute: currentRoute,
            child: MainLayout(
              currentRoute: currentRoute,
              isAdmin: isAdmin,
              onLogout: () {
                context.read<AuthBloc>().add(LogoutEvent());
                context.go(RoutePaths.login);
              },
              child: child,
            ),
          ),
        );
      },
    );
  }
}
