/// Um dia operacional com pedidos concluídos — uma opção do seletor de datas
/// do relatório (`GET /admin/relatorio/dias`).
class SalesDay {
  final DateTime date;
  final int orderCount;
  final double revenue;

  const SalesDay({
    required this.date,
    required this.orderCount,
    required this.revenue,
  });

  factory SalesDay.fromJson(Map<String, dynamic> json) => SalesDay(
    date: DateTime.parse(json['data'] as String),
    orderCount: (json['quantidadePedidos'] as num).toInt(),
    revenue: (json['faturamento'] as num).toDouble(),
  );
}
