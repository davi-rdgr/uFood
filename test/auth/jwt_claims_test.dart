import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:romeu_lanches_admin/core/auth/jwt_claims.dart';
import 'package:romeu_lanches_admin/features/home/data/orders_realtime.dart';

String _token(Map<String, dynamic> payload) {
  String part(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${part({'alg': 'HS384'})}.${part(payload)}.assinatura';
}

void main() {
  const loja = '734c0ea3-4e08-4fde-9f27-6f9c8b26d4ab';

  test('lê a loja do token', () {
    expect(jwtStoreId(_token({'sub': 'x', 'loja': loja})), loja);
  });

  test('token antigo ou ilegível não tem loja', () {
    expect(jwtStoreId(_token({'sub': 'x'})), isNull);
    expect(jwtStoreId('lixo'), isNull);
  });

  test('canal por loja, e legado para token sem loja', () {
    expect(
      OrdersRealtime.topicFor(_token({'loja': loja})),
      '/topic/loja/$loja/admin/pedidos',
    );
    expect(
      OrdersRealtime.topicFor(_token({'sub': 'x'})),
      '/topic/admin/pedidos',
    );
  });
}
