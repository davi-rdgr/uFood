import 'dart:async';

import 'package:romeu_lanches_admin/core/network/api_exception.dart';
import 'package:romeu_lanches_admin/features/report/data/report_service.dart';
import 'package:romeu_lanches_admin/models/daily_report.dart';
import 'package:romeu_lanches_admin/models/hourly_sales.dart';
import 'package:romeu_lanches_admin/models/revenue_by_payment.dart';
import 'package:romeu_lanches_admin/models/sales_day.dart';
import 'package:signals_flutter/signals_flutter.dart';

class ReportController {
  final ReportService _service;

  ReportController(this._service);

  final headerTitle = 'Relatório do dia';
  final headerSubtitle = 'Vendas concluídas, dia a dia';

  final report = signal<DailyReport?>(null);

  /// Dia escolhido no seletor. `null` = hoje (o dia operacional corrente,
  /// que o backend decide — de madrugada ainda é o dia anterior).
  final selectedDate = signal<DateTime?>(null);

  /// Data de hoje segundo o backend, lida da última resposta sem `data`.
  final todayDate = signal<DateTime?>(null);

  /// Dias passados com venda, do mais recente ao mais antigo, sem o de hoje.
  final pastDays = signal<List<SalesDay>>([]);

  bool get isToday => selectedDate.value == null;

  /// As 24 horas do expediente, na ordem que o backend mandou (2h → 1h).
  final hourlySales = signal<List<HourlySales>>([]);

  /// PIX, cartão e dinheiro — os três sempre presentes.
  final revenueByPayment = signal<List<RevenueByPayment>>([]);

  final isLoading = signal(false);
  final loadError = signal<String?>(null);

  /// Recarrega o dia escolhido e a lista de dias do seletor.
  Future<void> load() async {
    await Future.wait([_loadReport(), _loadDays()]);
  }

  /// Mostra o relatório de [date]; `null` volta para hoje. Devolve a mensagem
  /// de erro quando não deu para carregar (a tela segue no dia anterior).
  Future<String?> selectDate(DateTime? date) async {
    final today = todayDate.value;
    if (date != null && today != null && _sameDay(date, today)) date = null;
    final current = selectedDate.value;
    final unchanged = date == null
        ? current == null
        : current != null && _sameDay(date, current);
    if (unchanged) return null;
    selectedDate.value = date;
    final error = await _loadReport();
    // Falhou: volta a seleção para o dia que continua na tela.
    if (error != null && selectedDate.value == date) {
      selectedDate.value = current;
    }
    return error;
  }

  Future<String?> goToToday() => selectDate(null);

  Future<void> _loadDays() async {
    try {
      final days = await _service.listDaysWithSales();
      final today = todayDate.value;
      pastDays.value = today == null
          ? days
          : days.where((d) => !_sameDay(d.date, today)).toList();
    } on ApiException {
      // Sem a lista, o seletor mostra só "Hoje"; o relatório segue normal.
      pastDays.value = const [];
    }
  }

  /// Devolve a mensagem de erro, ou `null` se carregou.
  Future<String?> _loadReport() async {
    final date = selectedDate.value;
    isLoading.value = true;
    loadError.value = null;

    try {
      // Os três recortes são do mesmo dia operacional e vêm do mesmo módulo do
      // backend: ou vão juntos, ou falham juntos (401, servidor fora). Um
      // `Future.wait` busca em paralelo e ainda marca como tratado o erro das
      // outras chamadas quando a primeira estoura.
      final responses = await Future.wait([
        _service.loadDay(date: date),
        _service.loadHourlySales(date: date),
        _service.loadRevenueByPayment(date: date),
      ]);

      // Escolheram outro dia enquanto este carregava: a resposta é velha.
      if (date != selectedDate.value) return null;

      final loaded = responses[0] as DailyReport;
      if (date == null) {
        final previous = todayDate.value;
        todayDate.value = loaded.date;
        // Virou o dia (passou das 2h): o de ontem entra na lista.
        if (previous != null && !_sameDay(previous, loaded.date)) {
          unawaited(_loadDays());
        } else {
          pastDays.value = pastDays.value
              .where((d) => !_sameDay(d.date, loaded.date))
              .toList();
        }
      }
      batch(() {
        report.value = loaded;
        hourlySales.value = responses[1] as List<HourlySales>;
        revenueByPayment.value = responses[2] as List<RevenueByPayment>;
      });
      return null;
    } on ApiException catch (e) {
      if (date == selectedDate.value) loadError.value = e.message;
      return e.message;
    } finally {
      // Uma resposta velha não encerra o carregamento do dia novo.
      if (date == selectedDate.value) isLoading.value = false;
    }
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void dispose() {
    report.dispose();
    selectedDate.dispose();
    todayDate.dispose();
    pastDays.dispose();
    hourlySales.dispose();
    revenueByPayment.dispose();
    isLoading.dispose();
    loadError.dispose();
  }
}
