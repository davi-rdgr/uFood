import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:romeu_lanches_admin/core/auth/auth_session.dart';
import 'package:romeu_lanches_admin/core/network/api_client.dart';
import 'package:romeu_lanches_admin/features/report/data/report_service.dart';
import 'package:romeu_lanches_admin/features/report/view/report_controller.dart';

/// Relatório de dias passados: seletor, troca de dia, volta para hoje e erro.
void main() {
  late List<Uri> chamadas;
  late bool falharDiaPassado;

  ReportController controller() {
    chamadas = [];
    falharDiaPassado = false;
    final session = AuthSession()..start(token: 't', adminName: 'Zé');
    final client = MockClient((req) async {
      chamadas.add(req.url);
      final data = req.url.queryParameters['data'];
      if (data != null && falharDiaPassado) {
        return http.Response.bytes(
          utf8.encode(jsonEncode({'erro': 'Servidor fora'})),
          503,
          headers: {'content-type': 'application/json'},
        );
      }
      Object body;
      switch (req.url.path) {
        case '/admin/relatorio/dias':
          body = [
            {'data': '2026-12-16', 'quantidadePedidos': 3, 'faturamento': 90},
            {
              'data': '2026-12-15',
              'quantidadePedidos': 23,
              'faturamento': 812.5,
            },
            {'data': '2026-12-12', 'quantidadePedidos': 1, 'faturamento': 30},
          ];
        case '/admin/relatorio/dia':
          body = {
            'data': data ?? '2026-12-16',
            'faturamento': data == null ? 90 : 812.5,
            'quantidadePedidos': data == null ? 3 : 23,
            'ticketMedio': 30,
            'maisVendidos': [],
          };
        case '/admin/relatorio/vendas-por-hora':
          body = [
            for (var h = 0; h < 24; h++) {'hora': h, 'quantidade': 0},
          ];
        default:
          body = [
            {'formaPagamento': 'PIX', 'faturamento': 0},
            {'formaPagamento': 'CARTAO', 'faturamento': 0},
            {'formaPagamento': 'DINHEIRO', 'faturamento': 0},
          ];
      }
      return http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    return ReportController(
      ReportService(ApiClient(session, httpClient: client)),
    );
  }

  test('abre em hoje e lista só os dias passados com venda', () async {
    final c = controller();
    await c.load();

    expect(c.isToday, isTrue);
    expect(c.todayDate.value, DateTime(2026, 12, 16));
    expect(c.pastDays.value.map((d) => d.date), [
      DateTime(2026, 12, 15),
      DateTime(2026, 12, 12),
    ]);
    expect(c.report.value!.orderCount, 3);
    expect(
      chamadas
          .where((u) => u.path != '/admin/relatorio/dias')
          .every((u) => !u.queryParameters.containsKey('data')),
      isTrue,
    );
  });

  test('escolher um dia pede os três relatórios daquela data', () async {
    final c = controller();
    await c.load();
    chamadas.clear();

    expect(await c.selectDate(DateTime(2026, 12, 15)), isNull);

    expect(c.isToday, isFalse);
    expect(c.report.value!.date, DateTime(2026, 12, 15));
    expect(c.report.value!.orderCount, 23);
    expect(chamadas, hasLength(3));
    expect(
      chamadas.every((u) => u.queryParameters['data'] == '2026-12-15'),
      isTrue,
    );
  });

  test('voltar para hoje tira a data das chamadas', () async {
    final c = controller();
    await c.load();
    await c.selectDate(DateTime(2026, 12, 15));
    chamadas.clear();

    await c.goToToday();

    expect(c.isToday, isTrue);
    expect(c.report.value!.date, DateTime(2026, 12, 16));
    expect(
      chamadas.every((u) => !u.queryParameters.containsKey('data')),
      isTrue,
    );
  });

  test('escolher a data de hoje no seletor é o mesmo que hoje', () async {
    final c = controller();
    await c.load();
    chamadas.clear();

    await c.selectDate(DateTime(2026, 12, 16));

    expect(c.isToday, isTrue);
    expect(chamadas, isEmpty);
  });

  test(
    'falha ao abrir um dia: devolve o erro e continua no dia da tela',
    () async {
      final c = controller();
      await c.load();
      falharDiaPassado = true;

      final erro = await c.selectDate(DateTime(2026, 12, 15));

      expect(erro, isNotNull);
      expect(c.isToday, isTrue);
      expect(c.report.value!.date, DateTime(2026, 12, 16));
      expect(c.isLoading.value, isFalse);
    },
  );
}
