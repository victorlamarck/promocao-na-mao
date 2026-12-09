import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_review/in_app_review.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'analytics.dart';

/// Versão do app e aviso de versão nova nas lojas.
/// - Versão: lida do próprio app (pubspec), igual no Android, iOS e web.
/// - Versão nova, Android: a própria Play diz (in_app_update); só funciona no app baixado da Play.
/// - Versão nova, iPhone: a busca pública da Apple (itunes.apple.com/lookup) diz a versão publicada na App Store.
/// Nada disso passa pelo nosso banco: publicar na loja já basta.

/// "0.12.0" (a que a pessoa vê) e "0.12.0+25" (a que vai junto com as sugestões).
var versaoMostrada = 'dev', versaoDoApp = 'dev';

/// Há versão nova na loja e a pessoa não dispensou a faixa há pouco. A Início mostra a faixa quando vira true.
final versaoNova = ValueNotifier(false);

/// Página do app na App Store (vem da busca da Apple); vazio fora do iPhone ou se o app não está publicado lá.
var _paginaAppStore = '';

/// Depois de "Agora não", a faixa volta a aparecer só depois destes dias.
const diasDispensada = 3;
const _dispensadaEm = 'atualizacao_dispensada_em';

/// Lê a versão (main.dart, antes do runApp: é rápido, não vai à internet).
Future<void> lerVersao() async {
  try {
    final info = await PackageInfo.fromPlatform();
    versaoMostrada = info.version;
    versaoDoApp = info.buildNumber.isEmpty ? info.version : '${info.version}+${info.buildNumber}';
  } catch (_) {}
}

/// Vê se há versão nova na loja (main.dart, sem await: o app abre sem esperar).
Future<void> procurarVersaoNova() async {
  if (kIsWeb) return; // o site é sempre o mais novo
  try {
    final prefs = await SharedPreferences.getInstance();
    final dispensada = prefs.getInt(_dispensadaEm);
    final nova = switch (defaultTargetPlatform) {
      TargetPlatform.android => await _novaNaPlay(),
      TargetPlatform.iOS => await _novaNaAppStore(),
      _ => false,
    };
    versaoNova.value =
        nova &&
        (dispensada == null ||
            DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(dispensada)).inDays >= diasDispensada);
    if (versaoNova.value) evento('versao_nova_vista');
  } catch (_) {} // sem internet ou fora da loja: sem faixa
}

Future<bool> _novaNaPlay() async =>
    (await InAppUpdate.checkForUpdate()).updateAvailability == UpdateAvailability.updateAvailable;

Future<bool> _novaNaAppStore() async {
  final info = await PackageInfo.fromPlatform();
  // country=br: a loja brasileira (sem ele a Apple procura na dos EUA, onde o app pode não estar)
  final resposta = await http
      .get(Uri.https('itunes.apple.com', '/lookup', {'bundleId': info.packageName, 'country': 'br'}))
      .timeout(const Duration(seconds: 10));
  final resultados = (jsonDecode(resposta.body)['results'] as List?) ?? const [];
  if (resultados.isEmpty) return false; // não publicado (o flavor dev, por exemplo)
  final app = resultados.first as Map<String, dynamic>;
  _paginaAppStore = app['trackViewUrl'] as String? ?? '';
  return versaoMaisNova(app['version'] as String? ?? '', info.version);
}

/// "0.12.1" é mais nova que "0.12.0"? Compara número a número (0.10.0 > 0.9.0, o que texto puro erraria).
bool versaoMaisNova(String loja, String atual) {
  List<int> partes(String v) => v.split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final a = partes(loja), b = partes(atual);
  for (var i = 0; i < a.length || i < b.length; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// Botão "Atualizar": no Android, a tela de atualização da própria Play (sem sair do app); no iPhone, a App Store.
Future<void> atualizarApp() async {
  evento('versao_nova_atualizar');
  try {
    if (defaultTargetPlatform == TargetPlatform.android) {
      await InAppUpdate.performImmediateUpdate();
    } else if (_paginaAppStore.isNotEmpty) {
      await launchUrl(Uri.parse(_paginaAppStore), mode: LaunchMode.externalApplication);
    }
  } catch (_) {
    await InAppReview.instance.openStoreListing().catchError((_) {}); // plano B: a página do app na loja
  }
}

/// "Agora não": esconde a faixa por [diasDispensada] dias.
Future<void> dispensarVersaoNova() async {
  versaoNova.value = false;
  evento('versao_nova_dispensada');
  try {
    (await SharedPreferences.getInstance()).setInt(_dispensadaEm, DateTime.now().millisecondsSinceEpoch);
  } catch (_) {}
}

/// "Avaliar o app" só aparece onde dá para abrir a loja: app do Android, ou iPhone com o app achado na App Store.
bool get podeAvaliar => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || _paginaAppStore.isNotEmpty);

/// Abre a avaliação na loja (sempre abre; diferente do pedido automático de avaliacao.dart, que a loja pode calar).
Future<void> avaliarNaLoja() async {
  evento('avaliar_na_loja');
  try {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await launchUrl(
        Uri.parse('$_paginaAppStore${_paginaAppStore.contains('?') ? '&' : '?'}action=write-review'),
        mode: LaunchMode.externalApplication,
      );
    } else {
      await InAppReview.instance.openStoreListing();
    }
  } catch (_) {}
}
