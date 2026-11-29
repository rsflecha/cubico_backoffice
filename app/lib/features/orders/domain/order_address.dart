import 'package:cubico_backoffice/features/customers/domain/customer.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';

/// A morada de envio da encomenda: a do `addressId`, procurada nas moradas dos
/// clientes. Sem `addressId` (ou se a morada já não existe) devolve null — nunca se
/// adivinha com outra morada do cliente, para não se mandar para o sítio errado.
Address? orderAddress(Order order, List<Customer> customers) {
  final id = order.addressId;
  if (id == null) return null;
  for (final c in customers) {
    for (final a in c.addresses) {
      if (a.id == id) return a;
    }
  }
  return null;
}
