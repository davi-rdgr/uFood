import 'dart:convert';

import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart' hide MenuController;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
// ignore: implementation_imports
import 'package:google_fonts/src/google_fonts_base.dart' as gf;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:romeu_lanches_admin/core/di/app_dependencies.dart';
import 'package:romeu_lanches_admin/core/printing/printer_settings.dart';
import 'package:romeu_lanches_admin/core/sound/new_order_alert.dart';
import 'package:romeu_lanches_admin/components/layout/fit_width.dart';
import 'package:romeu_lanches_admin/core/auth/auth_session.dart';
import 'package:romeu_lanches_admin/core/network/api_client.dart';
import 'package:romeu_lanches_admin/features/menu/data/menu_service.dart';
import 'package:romeu_lanches_admin/features/menu/view/menu_controller.dart';
import 'package:romeu_lanches_admin/features/menu/view/menu_view.dart';
import 'package:romeu_lanches_admin/features/report/data/report_service.dart';
import 'package:romeu_lanches_admin/features/shop/data/store_service.dart';
import 'package:romeu_lanches_admin/features/shop/view/shop_controller.dart';
import 'package:romeu_lanches_admin/features/shop/view/shop_view.dart';
import 'package:romeu_lanches_admin/features/report/view/report_controller.dart';
import 'package:romeu_lanches_admin/features/report/view/report_view.dart';

/// Cardápio e relatório em várias larguras de janela: nada estoura
/// (as faixas amarelas e pretas do Flutter) e a página usa a largura toda.
void main() {
  late PrinterSettings printerSettings;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    // Fonte de verdade no lugar da Ahem (quadradinhos largos dos testes), para
    // medir larguras perto do que aparece na tela: as fontes do Google não são
    // baixadas nos testes, então a Roboto do SDK entra no lugar delas.
    final dir =
        '${Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter'}'
        '/bin/cache/artifacts/material_fonts';
    const files = {
      'Thin': 'Roboto-Thin.ttf',
      'ExtraLight': 'Roboto-Light.ttf',
      'Light': 'Roboto-Light.ttf',
      'Regular': 'Roboto-Regular.ttf',
      'Medium': 'Roboto-Medium.ttf',
      'SemiBold': 'Roboto-Medium.ttf',
      'Bold': 'Roboto-Bold.ttf',
      'ExtraBold': 'Roboto-Black.ttf',
      'Black': 'Roboto-Black.ttf',
    };
    final assets = {
      for (final family in ['PlusJakartaSans', 'BricolageGrotesque'])
        for (final w in files.entries)
          'fonts/$family-${w.key}.ttf': '$dir/${w.value}',
    };
    gf.assetManifest = _FakeManifest(assets.keys.toList());
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(message!.buffer.asUint8List());
          final path = assets[key];
          if (path == null) {
        // Os demais (imagens, manifesto) vêm do pacote de assets do teste.
        final file = File('build/unit_test_assets/$key');
        return file.existsSync()
            ? ByteData.sublistView(file.readAsBytesSync())
            : null;
      }
          return ByteData.sublistView(File(path).readAsBytesSync());
        });
    final icons = FontLoader('MaterialIcons')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('$dir/MaterialIcons-Regular.otf').readAsBytesSync(),
          ),
        ),
      );
    await icons.load();
    // Carrega todos os pesos antes do primeiro teste, senão ele mede com a
    // fonte de teste enquanto as outras ainda carregam.
    for (final w in FontWeight.values) {
      GoogleFonts.plusJakartaSans(fontWeight: w);
      GoogleFonts.bricolageGrotesque(fontWeight: w);
    }
    await GoogleFonts.pendingFonts();

    // O cabeçalho lê a sessão global (nome da loja).
    Hive.init(Directory.systemTemp.createTempSync('layout').path);
    printerSettings = await PrinterSettings.open();
    // Escolhida à mão: sem isso a tela pergunta ao spooler do Windows.
    await printerSettings.selectPrinter('Impressora da cozinha');
    deps = AppDependencies(printerSettings, await NewOrderAlert.open());
    deps.session.start(token: 't', adminName: 'Zé');
  });

  ApiClient api(Object? Function(String path) body) {
    final session = AuthSession()..start(token: 't', adminName: 'Zé');
    return ApiClient(
      session,
      httpClient: MockClient(
        (req) async => http.Response.bytes(
          utf8.encode(jsonEncode(body(req.url.path))),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
  }

  final menu = api((path) {
    if (path == '/admin/categorias') {
      return [
        for (var i = 0; i < 6; i++)
          {'id': 'c$i', 'nome': 'Categoria com nome comprido $i', 'ordem': i},
      ];
    }
    if (path == '/admin/produtos') {
      return [
        for (var i = 0; i < 8; i++)
          {
            'id': 'p$i',
            'categoriaId': 'c0',
            'nome': 'Xis bacon duplo com nome bem comprido $i',
            'descricao': 'Pão, dois hambúrgueres, bacon, queijo, alface',
            'preco': 32.5,
          },
      ];
    }
    if (path == '/admin/adicionais') {
      return [
        for (var i = 0; i < 9; i++)
          {'id': 'a$i', 'nome': 'Adicional $i', 'preco': 4},
      ];
    }
    if (path.endsWith('/adicionais')) return [];
    return [];
  });

  final report = api((path) {
    if (path == '/admin/relatorio/dia') {
      return {
        'data': '2026-12-16',
        'faturamento': 12345.67,
        'quantidadePedidos': 321,
        'ticketMedio': 38.46,
        'maisVendidos': [
          for (var i = 0; i < 5; i++)
            {'nome': 'Xis com nome bem comprido $i', 'quantidade': 50 - i},
        ],
      };
    }
    if (path == '/admin/relatorio/dias') {
      return [
        for (var i = 0; i < 40; i++)
          {
            'data': isoDate(DateTime(2026, 12, 16).subtract(Duration(days: i))),
            'quantidadePedidos': 30 + i,
            'faturamento': 1234.5 + i,
          },
      ];
    }
    if (path == '/admin/relatorio/vendas-por-hora') {
      return [
        for (final h in [for (var i = 2; i < 24; i++) i, 0, 1])
          {'hora': h, 'quantidade': h % 7},
      ];
    }
    return [
      {'formaPagamento': 'PIX', 'faturamento': 5000},
      {'formaPagamento': 'CARTAO', 'faturamento': 4000},
      {'formaPagamento': 'DINHEIRO', 'faturamento': 3345.67},
    ];
  });

  final shop = api((path) {
    if (path == '/admin/config') {
      return {
        'aberta': true,
        'taxaEntrega': 7.5,
        'tempoEstimadoMin': 40,
        'aceitaPix': true,
        'aceitaCartao': true,
        'aceitaDinheiro': true,
      };
    }
    if (path == '/admin/horarios') {
      return [
        for (var d = 1; d <= 7; d++)
          {
            'diaSemana': d,
            'aberto': d != 1,
            'abertura': '18:00:00',
            'fechamento': '23:30:00',
          },
      ];
    }
    return {'nome': 'Lancheria'};
  });

  final pages = <String, Widget Function()>{
    'cardápio': () => MenuView(controller: MenuController(MenuService(menu))),
    'loja': () => ShopView(
      controller: _ShopSemSpooler(
        StoreService(shop),
        deps.scaffoldFullDependencies.scaffold,
        printerSettings,
        deps.ticketPrinter,
      ),
    ),
    'relatório': () =>
        ReportView(controller: ReportController(ReportService(report))),
  };

  for (final entry in pages.entries) {
    for (final width in [700.0, 1000.0, 1366.0, 1920.0]) {
      testWidgets('${entry.key} em ${width.toInt()} px', (t) async {
        t.view.physicalSize = Size(width, 900);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);

        await t.pumpWidget(
          MaterialApp(
            home: RepaintBoundary(
              key: const Key('tela'),
              child: Scaffold(body: entry.value()),
            ),
          ),
        );
        await t.pumpAndSettle();
        if (const bool.fromEnvironment('SHOT')) {
          await t.runAsync(() async {
            final boundary = t.renderObject<RenderRepaintBoundary>(
              find.byKey(const Key('tela')),
            );
            final img = await boundary.toImage();
            final png = await img.toByteData(format: ImageByteFormat.png);
            File(
              '/tmp/shot_${entry.key}_${width.toInt()}.png',
            ).writeAsBytesSync(png!.buffer.asUint8List());
          });
        }

        expect(t.takeException(), isNull);
        // A rolagem horizontal da página é a do FitWidth (as abas de
        // categoria têm a própria e não contam).
        final pageScroll = find.descendant(
          of: find.byType(FitWidth),
          matching: find.byWidgetPredicate(
            (w) =>
                w is SingleChildScrollView &&
                w.scrollDirection == Axis.horizontal,
          ),
        );
        expect(pageScroll, width >= 1000 ? findsNothing : findsOneWidget);
      });
    }
  }
}

class _FakeManifest implements AssetManifest {
  final List<String> _assets;
  _FakeManifest(this._assets);

  @override
  List<String> listAssets() => _assets;

  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}

/// A lista de impressoras vem do spooler do Windows; aqui, uma fixa.
class _ShopSemSpooler extends ShopController {
  _ShopSemSpooler(super.service, super.scaffold, super.settings, super.printer);

  @override
  void refreshPrinters() =>
      availablePrinters.value = const ['Impressora da cozinha'];
}
