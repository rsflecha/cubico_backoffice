import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Uma linha de cartões lado a lado, todos com a altura do mais alto.
///
/// Porque não `IntrinsicHeight` + `Row(stretch)`: o gráfico (fl_chart) e o donut
/// têm um `LayoutBuilder` lá dentro, e o `LayoutBuilder` não sabe responder à
/// pergunta «que altura terias?» sem ser desenhado — rebenta. Aqui faz-se em duas
/// passagens: (1) cada filho é medido com a sua largura e altura livre; (2) volta a
/// ser posto com a altura do mais alto, apertada. Funciona dentro de um ListView.
class EqualHeightRow extends MultiChildRenderObjectWidget {
  const EqualHeightRow({super.key, required super.children, required this.flexes, this.gap = 0});

  /// A parte da largura de cada filho, como no `Expanded(flex:)`.
  final List<int> flexes;

  /// O espaço entre dois filhos.
  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderEqualHeightRow(flexes, gap);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderEqualHeightRow)
      ..flexes = flexes
      ..gap = gap;
  }
}

class _ParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderEqualHeightRow extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _ParentData>, RenderBoxContainerDefaultsMixin<RenderBox, _ParentData> {
  _RenderEqualHeightRow(this._flexes, this._gap);

  List<int> _flexes;
  set flexes(List<int> value) {
    if (listEquals(value, _flexes)) return;
    _flexes = value;
    markNeedsLayout();
  }

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ParentData) child.parentData = _ParentData();
  }

  @override
  void performLayout() {
    final children = getChildrenAsList();
    assert(children.length == _flexes.length, "EqualHeightRow: um flex por filho");
    final width = constraints.maxWidth;
    final totalFlex = _flexes.fold<int>(0, (a, b) => a + b);
    final free = width - _gap * (children.length - 1);
    final widths = [for (final f in _flexes) free * f / totalFlex];

    // 1.ª passagem: quanto mede cada um, com a sua largura
    var tallest = 0.0;
    for (var i = 0; i < children.length; i++) {
      children[i].layout(BoxConstraints.tightFor(width: widths[i]), parentUsesSize: true);
      if (children[i].size.height > tallest) tallest = children[i].size.height;
    }

    // 2.ª passagem: todos com pelo menos a altura do mais alto. É um MÍNIMO, não
    // uma altura apertada: com altura apertada, o que está lá dentro passa a fazer
    // layout sozinho e, quando os dados chegam e o cartão cresce, não nos avisa —
    // transborda (apanhado pelo teste do cartão do investimento).
    var x = 0.0;
    for (var i = 0; i < children.length; i++) {
      children[i].layout(BoxConstraints(minWidth: widths[i], maxWidth: widths[i], minHeight: tallest), parentUsesSize: true);
      (children[i].parentData! as _ParentData).offset = Offset(x, 0);
      x += widths[i] + _gap;
    }
    size = constraints.constrain(Size(width, tallest));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
