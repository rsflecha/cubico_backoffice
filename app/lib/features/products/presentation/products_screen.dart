import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/api/api_exception.dart';
import 'package:cubico_backoffice/features/products/domain/product.dart';
import 'package:cubico_backoffice/features/products/presentation/product_labels.dart';
import 'package:cubico_backoffice/features/products/presentation/products_providers.dart';
import 'package:cubico_backoffice/features/products/presentation/widgets/category_dialog.dart';
import 'package:cubico_backoffice/features/products/presentation/widgets/product_photo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';

class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Olha para a placa e recebe a "caixa" com o estado da lista.
    final products = ref.watch(productsProvider);
    final categories = ref.watch(productCategoriesProvider).value ?? [];
    final selected = ref.watch(selectedCategoryProvider);
    final canSeeCosts = ref.watch(sessionProvider)?.canSeeCosts ?? false;
    final isPhone = MediaQuery.sizeOf(context).width < 600;

    // As três ações das categorias. Estão aqui, em funções, para servirem
    // tanto aos chips (computador) como aos botões ao lado do menu (telemóvel).

    /// Cria uma categoria nova.
    Future<void> newCategory() async {
      // 1. abre a janela e espera pela resposta
      // (com os códigos já usados, a janela sugere o código do SKU e deixa corrigi-lo)
      final input = await showDialog<CategoryInput>(
        context: context,
        builder: (context) => CategoryDialog(takenCodes: categories.map((c) => c.code)),
      );

      // 2. se cancelou ou deixou vazio, não faz nada
      if (input == null || input.name.trim().isEmpty) return;
      // depois do await da janela, o ecrã pode já ter fechado
      if (!context.mounted) return;

      // 3. pede ao balcão para criar (se falhar, mostra o erro e pára)
      final ok = await _tryCategory(
        context,
        () => ref
            .read(productCategoryRepositoryProvider)
            .create(name: input.name.trim(), code: input.code),
      );
      if (!ok) return;

      // 4. diz ao Riverpod que a lista mudou, para a ir buscar outra vez
      ref.invalidate(productCategoriesProvider);
    }

    /// Muda o nome (e, se ainda não tiver produtos, o código) da categoria escolhida.
    Future<void> editCategory() async {
      // a categoria escolhida, completa
      final category = categories.firstWhere((c) => c.id == selected);

      // o código está nos SKU dos produtos: só se pode mudar enquanto não houver nenhum
      final allProducts = await ref.read(productsProvider.future);
      final hasProducts = allProducts.any((p) => p.categoryId == category.id);
      if (!context.mounted) return;

      final input = await showDialog<CategoryInput>(
        context: context,
        builder: (context) => CategoryDialog(
          title: "Editar categoria",
          confirmLabel: "Guardar",
          initialName: category.name,
          initialCode: category.code,
          // sem a própria categoria, senão o código atual contava como "já usado"
          takenCodes: hasProducts
              ? null
              : categories.where((c) => c.id != category.id).map((c) => c.code),
        ),
      );
      if (input == null || input.name.trim().isEmpty) return;
      if (!context.mounted) return;

      final ok = await _tryCategory(
        context,
        () => ref.read(productCategoryRepositoryProvider).update(
              category.copyWith(
                name: input.name.trim(),
                // com produtos, a janela não mostra o código: fica o que estava
                code: hasProducts ? category.code : input.code,
              ),
            ),
      );
      if (!ok) return;
      ref.invalidate(productCategoriesProvider);
    }

    /// Apaga a categoria escolhida (só se não tiver produtos).
    Future<void> deleteCategory() async {
      final category = categories.firstWhere((c) => c.id == selected);

      // quantos produtos tem esta categoria?
      final allProducts = ref.read(productsProvider).value ?? [];
      final count = allProducts.where((p) => p.categoryId == selected).length;

      if (count > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "\"${category.name}\" tem $count produto(s). "
              "Muda-os de categoria antes de a apagar.",
            ),
          ),
        );
        return;
      }

      // pedir confirmação
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Apagar categoria?"),
          content: Text("A categoria \"${category.name}\" vai ser apagada."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancelar"),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Apagar"),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      if (!context.mounted) return;
      final ok = await _tryCategory(
        context,
        () => ref.read(productCategoryRepositoryProvider).delete(category.id),
      );
      if (!ok) return;
      ref
          .read(selectedCategoryProvider.notifier)
          .select(null); // volta a "Todas"
      ref.invalidate(productCategoriesProvider);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Produtos"),
        centerTitle: true,
        actions: [
          if (canSeeCosts)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: FilledButton.icon(
                onPressed: () => context.push("/products/new"),
                icon: const Icon(Icons.add),
                label: const Text("Novo produto"),
              ),
            ),
        ],
      ),

      body: Column(
        children: [
          // 1. o filtro das categorias
          if (isPhone)
            // telemóvel: um menu de escolha, e as ações em botões de ícone ao lado
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      key: ValueKey(selected),
                      initialValue: selected,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: "Categoria"),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text("Todas"),
                        ),
                        for (final category in categories)
                          DropdownMenuItem(
                            value: category.id,
                            child: Text(category.name),
                          ),
                      ],
                      onChanged: (id) => ref
                          .read(selectedCategoryProvider.notifier)
                          .select(id),
                    ),
                  ),
                  if (canSeeCosts) ...[
                    IconButton(
                      tooltip: "Nova categoria",
                      onPressed: newCategory,
                      icon: const Icon(Icons.add),
                    ),
                    if (selected != null) ...[
                      IconButton(
                        tooltip: "Editar categoria",
                        onPressed: editCategory,
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: "Apagar categoria",
                        onPressed: deleteCategory,
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ],
                ],
              ),
            )
          else
            // computador e iPad: os botões das categorias. Quando não cabem numa linha,
            // descem para a seguinte (antes deslizavam para o lado e os últimos ficavam
            // escondidos fora do ecrã, sem se perceber que existiam)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Wrap(
                spacing: 8, // espaço entre botões na mesma linha
                runSpacing: 8, // espaço entre linhas
                children: [
                  ChoiceChip(
                    label: const Text("Todas"),
                    selected: selected == null,
                    onSelected: (_) => ref
                        .read(selectedCategoryProvider.notifier)
                        .select(null),
                  ),
                  for (final category in categories)
                    ChoiceChip(
                      label: Text(category.name),
                      selected: selected == category.id,
                      onSelected: (_) => ref
                          .read(selectedCategoryProvider.notifier)
                          .select(category.id),
                    ),
                  if (canSeeCosts) ...[
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: const Text("Nova"),
                      onPressed: newCategory,
                    ),
                    if (selected != null) ...[
                      ActionChip(
                        avatar: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text("Editar"),
                        onPressed: editCategory,
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.delete_outline, size: 18),
                        label: const Text("Apagar"),
                        onPressed: deleteCategory,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          // 2. a lista, filtrada
          Expanded(
            child: products.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(child: Text("Erro: $error")),
              data: (list) {
                final visible = selected == null
                    ? list
                    : list.where((p) => p.categoryId == selected).toList();
                if (visible.isEmpty) {
                  // em "Todas" (selected == null) não há categoria nenhuma escolhida
                  return Center(
                    child: Text(
                      selected == null
                          ? "Ainda não há produtos. Cria o primeiro em «Novo produto»."
                          : "Ainda não há produtos nesta categoria.",
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final product = visible[index];
                    return ListTile(
                      leading: ProductPhoto(url: product.photoUrl),
                      title: Text(product.name),
                      subtitle: Text(
                        product.baseSku,
                        style: AppTextStyles.mono,
                      ),
                      // fora de venda, diz-se logo na lista
                      trailing: product.status == ProductStatus.active
                          ? null
                          : Chip(
                              label: Text(productStatusLabel(product.status)),
                              visualDensity: VisualDensity.compact,
                            ),
                      onTap: () => context.push("/products/${product.id}"),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Corre uma gravação de categorias. Se falhar, mostra a mensagem e devolve false.
Future<bool> _tryCategory(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException
                ? error.message
                : "Não foi possível guardar. Tenta outra vez.",
          ),
        ),
      );
    }
    return false;
  }
}
