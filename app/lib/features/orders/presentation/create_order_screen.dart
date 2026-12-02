import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/features/costs/domain/component.dart';
import 'package:cubico_backoffice/features/costs/domain/cost_calculator.dart';
import 'package:cubico_backoffice/features/costs/domain/filament.dart';
import 'package:cubico_backoffice/features/costs/domain/sales_channel.dart';
import 'package:cubico_backoffice/features/costs/domain/shipping_rate.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/customers/domain/customer.dart';
import 'package:cubico_backoffice/features/customers/presentation/customers_providers.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/presentation/order_labels.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:cubico_backoffice/features/orders/presentation/widgets/product_picker_dialog.dart';
import 'package:cubico_backoffice/features/products/domain/product.dart';
import 'package:cubico_backoffice/features/products/domain/product_category.dart';
import 'package:cubico_backoffice/features/products/domain/variant.dart';
import 'package:cubico_backoffice/features/products/presentation/products_providers.dart';
import 'package:cubico_backoffice/features/production/presentation/production_providers.dart';
import 'package:cubico_backoffice/core/colors.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';

/// Os métodos de pagamento (do seed.sql). Mais tarde vêm das definições.

/// Criar uma encomenda à mão: vendas pessoalmente, pelo Instagram, pelo Facebook ou pela Vinted.
/// O código do canal Vinted (migração 018).
const _vinted = "vinted";

class CreateOrderScreen extends ConsumerStatefulWidget {
  const CreateOrderScreen({super.key});

  @override
  ConsumerState<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends ConsumerState<CreateOrderScreen> {
  int? _channelId;
  final _customerName = TextEditingController();
  final _customerContact = TextEditingController();
  final _shippingCharged = TextEditingController(text: "0,00"); // o que o cliente paga de portes
  var _delivery = DeliveryMethod.hand;
  // Vinted: o cliente paga o envio à Vinted e escolhe a transportadora (opcional, só para registo)
  final _platformCarrier = TextEditingController();
  DateTime? _shipByDate;
  var _paymentMethod = paymentMethods.first;
  var _paymentStatus = PaymentStatus.paid;
  final _notes = TextEditingController();
  final List<_DraftLine> _lines = [];
  var _submitted = false; // já se carregou em "Criar"? (para mostrar os problemas)
  var _saving = false;
  var _shippingEdited = false; // escreveste tu os portes? então a app deixa de os sugerir
  int? _customerId; // o cliente com ficha, se se associou um

  @override
  void dispose() {
    // cada controller deita-se fora UMA vez (duas dava "used after being disposed")
    for (final line in _lines) {
      line.dispose();
    }
    for (final c in [_customerName, _customerContact, _notes, _shippingCharged, _platformCarrier]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Abre o calendário para escolher o prazo.
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _shipByDate ?? now.add(const Duration(days: 3)),
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _shipByDate = picked);
  }

  /// Escolhe um cliente com ficha e preenche o nome e o contacto.
  Future<void> _pickCustomer() async {
    // espera pela lista (se ainda não tiver chegado da API, vai buscá-la)
    final List<Customer> customers;
    try {
      customers = await ref.read(customersProvider.future);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Não foi possível carregar os clientes: $error")),
      );
      return;
    }
    if (!mounted) return;
    final chosen = await showDialog<Customer>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text("Associar a um cliente"),
        children: [
          if (customers.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Text("Ainda não há clientes com ficha."),
            ),
          for (final c in customers)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, c),
              child: ListTile(
                title: Text(c.name),
                subtitle: Text(c.email ?? c.phone ?? (c.instagram == null ? "" : "@${c.instagram}")),
              ),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    setState(() {
      _customerId = chosen.id;
      _customerName.text = chosen.name;
      _customerContact.text =
          chosen.phone ?? chosen.email ?? (chosen.instagram == null ? "" : "@${chosen.instagram}");
    });
  }

  /// As cores disponíveis do produto desta variante (vazio = produto sem cores marcadas).
  /// Com as cores fixas na variante não há nada a escolher: vazio também.
  List<int> _colorsOf(Variant variant, List<Product> products) {
    final product = products.where((p) => p.id == variant.productId).firstOrNull;
    if (product == null || product.hasFixedColors) return const <int>[];
    return product.colorIds;
  }

  /// Este artigo pede 2 cores ("Cor 1" e "Cor 2")? Só os produtos marcados com 2 cores por peça.
  bool _twoColors(Variant variant, List<Product> products) =>
      products.where((p) => p.id == variant.productId).firstOrNull?.colorsPerPiece == 2;

  /// Abre a janela de escolher produto (por categoria, com foto) e junta a variante escolhida às linhas.
  Future<void> _addProduct(List<Product> products, List<Variant> variants) async {
    // as categorias podem ainda não ter chegado: esperar por elas (sem elas vai tudo para "Sem categoria")
    final categories = await ref.read(productCategoriesProvider.future).catchError((_) => <ProductCategory>[]);
    if (!mounted) return;
    final chosen = await showDialog<Variant>(
      context: context,
      builder: (_) => ProductPickerDialog(products: products, variants: variants, categories: categories),
    );
    if (chosen == null) return;
    final colors = _colorsOf(chosen, products);
    setState(() {
      // uma só cor disponível: já vem escolhida
      final single = colors.length == 1 ? colors.single : null;
      _lines.add(_DraftLine(chosen)
        ..filamentId = single
        ..filamentId2 = _twoColors(chosen, products) ? single : null);
      _suggestShipping();
    });
  }

  /// Tira uma linha (e arruma os campos dela).
  void _removeLine(_DraftLine line) {
    setState(() {
      _lines.remove(line);
      _suggestShipping();
    });
    line.dispose();
  }

  static const _calc = CostCalculator();

  /// O peso de envio de todas as linhas.
  int _totalWeight(List<Component> components) {
    var total = 0;
    for (final line in _lines) {
      final qty = parseDecimal(line.quantity.text).round();
      total += qty * _calc.variantShippingWeightG(variant: line.variant, components: components);
    }
    return total;
  }

  /// Sugere nos portes cobrados o preço dos CTT para o peso atual,
  /// enquanto não escreveres tu outro valor.
  void _suggestShipping() {
    if (_delivery != DeliveryMethod.carrier || _shippingEdited) return;
    final components = ref.read(componentsProvider).value ?? <Component>[];
    final rates = ref.read(shippingRatesProvider).value ?? <ShippingRate>[];
    final price = _calc.shippingPrice(
      weightG: _totalWeight(components),
      zoneId: 1,
      rates: rates,
    );
    if (price != null) _shippingCharged.text = decimalField(price);
  }

  /// Junta tudo o que está escrito numa encomenda. Serve para o resumo E para gravar.
  /// A transportadora escrita para a Vinted; vazia ou noutra entrega = nenhuma.
  String? _platformCarrierName() {
    if (_delivery != DeliveryMethod.other) return null;
    final name = _platformCarrier.text.trim();
    return name.isEmpty ? null : name;
  }

  Order _draftOrder(
      SalesChannel? channel,
      List<Filament> filaments,
      List<Component> components,
      double perHour,
      List<ShippingRate> rates,
      ) {
    final now = DateTime.now();
    final contact = _customerContact.text.trim();
    final notes = _notes.text.trim();
    final byCarrier = _delivery == DeliveryMethod.carrier;
    final shippingCharged = byCarrier ? parseDecimal(_shippingCharged.text) : 0.0;

    return Order(
      id: 0,
      orderNumber: 0,
      channelId: channel?.id ?? 0,
      customerId: _customerId,
      customerName: _customerName.text.trim(),
      customerContact: contact.isEmpty ? null : contact,
      paymentStatus: _paymentStatus,
      paymentMethod: _paymentMethod,
      deliveryMethod: _delivery,
      carrierName: byCarrier ? "CTT" : _platformCarrierName(),
      shippingCharged: shippingCharged,
      // os portes reais: o escalão do Correio Registado (zona 1, Portugal) para o peso total
      shippingPaid: byCarrier
          ? _calc.shippingPrice(weightG: _totalWeight(components), zoneId: 1, rates: rates) ?? 0
          : 0,
      shipByDate: _shipByDate,
      notes: notes.isEmpty ? null : notes,
      createdManually: true,
      isSeen: true,
      createdAt: now,
      updatedAt: now,
      lines: [
        for (var i = 0; i < _lines.length; i++)
          _orderLine(
            _lines[i],
            isFirst: i == 0,
            shipping: i == 0 ? shippingCharged : 0,
            channel,
            filaments,
            components,
            perHour,
          ),
      ],
    );
  }


  /// Uma linha da encomenda, com as "fotografias" do custo e da taxa do canal.
  OrderLine _orderLine(
      _DraftLine line,
      SalesChannel? channel,
      List<Filament> filaments,
      List<Component> components,
      double perHour, {
        required bool isFirst,
        double shipping = 0, // os portes cobrados, só na primeira linha
      }) {
    final qty = parseDecimal(line.quantity.text).round();
    final unitPrice = parseDecimal(line.price.text);
    // a cor escolhida vai à frente da personalização: "Cor: White · CARLA".
    // É este texto que aparece na tarefa de produção.
    // Com 2 cores: "Cores: Verde + Dourado · FAMÍLIA SILVA".
    final color = filaments.where((f) => f.id == line.filamentId).firstOrNull;
    final color2 = line.filamentId2 == null
        ? null
        : filaments.where((f) => f.id == line.filamentId2).firstOrNull;
    final customization = [
      if (color != null && color2 != null)
        "Cores: ${color.colorName} + ${color2.colorName}"
      else if (color != null)
        "Cor: ${color.colorName}",
      line.customization.text.trim(),
    ].where((part) => part.isNotEmpty).join(" · ");
    // o custo, aqui como na API: com 2 cores, as gramas de cada cor ao preço dela
    final unitCost = _calc.variantProductionCost(
      variant: line.variant,
      filaments: filaments,
      components: components,
      costPerHour: perHour,
      colorFilamentId: color?.id,
      color2FilamentId: color2?.id,
    );

    return OrderLine(
      id: 0,
      variantId: line.variant.id,
      quantity: qty,
      unitPrice: unitPrice,
      customization: customization.isEmpty ? null : customization,
      filamentId: color?.id,
      filamentId2: color2?.id,
      // a fotografia do custo de produção, neste momento (com o preço da cor escolhida)
      unitCost: unitCost,
      // as percentagens do canal sobre esta linha; os portes cobrados e o valor fixo
      // contam uma vez, na primeira linha; a taxa de anúncio conta por unidade
      channelFee: _calc.channelFees(
        price: qty * unitPrice,
        shipping: shipping,
        units: qty,
        transactionPct: channel?.transactionFee ?? 0,
        processingPct: channel?.processingFee ?? 0,
        flatFee: isFirst ? channel?.flatFee ?? 0 : 0,
        listingFee: channel?.listingFee ?? 0,
      ),
    );
  }

  /// O primeiro problema que impede de criar, ou null.
  String? _problem(
      Order draft,
      SalesChannel? channel,
      List<Component> components,
      List<ShippingRate> rates,
      ) {
    if (channel == null) return "Escolhe a origem.";
    if (draft.customerName.isEmpty) return "Escreve para quem é.";
    if (draft.lines.isEmpty) return "Junta pelo menos um artigo.";
    if (draft.lines.any((l) => l.quantity < 1)) return "Cada artigo tem de ter quantidade 1 ou mais.";
    if (draft.lines.any((l) => l.unitPrice <= 0)) return "Cada artigo tem de ter preço.";
    final products = ref.read(productsProvider).value ?? <Product>[];
    if (_lines.any((l) => l.filamentId == null && _colorsOf(l.variant, products).isNotEmpty)) {
      return "Escolhe a cor de cada artigo.";
    }
    if (_lines.any((l) => l.filamentId2 == null && _twoColors(l.variant, products))) {
      return "Escolhe as 2 cores de cada artigo.";
    }
    // o colaborador não recebe a tabela dos portes (rates vazia): quem confere o peso é a API
    if (_delivery == DeliveryMethod.carrier &&
        rates.isNotEmpty &&
        _calc.shippingPrice(weightG: _totalWeight(components), zoneId: 1, rates: rates) == null) {
      return "O pacote é demasiado pesado para o correio (mais de 2 kg).";
    }
    return null;
  }

  /// Grava a encomenda e abre o detalhe dela.
  Future<void> _create(Order draft, String? problem) async {
    setState(() => _submitted = true);
    if (problem != null) return;

    setState(() => _saving = true);
    final Order created;
    try {
      created = await ref.read(orderRepositoryProvider).create(draft);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Não foi possível criar: $error")),
      );
      return;
    }
    // paga → vai logo para "Por imprimir" (com a API já veio "Em produção" e isto não faz nada)
    var productionFailed = false;
    try {
      final variants = await ref.read(allVariantsProvider.future);
      await ref.read(productionServiceProvider).startIfPaid(created, variants);
    } catch (_) {
      productionFailed = true; // a encomenda ficou criada; dá para enviar à mão no detalhe
    }
    ref.invalidate(ordersProvider);
    ref.invalidate(printJobsProvider);
    if (!mounted) return;
    if (productionFailed) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Encomenda criada, mas não foi para produção. Usa \"Enviar para produção\" no detalhe."),
      ));
    }
    // troca este ecrã pelo detalhe: o "voltar" do detalhe leva à lista, e não a este formulário
    context.pushReplacement("/orders/${created.id}");
  }

  @override
  Widget build(BuildContext context) {
    // só os canais manuais: a Etsy entra sozinha
    final channels = (ref.watch(salesChannelsProvider).value ?? <SalesChannel>[])
        .where((c) => !c.isAutomatic)
        .toList();
    final channel = channels.where((c) => c.id == _channelId).firstOrNull ?? channels.firstOrNull;
    final products = ref.watch(productsProvider).value ?? <Product>[];
    final variants = ref.watch(allVariantsProvider).value ?? <Variant>[];
    final filaments = ref.watch(filamentsProvider).value ?? <Filament>[];
    final components = ref.watch(componentsProvider).value ?? <Component>[];
    final perHour = ref.watch(printerCostPerHourProvider);
    final rates = ref.watch(shippingRatesProvider).value ?? <ShippingRate>[];
    final canSeeCosts = ref.watch(sessionProvider)?.canSeeCosts ?? false;

    final draft = _draftOrder(channel, filaments, components, perHour, rates);
    final problem = _problem(draft, channel, components, rates);

    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 1100;
    final isPhone = width < 600;

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section(
          "1 · Origem",
          [
            Wrap(
              spacing: 8,
              children: [
                for (final c in channels)
                  ChoiceChip(
                    label: Text(c.name),
                    selected: c.id == channel?.id,
                    onSelected: (_) => setState(() {
                      _channelId = c.id;
                      // na Vinted o envio é pela Vinted; fora dela essa entrega não existe
                      if (c.code == _vinted) {
                        _delivery = DeliveryMethod.other;
                      } else if (_delivery == DeliveryMethod.other) {
                        _delivery = DeliveryMethod.hand;
                      }
                    }),
                  ),
              ],
            ),
          ],
        ),
        _section(
          "2 · Para quem?",
          [
            Text(
              "Só um nome para saberes de quem é. Não cria ficha de cliente.",
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            // no telemóvel um por baixo do outro (lado a lado, as etiquetas ficavam cortadas)
            Flex(
              direction: isPhone ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: isPhone ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
              children: [
                _flexible(
                  isPhone,
                  TextField(
                    controller: _customerName,
                    decoration: const InputDecoration(
                      labelText: "Nome ou referência",
                      hintText: "Ex.: D. Lurdes, vizinha da tia",
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12, height: 12),
                _flexible(
                  isPhone,
                  TextField(
                    controller: _customerContact,
                    decoration: const InputDecoration(
                      labelText: "Contacto (opcional)",
                      hintText: "Telemóvel ou @instagram",
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: _customerId == null
                  ? TextButton.icon(
                onPressed: _pickCustomer,
                icon: const Icon(Icons.person_search_outlined),
                label: const Text("Associar a um cliente existente"),
              )
                  : InputChip(
                avatar: const Icon(Icons.person_outline, size: 18),
                label: const Text("Associada à ficha do cliente"),
                onDeleted: () => setState(() => _customerId = null),
              ),
            ),
          ],
        ),
        _section(
          "3 · Artigos",
          [
            for (final line in _lines) _lineCard(line, products, filaments),
            OutlinedButton.icon(
              onPressed: () => _addProduct(products, variants),
              icon: const Icon(Icons.add),
              label: const Text("Adicionar produto do catálogo"),
            ),
          ],
        ),
        _section(
          "4 · Entrega",
          [
            Wrap(
              spacing: 8,
              children: [
                for (final method in [
                  DeliveryMethod.hand,
                  DeliveryMethod.pickup,
                  DeliveryMethod.carrier,
                  if (channel?.code == _vinted) DeliveryMethod.other,
                ])
                  ChoiceChip(
                    label: Text(switch (method) {
                      DeliveryMethod.carrier => "Envio CTT",
                      DeliveryMethod.other => "Envio pela Vinted",
                      _ => method.label,
                    }),
                    selected: _delivery == method,
                    onSelected: (_) => setState(() {
                      _delivery = method;
                      _suggestShipping();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              switch (_delivery) {
                DeliveryMethod.carrier => "Os portes entram no lucro: o que o cliente paga e o que custa enviar.",
                DeliveryMethod.other => "O cliente paga o envio à Vinted e escolhe a transportadora: portes a 0 € no lucro.",
                _ => "Sem portes. Fica «Pronta» quando a produção terminar.",
              },
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_delivery == DeliveryMethod.other) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: 260,
                child: TextField(
                  controller: _platformCarrier,
                  maxLength: 40, // o carrier_name da base tem 40 letras
                  decoration: const InputDecoration(
                    labelText: "Transportadora (opcional)",
                    hintText: "CTT, InPost…",
                    counterText: "",
                  ),
                ),
              ),
            ],
            if (_delivery == DeliveryMethod.carrier) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: 260,
                child: Builder(builder: (context) {
                  // o peso e o preço dos CTT, para mostrar por baixo do campo
                  final components = ref.watch(componentsProvider).value ?? <Component>[];
                  final rates = ref.watch(shippingRatesProvider).value ?? <ShippingRate>[];
                  final weight = _totalWeight(components);
                  final ctt = _calc.shippingPrice(weightG: weight, zoneId: 1, rates: rates);

                  return TextField(
                    controller: _shippingCharged,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: AppTextStyles.mono,
                    decoration: InputDecoration(
                      labelText: "Portes cobrados ao cliente",
                      suffixText: "€",
                      // sem a tabela dos portes (colaborador), não há sugestão: escreve-se à mão
                      helperText: rates.isEmpty
                          ? null
                          : ctt == null
                              ? "$weight g: acima do limite do correio"
                              : "CTT Registado, $weight g: ${euro(ctt)}",
                    ),
                    // a partir do momento em que escreves, o valor é teu
                    onChanged: (_) => setState(() => _shippingEdited = true),
                  );
                }),
              ),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.event_outlined),
                label: Text(_shipByDate == null ? "Escolher prazo" : "Prazo: ${shortDate(_shipByDate!)}"),
              ),
            ),
          ],
        ),
        _section(
          "5 · Pagamento e notas",
          [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _paymentMethod,
                    // isExpanded: o texto escolhido ajusta-se à largura (com "…") em vez de transbordar
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: "Método"),
                    items: [
                      for (final m in paymentMethods)
                        DropdownMenuItem(value: m, child: Text(m)),
                    ],
                    onChanged: (v) => setState(() => _paymentMethod = v ?? _paymentMethod),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<PaymentStatus>(
                    initialValue: _paymentStatus,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: "Estado"),
                    items: [
                      for (final s in [PaymentStatus.paid, PaymentStatus.unpaid])
                        DropdownMenuItem(value: s, child: Text(s.label)),
                    ],
                    onChanged: (v) => setState(() => _paymentStatus = v ?? _paymentStatus),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: "Notas internas",
                hintText: "Algo a ter em conta nesta encomenda",
              ),
            ),
          ],
        ),
      ],
    );

    // ao carregar em "Criar", o rascunho monta-se OUTRA VEZ, nesse momento: há campos
    // (personalização, contacto, notas) que não redesenham o ecrã quando se escreve neles,
    // e o `draft` acima podia já não ter o último texto escrito
    void create() {
      final fresh = _draftOrder(channel, filaments, components, perHour, rates);
      _create(fresh, _problem(fresh, channel, components, rates));
    }

    // no telemóvel o botão "Criar" fica fixo em baixo (barra com o total); o resumo
    // continua no fim da página, mas sem os botões, para não haver dois "Criar"
    final summary = _summaryCard(channel, draft, problem, canSeeCosts, create, withButtons: !isPhone);

    return Scaffold(
      appBar: AppBar(title: const Text("Criar encomenda")),
      bottomNavigationBar: isPhone ? _phoneBar(draft, problem, create) : null,
      body: ListView(
        padding: EdgeInsets.all(isPhone ? AppSpacing.md : AppSpacing.xl),
        children: [
          Text(
            "Para vendas feitas pessoalmente, pelo Instagram, pelo Facebook ou pela Vinted. As da Etsy entram sozinhas.",
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: form),
                const SizedBox(width: 24),
                Expanded(flex: 2, child: summary),
              ],
            )
          else ...[
            form,
            summary,
          ],
        ],
      ),
    );
  }

  /// Dentro de um Flex: lado a lado, cada campo ocupa a sua parte (Expanded);
  /// empilhado, fica com a altura natural (um Expanded na vertical rebentava).
  Widget _flexible(bool stacked, Widget child) => stacked ? child : Expanded(child: child);

  /// Uma secção numerada do formulário.
  Widget _section(String title, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      ),
    );
  }

  /// O cartão de uma linha: produto e variante, quantidade, preço, personalização.
  Widget _lineCard(_DraftLine line, List<Product> products, List<Filament> filaments) {
    final product = products.where((p) => p.id == line.variant.productId).firstOrNull;
    // a cor da receita (o filamento principal), para o texto da primeira opção do menu
    final recipeId = _calc.mainFilament(line.variant)?.filamentId;
    final recipe = filaments.where((f) => f.id == recipeId).firstOrNull;
    // no menu: as cores disponíveis do produto, e escolher uma é obrigatório.
    // Produto sem cores marcadas (dos antigos): "A da receita" e todos os filamentos ativos.
    // O escolhido fica sempre na lista (mesmo que tenha sido desativado).
    final allowed = product?.colorIds ?? const <int>[];
    final required = allowed.isNotEmpty;
    final colors = filaments
        .where((f) =>
            f.id == line.filamentId ||
            f.id == line.filamentId2 ||
            (required ? allowed.contains(f.id) : f.isActive))
        .toList();
    // a árvore de Natal: "Cor 1" e "Cor 2"
    final two = product?.colorsPerPiece == 2;
    // o suporte F1: as cores vêm na variante; não se escolhe, mostram-se
    final fixed = product?.hasFixedColors ?? false;
    final recipeColors = ([...line.variant.filaments]..sort((a, b) => b.grams.compareTo(a.grams)))
        .map((l) => filaments.where((f) => f.id == l.filamentId).firstOrNull?.colorName)
        .whereType<String>()
        .join(" · ");
    // o menu de uma cor: which 0 = "Cor" (o normal), 1 = "Cor 1", 2 = "Cor 2"
    // (outra cor muda o custo e vai para a produção)
    Widget colorMenu(int which) => DropdownButtonFormField<int?>(
          key: ValueKey("color$which-${line.hashCode}"),
          initialValue: which == 2 ? line.filamentId2 : line.filamentId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: which == 0 ? "Cor" : "Cor $which",
            errorText: _submitted && required && (which == 2 ? line.filamentId2 : line.filamentId) == null
                ? "Escolhe a cor."
                : null,
          ),
          hint: const Text("Escolher cor"),
          items: [
            if (!required && which == 0)
              DropdownMenuItem<int?>(
                value: null,
                child: Text(
                  recipe == null ? "A da receita" : "A da receita (${recipe.colorName})",
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            for (final f in colors)
              DropdownMenuItem<int?>(
                value: f.id,
                child: Row(
                  children: [
                    CircleAvatar(radius: 6, backgroundColor: colorFromHex(f.colorHex)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "${f.colorName} · ${f.material}",
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          onChanged: (id) => setState(() {
            if (which == 2) {
              line.filamentId2 = id;
            } else {
              line.filamentId = id;
            }
          }),
        );

    final lineQty = parseDecimal(line.quantity.text).round();
    final linePrice = parseDecimal(line.price.text);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: AppRadius.large,
      ),
      child: LayoutBuilder(builder: (context, constraints) {
        // abaixo de 420 px, os dois campos (80 + 120) e o botão comiam o espaço todo
        // e o nome do produto ficava com meia dúzia de pixels: passam para baixo
        final narrow = constraints.maxWidth < 420;

        final name = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product?.name ?? "Produto",
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text(
              // modelo único: só o SKU (o "Modelo único" não diz nada)
              line.variant.isUnnamed ? line.variant.sku : "${line.variant.label} · ${line.variant.sku}",
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
        final quantity = TextField(
          controller: line.quantity,
          keyboardType: TextInputType.number,
          style: AppTextStyles.mono,
          decoration: const InputDecoration(labelText: "Qtd."),
          onChanged: (_) => setState(_suggestShipping),
        );
        final price = TextField(
          controller: line.price,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: AppTextStyles.mono,
          decoration: const InputDecoration(labelText: "Preço un.", suffixText: "€"),
          onChanged: (_) => setState(() {}),
        );
        final remove = IconButton(
          tooltip: "Tirar",
          onPressed: () => _removeLine(line),
          icon: const Icon(Icons.close),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (narrow) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Expanded(child: name), remove],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: quantity),
                  const SizedBox(width: 8),
                  Expanded(flex: 3, child: price),
                ],
              ),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: name),
                  SizedBox(width: 80, child: quantity),
                  const SizedBox(width: 8),
                  SizedBox(width: 120, child: price),
                  remove,
                ],
              ),
            // com mais de 1 unidade, o valor da linha: "4 × 3,50 € = 14,00 €"
            if (lineQty > 1)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  "$lineQty × ${euro(linePrice)} = ${euro(lineQty * linePrice)}",
                  textAlign: TextAlign.right,
                  style: AppTextStyles.mono.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            const SizedBox(height: 8),
            // a cor: por omissão a da receita; outra cor muda o custo e vai para a produção
            if (fixed)
              Text(
                recipeColors.isEmpty ? "Cores: as da variante" : "Cores: $recipeColors",
                style: Theme.of(context).textTheme.bodySmall,
              )
            else if (two) ...[
              colorMenu(1),
              const SizedBox(height: 8),
              colorMenu(2),
            ] else
              colorMenu(0),
            const SizedBox(height: 8),
          TextField(
            controller: line.customization,
            decoration: const InputDecoration(
              labelText: "Personalização (opcional)",
              hintText: "Ex.: CARLA, NUNO",
            ),
          ),
          ],
        );
      }),
    );
  }

  /// A barra fixa do telemóvel: o total e o botão "Criar encomenda", sempre à vista.
  /// O que falta preencher aparece aqui por cima (o resumo fica lá em baixo, fora da vista).
  Widget _phoneBar(Order draft, String? problem, VoidCallback onCreate) {
    return Material(
      elevation: 8,
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_submitted && problem != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(problem, style: const TextStyle(color: AppColors.danger)),
                ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text("Total", style: Theme.of(context).textTheme.bodySmall),
                        Text(
                          euro(draft.total),
                          style: AppTextStyles.mono.copyWith(fontWeight: FontWeight.w700, fontSize: 18),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: _saving ? null : onCreate,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text("Criar encomenda"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// O resumo à direita: as contas vêm do próprio rascunho da encomenda.
  /// [withButtons]: false no telemóvel, onde os botões estão na barra fixa de baixo.
  Widget _summaryCard(SalesChannel? channel, Order draft, String? problem, bool canSeeCosts,
      VoidCallback onCreate, {bool withButtons = true}) {
    final margin = draft.total > 0 ? draft.profit / draft.total * 100 : 0;

    Widget line(String label, String value, {bool bold = false, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(fontWeight: bold ? FontWeight.w700 : null, color: color)),
          ),
          Text(value,
              style: AppTextStyles.mono.copyWith(
                  fontWeight: bold ? FontWeight.w700 : null, color: color)),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("Resumo", style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            line("Origem", channel?.name ?? "—"),
            line("Para quem", draft.customerName.isEmpty ? "—" : draft.customerName),
            const Divider(),
            line("Artigos (${draft.itemCount})", euro(draft.itemsTotal)),
            line("Portes cobrados", euro(draft.shippingCharged)),
            line("Total", euro(draft.total), bold: true),
            // o custo e o lucro, só para quem pode ver
            if (canSeeCosts) ...[
              const SizedBox(height: 8),
              // o envio que TU pagas aos CTT, à vista: com portes cobrados a 0 € ele sai todo do
              // lucro (a 1012 e a 1013 foram gravadas assim sem se dar por isso)
              if (_delivery == DeliveryMethod.carrier)
                line("Envio CTT (pagas tu)", euro(draft.shippingPaid)),
              line("Custo estimado", euro(draft.cost)),
              line(
                "Lucro estimado",
                "${euro(draft.profit)} · ${margin.toStringAsFixed(0)}%",
                bold: true,
                color: profitColor(draft),
              ),
              if (_delivery == DeliveryMethod.carrier)
                Text(
                  "O custo estimado já inclui o envio CTT.",
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
            if (withButtons) ...[
            const SizedBox(height: 16),
            if (_submitted && problem != null) ...[
              Text(problem, style: const TextStyle(color: AppColors.danger)),
              const SizedBox(height: 8),
            ],
            FilledButton(
              onPressed: _saving ? null : onCreate,
              child: _saving
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Text("Criar encomenda"),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Cancelar"),
            ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Uma linha da encomenda enquanto se preenche: a variante e os seus campos.
class _DraftLine {
  _DraftLine(this.variant)
      : quantity = TextEditingController(text: "1"),
        price = TextEditingController(text: decimalField(variant.salePrice)),
        customization = TextEditingController();

  final Variant variant;
  int? filamentId; // a cor escolhida; null = por escolher (ou a da receita, num produto sem cores)
  int? filamentId2; // a segunda cor, num produto a 2 cores; null = por escolher
  final TextEditingController quantity;
  final TextEditingController price;
  final TextEditingController customization;

  void dispose() {
    quantity.dispose();
    price.dispose();
    customization.dispose();
  }
}