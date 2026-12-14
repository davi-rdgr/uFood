import 'dart:convert';

/// Lê o claim `loja` (UUID da loja) do JWT do admin, sem validar a assinatura —
/// serve só para o app saber qual canal em tempo real assinar. Quem garante o
/// acesso é o backend, que confere o mesmo claim no SUBSCRIBE.
///
/// Devolve `null` em token antigo (emitido antes do multi-loja, sem o claim)
/// ou ilegível.
String? jwtStoreId(String token) {
  try {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    final payload =
        jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))
            as Map<String, dynamic>;
    final loja = payload['loja'];
    return loja is String && loja.isNotEmpty ? loja : null;
  } catch (_) {
    return null;
  }
}
