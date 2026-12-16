import 'package:romeu_lanches_admin/core/network/api_client.dart';
import 'package:romeu_lanches_admin/models/daily_report.dart';
import 'package:romeu_lanches_admin/models/hourly_sales.dart';
import 'package:romeu_lanches_admin/models/revenue_by_payment.dart';
import 'package:romeu_lanches_admin/models/sales_day.dart';

/// Os três relatórios compartilham o mesmo recorte: apenas pedidos concluídos
/// de um **dia operacional** (das 2h de um dia às 2h do seguinte, no fuso da
/// loja). Sem [date], o dia corrente; com ela, o expediente daquele dia.
class ReportService {
  final ApiClient _api;

  const ReportService(this._api);

  /// `GET /admin/relatorio/dia` — o dia operacional corrente.
  Future<DailyReport> loadToday() => loadDay();

  /// `GET /admin/relatorio/dia?data=` — o dia pedido, ou o corrente.
  Future<DailyReport> loadDay({DateTime? date}) async {
    final json = await _api.get(_withDate('/admin/relatorio/dia', date));
    return DailyReport.fromJson(json as Map<String, dynamic>);
  }

  /// `GET /admin/relatorio/vendas-por-hora` — as 24 horas do expediente.
  ///
  /// Devolve na ordem em que o backend mandou (`2, 3, …, 23, 0, 1`), que já é a
  /// ordem cronológica do dia operacional. **Não ordenar por hora.**
  Future<List<HourlySales>> loadHourlySales({DateTime? date}) async {
    final json = await _api.get(
      _withDate('/admin/relatorio/vendas-por-hora', date),
    );
    return (json as List)
        .map((e) => HourlySales.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// `GET /admin/relatorio/faturamento-por-forma` — PIX, cartão e dinheiro,
  /// sempre os três, zerados onde não houve venda.
  Future<List<RevenueByPayment>> loadRevenueByPayment({DateTime? date}) async {
    final json = await _api.get(
      _withDate('/admin/relatorio/faturamento-por-forma', date),
    );
    return (json as List)
        .map((e) => RevenueByPayment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// `GET /admin/relatorio/dias` — dias com pedidos concluídos, do mais recente
  /// ao mais antigo. Alimenta o seletor de datas.
  Future<List<SalesDay>> listDaysWithSales() async {
    final json = await _api.get('/admin/relatorio/dias');
    return (json as List)
        .map((e) => SalesDay.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static String _withDate(String path, DateTime? date) =>
      date == null ? path : '$path?data=${isoDate(date)}';
}

/// AAAA-MM-DD, o formato que o backend espera em `?data=`.
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
