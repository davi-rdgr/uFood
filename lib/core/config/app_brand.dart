/// Marca do produto, num lugar só. Nome provisório: quando o nome definitivo
/// chegar, a troca é aqui (e no título da janela, em `windows/runner/main.cpp`
/// e `windows/runner/Runner.rc`).
///
/// A loja de cada cliente NÃO entra aqui: o nome dela vem do backend depois do
/// login (`AuthSession.storeName`).
abstract final class AppBrand {
  /// Nome do produto (provisório).
  static const product = 'Balcão';

  /// Quem faz o produto.
  static const company = 'DRS Tecnologia';

  static const tagline = 'Pedidos, cardápio e faturamento num lugar só.';
}
