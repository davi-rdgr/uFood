/// Marca do produto, num lugar só. Trocar o nome é trocar aqui, no título da
/// janela (`windows/runner/main.cpp`) e em `windows/runner/Runner.rc`; as
/// imagens são as de [icon] e [logo] e o ícone do .exe,
/// `windows/runner/resources/app_icon.ico`.
///
/// A loja de cada cliente NÃO entra aqui: o nome dela vem do backend depois do
/// login (`AuthSession.storeName`).
abstract final class AppBrand {
  /// Nome do produto.
  static const product = 'uFood';

  /// Só o "u", num quadrado arredondado (fundo transparente).
  static const icon = 'assets/images/ufood_icon.png';

  /// "u" com "food" embaixo (fundo transparente).
  static const logo = 'assets/images/ufood_logo.png';

  /// Quem faz o produto.
  static const company = 'DRS Tecnologia';

  static const tagline = 'Pedidos, cardápio e faturamento num lugar só.';
}
