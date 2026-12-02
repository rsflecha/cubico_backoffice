import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/auth/presentation/passkey_widgets.dart';
import 'package:cubico_backoffice/features/auth/presentation/change_password_dialog.dart';
import 'package:cubico_backoffice/features/etsy/presentation/etsy_section.dart';
import 'package:cubico_backoffice/features/settings/presentation/widgets/push_tile.dart';
import 'package:cubico_backoffice/features/settings/presentation/widgets/users_section.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// A versão da app. Muda-a aqui quando publicares uma Release nova.
const appVersion = "0.3.4";

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider);
    final isPhone = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      appBar: AppBar(title: const Text("Definições")),
      body: ListView(
        padding: EdgeInsets.all(isPhone ? AppSpacing.md : AppSpacing.xl),
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _section(context, "A minha conta", [
                  ListTile(
                    leading: CircleAvatar(child: Text((user?.name ?? "?")[0])),
                    title: Text(user?.name ?? ""),
                    subtitle: Text(user?.email ?? ""),
                    trailing: Text(user?.isAdmin == true ? "Administrador" : "Colaborador"),
                  ),
                  // no modo demo não há palavra-passe para mudar
                  if (!ref.watch(demoModeProvider))
                    ListTile(
                      leading: const Icon(Icons.key_outlined),
                      title: const Text("Mudar palavra-passe"),
                      onTap: () => showChangePasswordDialog(context),
                    ),
                  // Face ID / impressão digital: só no site, e não no modo demo (não há servidor)
                  if (!ref.watch(demoModeProvider) && ref.watch(passkeysAvailableProvider))
                    const PasskeysTile(),
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Text("Terminar sessão"),
                    onTap: () => ref.read(sessionProvider.notifier).signOut(),
                  ),
                ]),
                // os avisos no telemóvel: só no site, só o administrador, e não no modo demo
                if (kIsWeb && user?.isAdmin == true && !ref.watch(demoModeProvider))
                  _section(context, "Avisos", const [PushTile()]),
                _section(context, "Utilizadores", const [UsersSection()]),
                // a ligação à Etsy é coisa do administrador (a API também o exige)
                if (user?.isAdmin == true) _section(context, "Lojas ligadas", const [EtsySection()]),
                _section(context, "Atalhos", [
                  ListTile(
                    leading: const Icon(Icons.calculate_outlined),
                    title: const Text("Custos e preços"),
                    subtitle: const Text("Energia, filamentos, embalagens, portes, taxas e margens"),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go("/costs"),
                  ),
                  ListTile(
                    leading: const Icon(Icons.folder_outlined),
                    title: const Text("Categorias dos produtos"),
                    subtitle: const Text("Criar, mudar o nome ou apagar, em Produtos"),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go("/products"),
                  ),
                ]),
                _section(context, "Sobre", [
                  const ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text("CubicoDesign3D Backoffice"),
                    subtitle: Text("Versão $appVersion"),
                  ),
                  const ListTile(
                    leading: Icon(Icons.science_outlined),
                    title: Text("Modo demo"),
                    subtitle: Text(
                      "Os dados são de exemplo e ficam só na memória: "
                          "desaparecem quando fechas a app.",
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Uma secção com título e um cartão com as linhas.
  Widget _section(BuildContext context, String title, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(child: Column(children: children)),
        ],
      ),
    );
  }
}