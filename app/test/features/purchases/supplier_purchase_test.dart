import 'package:cubico_backoffice/features/purchases/domain/supplier_purchase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final json = {
    "id": 7,
    "supplier": "Bambu Lab Store",
    "purchase_date": "2026-11-10",
    "shipping_cost": 4.9,
    "note": null,
    "user_id": 1,
    "created_at": "2026-11-10 10:00:00",
    "total": 34.76,
    "lines": [
      {
        "id": 11,
        "kind": "filament",
        "filament_id": 1,
        "component_id": null,
        "description": null,
        "quantity": 2,
        "unit_price": 13.43,
        "shipping_share": 4.9,
        "grams": 2000.0,
        "units_added": null,
      },
      {
        "id": 12,
        "kind": "other",
        "filament_id": null,
        "component_id": null,
        "description": "Caixas",
        "quantity": 20,
        "unit_price": 0.35,
        "shipping_share": 0,
        "grams": null,
        "units_added": null,
      },
    ],
  };

  test("desconto: lê-se da API; sem o campo (API antiga) conta 0", () {
    expect(SupplierPurchase.fromJson({...json, "discount": 2.5}).discount, 2.5);
    expect(SupplierPurchase.fromJson(json).discount, 0);
  });

  test("fromJson lê a compra, as linhas, o tipo e a data", () {
    final p = SupplierPurchase.fromJson(json);
    expect(p.id, 7);
    expect(p.supplier, "Bambu Lab Store");
    expect(p.purchaseDate, DateTime(2026, 11, 10));
    expect(p.shippingCost, 4.9);
    expect(p.note, isNull);
    expect(p.total, 34.76);
    expect(p.lines.length, 2);
    expect(p.lines[0].kind, PurchaseLineKind.filament);
    expect(p.lines[0].filamentId, 1);
    expect(p.lines[0].quantity, 2);
    expect(p.lines[0].unitPrice, 13.43);
    expect(p.lines[0].shippingShare, 4.9);
    expect(p.lines[0].value, closeTo(26.86, 0.0001));
    expect(p.lines[1].kind, PurchaseLineKind.other);
    expect(p.lines[1].description, "Caixas");
    expect(p.lines[1].shippingShare, 0);
  });

  test("toJson envia a data como AAAA-MM-DD e o tipo em texto", () {
    final out = SupplierPurchase.fromJson(json).toJson();
    expect(out["purchase_date"], "2026-11-10");
    final lines = out["lines"] as List;
    expect((lines[0] as Map)["kind"], "filament");
    expect((lines[1] as Map)["kind"], "other");
    expect((lines[0] as Map)["unit_price"], 13.43);
  });
}
