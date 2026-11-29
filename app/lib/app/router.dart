import 'package:cubico_backoffice/app/shell/app_shell.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/auth/presentation/login_screen.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_screen.dart';
import 'package:cubico_backoffice/features/customers/presentation/customer_detail_screen.dart';
import 'package:cubico_backoffice/features/customers/presentation/customer_form_screen.dart';
import 'package:cubico_backoffice/features/customers/presentation/customers_screen.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/dashboard_screen.dart';
import 'package:cubico_backoffice/features/etsy/presentation/etsy_listings_check_screen.dart';
import 'package:cubico_backoffice/features/orders/presentation/create_order_screen.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_screen.dart';
import 'package:cubico_backoffice/features/production/presentation/production_screen.dart';
import 'package:cubico_backoffice/features/products/presentation/products_screen.dart';
import 'package:cubico_backoffice/features/settings/presentation/settings_screen.dart';
import 'package:cubico_backoffice/features/stock/presentation/filament_stock_screen.dart';
import 'package:cubico_backoffice/features/stock/presentation/stock_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cubico_backoffice/features/orders/presentation/order_detail_screen.dart';
import 'package:cubico_backoffice/features/products/presentation/product_form_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // a "campainha": toca sempre que a sessão muda (entrar ou sair)
  final sessionChanges = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (previous, next) => sessionChanges.value++);
  ref.onDispose(sessionChanges.dispose);
  return GoRouter(
    initialLocation: "/dashboard",
    refreshListenable: sessionChanges,
    // um endereço que não existe (um link errado na web: /#/xpto): página em português
    // com o caminho de volta, em vez do ecrã de erro do GoRouter (em inglês)
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text("Página não encontrada")),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Esta página não existe."),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.go("/dashboard"),
              child: const Text("Ir para o Dashboard"),
            ),
          ],
        ),
      ),
    ),
    redirect: (context, state) {
      final user = ref.read(sessionProvider);
      final atLogin = state.matchedLocation == "/login";

      // sem sessão: só se pode estar no login
      if (user == null) return atLogin ? null : "/login";
      // com sessão: o login já não faz sentido
      if (atLogin) return "/dashboard";

      // secções só do administrador
      const adminOnly = ["/costs", "/settings"];
      if (!user.canSeeCosts && adminOnly.any((p) => state.matchedLocation.startsWith(p))) {
        return "/dashboard";
      }
      return null; // pode passar
    },
    routes: [
      GoRoute(
        path: "/login",
        builder: (context, state) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: "/dashboard",
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: "/orders",
                builder: (context, state) => const OrdersScreen(),
                routes: [
                  GoRoute(
                    path: "new", // fica /orders/new
                    builder: (context, state) => const CreateOrderScreen(),
                  ),
                  GoRoute(
                    path: ":id", // fica /orders/1
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters["id"]!);
                      return OrderDetailScreen(orderId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: "/production",
                builder: (context, state) => const ProductionScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: "/products",
                builder: (context, state) => const ProductsScreen(),
                routes: [
                  GoRoute(
                    path: "new", // fica /products/new
                    builder: (context, state) => const ProductFormScreen(),
                  ),
                  GoRoute(
                    path: ":id", // fica /products/3, /products/7...
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters["id"]!);
                      return ProductFormScreen(productId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: "/customers",
                builder: (context, state) => const CustomersScreen(),
                routes: [
                  GoRoute(
                    path: "new", // /customers/new
                    builder: (context, state) => const CustomerFormScreen(),
                  ),
                  GoRoute(
                    path: ":id", // /customers/1
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters["id"]!);
                      return CustomerDetailScreen(customerId: id);
                    },
                    routes: [
                      GoRoute(
                        path: "edit", // /customers/1/edit
                        builder: (context, state) {
                          final id = int.parse(state.pathParameters["id"]!);
                          return CustomerFormScreen(customerId: id);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: "/costs",
                builder: (context, state) =>
                    CostsScreen(initialTab: CostsScreen.tabFromQuery(state.uri.queryParameters["tab"])),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: "/settings",
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: "etsy-skus", // /settings/etsy-skus (só o administrador, pelo redirect)
                    builder: (context, state) => const EtsyListingsCheckScreen(),
                  ),
                ],
              ),
            ],
          ),
          // no fim, para não renumerar os outros ramos (o menu tem a sua própria ordem)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: "/stock",
                builder: (context, state) => const StockScreen(),
                routes: [
                  GoRoute(
                    path: ":id", // /stock/1
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters["id"]!);
                      return FilamentStockScreen(filamentId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
