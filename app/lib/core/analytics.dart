import 'package:firebase_analytics/firebase_analytics.dart';

/// Evento de ação no Firebase Analytics (docs/app.md#crashlytics-e-analytics). Sem Firebase (testes) não conta.
void evento(String nome, [Map<String, Object>? parametros]) {
  try {
    FirebaseAnalytics.instance.logEvent(name: nome, parameters: parametros).ignore();
  } catch (_) {}
}

final _contadosNestaTela = <String>{};
String? _telaAnterior, _telaAtual;
var _veioDeAviso = false;

/// Troca de tela ([tela] = molde da rota, "/oferta/:id"): zera a conta de [eventoUmaVezPorTela] e guarda de onde a
/// pessoa veio. O main.dart chama a cada troca de rota.
void novaTela([String? tela]) {
  _contadosNestaTela.clear();
  _telaAnterior = _telaAtual;
  _telaAtual = tela;
}

/// A próxima tela foi aberta tocando numa notificação (avisos.dart).
void veioDeAviso() => _veioDeAviso = true;

/// Nome curto da tela para os eventos ("inicio", "busca", "mercado"...).
String nomeDaTela([String? tela]) => switch (tela ?? _telaAtual) {
      '/' => 'inicio',
      '/buscar' => 'busca',
      '/mercados' => 'mercados',
      '/mercado/:slug' => 'mercado',
      '/oferta/:id' => 'oferta',
      '/lista' => 'lista',
      '/avisos' => 'avisos',
      '/l/:codigo' => 'lista_recebida',
      null => 'nenhuma',
      final t => t,
    };

/// De onde a tela atual foi aberta: "aviso" (notificação), "link" (aberta direto, sem tela atrás: [abertaDireto]) ou
/// a tela anterior ("inicio", "busca", "mercado", "oferta" = a comparação de outra oferta...). Lê e zera o aviso.
String origemDaTela({required bool abertaDireto}) {
  if (_veioDeAviso) {
    _veioDeAviso = false;
    return 'aviso';
  }
  return abertaDireto ? 'link' : nomeDaTela(_telaAnterior);
}

/// Para o que é contado ao aparecer (o build roda de novo ao rolar a lista): só a 1ª vez por [chave] em cada tela.
/// Devolve se contou.
bool eventoUmaVezPorTela(String nome, String chave, [Map<String, Object>? parametros]) {
  if (!_contadosNestaTela.add('$nome:$chave')) return false;
  evento(nome, parametros);
  return true;
}

/// Tempo em faixas (o GA4 não faz média de parâmetro de texto; faixas dão para comparar direto no relatório).
String faixaDeTempo(Duration d) => switch (d.inMilliseconds) {
      < 1000 => 'ate_1s',
      < 3000 => '1_a_3s',
      < 6000 => '3_a_6s',
      _ => 'mais_6s',
    };
