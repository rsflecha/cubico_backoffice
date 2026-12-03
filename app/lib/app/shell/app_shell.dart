import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/auth/presentation/change_password_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Uma secção do menu: o ramo do GoRouter (a "gaveta"), o ícone e o nome.
class _Section {
  const _Section(this.branch, this.icon, this.label, {this.costsOnly = false});

  final int
  branch; // a posição no StatefulShellRoute (0 = Dashboard … 7 = Stock)
  final IconData icon;
  final String label;
  final bool costsOnly; // só para quem pode ver custos (o administrador)
}

/// Todas as secções, pela ordem do menu. Os três menus (telemóvel, iPad, PC) leem daqui.
const _sections = [
  _Section(0, Icons.grid_view_outlined, "Início"),
  _Section(1, Icons.receipt_long_outlined, "Encomendas"),
  _Section(2, Icons.print_outlined, "Produção"),
  _Section(3, Icons.inventory_2_outlined, "Produtos"),
  _Section(7, Icons.inventory_outlined, "Stock"),
  _Section(4, Icons.people_outline, "Clientes"),
  _Section(5, Icons.calculate_outlined, "Custos e preços", costsOnly: true),
  _Section(6, Icons.settings_outlined, "Definições", costsOnly: true),
];

/// No telemóvel, o menu de baixo só tem lugar para estas; as outras vão para o "Mais".
const _phoneBarCount = 4;

/// A partir de que largura entra cada menu.
const _railWidth =
    600; // iPad ao alto, telemóvel deitado: barra lateral estreita
const _sidebarWidth = 900; // PC, iPad deitado: menu lateral completo

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider);
    final canSeeCosts = user?.canSeeCosts ?? false;
    final width = MediaQuery.sizeOf(context).width;
    // as secções que este utilizador pode ver (o colaborador não vê Custos nem Definições)
    final sections = [
      for (final s in _sections)
        if (canSeeCosts || !s.costsOnly) s,
    ];

    if (width < _railWidth) return _phone(context, ref, sections, user);
    if (width < _sidebarWidth) return _rail(context, ref, sections);
    return _sidebar(context, ref, user, canSeeCosts);
  }

  /// Telemóvel: menu de baixo com 4 secções + "Mais".
  Widget _phone(
    BuildContext context,
    WidgetRef ref,
    List<_Section> sections,
    AppUser? user,
  ) {
    final current = navigationShell.currentIndex;
    final inBar = sections.take(_phoneBarCount).toList();
    final inMore = sections.skip(_phoneBarCount).toList();
    // se a secção aberta não está no menu de baixo (ex.: Clientes), acende o "Mais"
    final barIndex = inBar.indexWhere((s) => s.branch == current);

    // nos telemóveis muito estreitos (320 px) cada botão tem ~64 px: nem a 11 px cabia
    final labelSize = MediaQuery.sizeOf(context).width < 360 ? 10.0 : 11.0;

    return Scaffold(
      body: navigationShell,
      // com 5 botões num ecrã de 375 px, cada um tem ~75 px: com as letras de origem,
      // "Encomendas" partia-se em duas linhas. A 11 px cabe numa só.
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarTheme.of(context).copyWith(
          // a partir da letra do tema (Manrope): este estilo substitui o do tema,
          // e um TextStyle sem família caía na letra do sistema
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => Theme.of(context).textTheme.labelMedium!.copyWith(
              fontSize: labelSize,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w600
                  : FontWeight.w400,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: barIndex == -1 ? inBar.length : barIndex,
          onDestinationSelected: (index) {
            if (index < inBar.length) {
              navigationShell.goBranch(inBar[index].branch);
            } else {
              _showMore(context, ref, inMore, user);
            }
          },
          destinations: [
            for (final s in inBar)
              NavigationDestination(icon: Icon(s.icon), label: s.label),
            const NavigationDestination(icon: Icon(Icons.menu), label: "Mais"),
          ],
        ),
      ),
    );
  }

  /// A folha do "Mais": as secções que não couberam em baixo, a conta e o terminar sessão.
  void _showMore(
    BuildContext context,
    WidgetRef ref,
    List<_Section> sections,
    AppUser? user,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final s in sections)
                ListTile(
                  leading: Icon(s.icon),
                  title: Text(s.label),
                  selected: navigationShell.currentIndex == s.branch,
                  onTap: () {
                    Navigator.pop(sheetContext); // fecha a folha
                    navigationShell.goBranch(s.branch);
                  },
                ),
              const Divider(),
              ListTile(
                leading: CircleAvatar(child: Text((user?.name ?? "?")[0])),
                title: Text(user?.name ?? ""),
                subtitle: Text(
                  user?.role == UserRole.admin
                      ? "Administrador"
                      : "Colaborador",
                ),
              ),
              // aqui e não só nas Definições: o colaborador não entra nas Definições
              if (!ref.read(demoModeProvider))
                ListTile(
                  leading: const Icon(Icons.key_outlined),
                  title: const Text("Mudar palavra-passe"),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    showChangePasswordDialog(context);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text("Terminar sessão"),
                onTap: () {
                  Navigator.pop(sheetContext);
                  ref.read(sessionProvider.notifier).signOut();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// iPad ao alto (e telemóvel deitado): barra lateral estreita, com todas as secções.
  Widget _rail(BuildContext context, WidgetRef ref, List<_Section> sections) {
    final railIndex = sections.indexWhere(
      (s) => s.branch == navigationShell.currentIndex,
    );
    const muted = AppColors.sidebarText;
    final labels = Theme.of(context).textTheme.labelMedium!;

    return Scaffold(
      body: Row(
        children: [
          // com o telemóvel deitado há pouca altura para 7 secções:
          // o LayoutBuilder + SingleChildScrollView deixam a barra deslizar em vez de "rebentar"
          LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: NavigationRail(
                    backgroundColor: AppColors.sidebar,
                    indicatorColor: AppColors.sidebarSelected,
                    labelType: NavigationRailLabelType.all,
                    selectedIconTheme: const IconThemeData(color: AppColors.sidebarAccent),
                    unselectedIconTheme: const IconThemeData(color: muted),
                    // a partir da letra do tema (Manrope): estes estilos substituem os do
                    // tema, e um TextStyle sem família caía na letra do sistema
                    selectedLabelTextStyle: labels.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    unselectedLabelTextStyle: labels.copyWith(
                      color: muted,
                      fontSize: 12,
                    ),
                    selectedIndex: railIndex == -1 ? null : railIndex,
                    onDestinationSelected: (index) =>
                        navigationShell.goBranch(sections[index].branch),
                    leading: Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                      child: Image.asset(
                        "assets/brand/icon-branco.png",
                        height: 32,
                      ),
                    ),
                    trailing: Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!ref.watch(demoModeProvider))
                                IconButton(
                                  tooltip: "Mudar palavra-passe",
                                  onPressed: () => showChangePasswordDialog(context),
                                  icon: const Icon(Icons.key_outlined, color: muted),
                                ),
                              IconButton(
                                tooltip: "Terminar sessão",
                                onPressed: () =>
                                    ref.read(sessionProvider.notifier).signOut(),
                                icon: const Icon(Icons.logout, color: muted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    destinations: [
                      for (final s in sections)
                        NavigationRailDestination(
                          icon: Icon(s.icon),
                          label: Text(s.label),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }

  /// PC e iPad deitado: o menu lateral completo, com a marca e a conta.
  Widget _sidebar(
    BuildContext context,
    WidgetRef ref,
    AppUser? user,
    bool canSeeCosts,
  ) {
    return Scaffold(
      body: Row(
        children: [
          // Material e não Container: o realce do rato e do toque (o "ink") desenha-se no
          // Material mais próximo; com um Container de cor por cima ficava escondido
          Material(
            color: AppColors.sidebar,
            child: SizedBox(
            width: 240,
            child: ListTileTheme(
              data: ListTileThemeData(
                textColor: AppColors.sidebarText,
                iconColor: AppColors.sidebarText,
                selectedColor: AppColors.sidebarAccent, // o item ativo a dourado, com o fundo mais claro por trás
                selectedTileColor: AppColors.sidebarSelected,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.medium,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Image.asset("assets/brand/icon-branco.png", height: 36),
                        SizedBox(width: 12),
                        // Expanded + reticências: com a letra grande o nome não cabe em 240 px
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              Text(
                                "CubicoDesign3D",
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.brand.copyWith(
                                  color: Colors.white,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                "Backoffice",
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: AppColors.sidebarText),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // o menu ocupa o espaço do meio e desliza se não couber (letra muito grande,
                    // acessibilidade); a marca fica em cima e a conta em baixo, sempre à vista
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.zero,
                        children: [
                    ListTile(
                      leading: Icon(Icons.grid_view_outlined),
                      title: Text("Dashboard"),
                      selected: navigationShell.currentIndex == 0,
                      onTap: () => navigationShell.goBranch(0),
                    ),
                    ListTile(
                      leading: Icon(Icons.receipt_long_outlined),
                      title: Text("Encomendas"),
                      selected: navigationShell.currentIndex == 1,
                      onTap: () => navigationShell.goBranch(1),
                    ),
                    ListTile(
                      leading: Icon(Icons.print_outlined),
                      title: Text("Produção"),
                      selected: navigationShell.currentIndex == 2,
                      onTap: () => navigationShell.goBranch(2),
                    ),
                    ListTile(
                      leading: Icon(Icons.inventory_2_outlined),
                      title: Text("Produtos"),
                      selected: navigationShell.currentIndex == 3,
                      onTap: () => navigationShell.goBranch(3),
                    ),
                    ListTile(
                      leading: Icon(Icons.inventory_outlined),
                      title: Text("Stock"),
                      selected: navigationShell.currentIndex == 7,
                      onTap: () => navigationShell.goBranch(7),
                    ),
                    ListTile(
                      leading: Icon(Icons.people_outline),
                      title: Text("Clientes"),
                      selected: navigationShell.currentIndex == 4,
                      onTap: () => navigationShell.goBranch(4),
                    ),
                    if (canSeeCosts)
                      ListTile(
                        leading: Icon(Icons.calculate_outlined),
                        title: Text("Custos e preços"),
                        selected: navigationShell.currentIndex == 5,
                        onTap: () => navigationShell.goBranch(5),
                      ),
                    if (canSeeCosts)
                      ListTile(
                        leading: Icon(Icons.settings_outlined),
                        title: Text("Definições"),
                        selected: navigationShell.currentIndex == 6,
                        onTap: () => navigationShell.goBranch(6),
                      ),
                        ],
                      ),
                    ),
                    const Divider(color: AppColors.sidebarLine),
                    const SizedBox(height: 12),
                    // tudo numa linha (decisão do Rui, 2026-12-03), com os botões compactos:
                    // com o tamanho normal (48 px cada) sobravam ~64 px para o texto e o
                    // «Administrador» partia-se em dois
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.sidebarLine,
                          child: Text(
                            (user?.name ?? "?")[0],
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ?? "",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                user?.role == UserRole.admin
                                    ? "Administrador"
                                    : "Colaborador",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.sidebarText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!ref.watch(demoModeProvider))
                          IconButton(
                            tooltip: "Mudar palavra-passe",
                            visualDensity: VisualDensity.compact,
                            onPressed: () => showChangePasswordDialog(context),
                            icon: const Icon(
                              Icons.key_outlined,
                              color: AppColors.sidebarText,
                            ),
                          ),
                        IconButton(
                          tooltip: "Terminar sessão",
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              ref.read(sessionProvider.notifier).signOut(),
                          icon: const Icon(
                            Icons.logout,
                            color: AppColors.sidebarText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            ),
          ),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}
