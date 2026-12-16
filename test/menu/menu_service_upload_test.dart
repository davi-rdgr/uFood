import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:romeu_lanches_admin/core/auth/auth_session.dart';
import 'package:romeu_lanches_admin/core/network/api_client.dart';
import 'package:romeu_lanches_admin/core/network/api_exception.dart';
import 'package:romeu_lanches_admin/features/menu/data/menu_service.dart';

void main() {
  late http.Request recebida;

  MenuService servico(http.Response Function(http.Request) responder) {
    final session = AuthSession()..start(token: 'tok-admin', adminName: 'Zé');
    final client = MockClient((req) async {
      recebida = req;
      return responder(req);
    });
    return MenuService(ApiClient(session, httpClient: client));
  }

  test(
    'envia a foto como multipart para /admin/imagens e devolve a url',
    () async {
      final s = servico(
        (_) => http.Response(
          jsonEncode({'url': 'https://cdn/lojas/x/categorias/y/800.jpg'}),
          200,
        ),
      );

      final url = await s.uploadCategoryImage([1, 2, 3], 'lanche.png');

      expect(url, 'https://cdn/lojas/x/categorias/y/800.jpg');
      expect(recebida.method, 'POST');
      expect(recebida.url.path, '/admin/imagens');
      expect(recebida.headers['Authorization'], 'Bearer tok-admin');
      expect(
        recebida.headers['content-type'],
        startsWith('multipart/form-data'),
      );
      final corpo = latin1.decode(recebida.bodyBytes);
      expect(corpo, contains('name="arquivo"; filename="lanche.png"'));
      expect(corpo, contains('name="tipo"'));
      expect(corpo, contains('categoria'));
    },
  );

  test('erro do backend chega com a mensagem dele', () async {
    final s = servico(
      (_) => http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'error': 'Formato não suportado. Use uma foto JPEG ou PNG.',
          }),
        ),
        400,
      ),
    );

    expect(
      () => s.uploadCategoryImage([1], 'a.gif'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Formato não suportado. Use uma foto JPEG ou PNG.',
        ),
      ),
    );
  });

  test('apagar imagem manda DELETE com a url codificada', () async {
    final s = servico((_) => http.Response('', 204));
    const url =
        'https://p.supabase.co/storage/v1/object/public/cardapio/lojas/a/categorias/b/800.jpg';

    await s.deleteImage(url);

    expect(recebida.method, 'DELETE');
    expect(recebida.url.path, '/admin/imagens');
    expect(recebida.url.queryParameters['url'], url);
    expect(recebida.headers['Authorization'], 'Bearer tok-admin');
  });
}
