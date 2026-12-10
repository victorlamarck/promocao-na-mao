import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/abertura.dart';
import 'core/analytics.dart';
import 'core/avaliacao.dart';
import 'core/config.dart';
import 'core/rotas.dart';
import 'core/tema.dart';
import 'core/versao.dart';
import 'features/anuncios/admob.dart' if (dart.library.js_interop) 'features/anuncios/adsense_web.dart';
import 'features/anuncios/anuncios.dart';
import 'features/avisos/avisos.dart';
import 'features/boas_vindas/boas_vindas.dart';
import 'features/lista/lista.dart';
import 'firebase_options_dev.dart' as firebase_dev;
import 'firebase_options_prod.dart' as firebase_prod;

/// Guardado aqui para não ser descartado: manda a contagem dos anúncios quando o app sai da frente.
// ignore: unused_element
late final AppLifecycleListener _ciclo;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy(); // endereços sem "#": /oferta/123, /l/<código>
  final faltando = configFaltando();
  if (faltando.isNotEmpty) throw StateError('config/$flavor.json sem: ${faltando.join(', ')}');
  if (appFlavor != null && appFlavor != flavor) throw StateError('--flavor $appFlavor com config/$flavor.json');
  // Gerados pelo flutterfire configure, um por projeto Firebase (ver docs/app.md).
  await Firebase.initializeApp(
      options: ehProd ? firebase_prod.DefaultFirebaseOptions.currentPlatform : firebase_dev.DefaultFirebaseOptions.currentPlatform);
  if (!kIsWeb) {
    // Crashlytics: travamentos chegam ao console do Firebase do flavor (dev ou prod).
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (erro, pilha) {
      FirebaseCrashlytics.instance.recordError(erro, pilha, fatal: true);
      return true;
    };
  }
  final novo = await primeiraVez(); // antes do Supabase e do cache gravarem algo
  await contarAbertura(); // depois do primeiraVez(), que olha se não há nada gravado
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseChavePublica);
  await carregarAparencia();
  await lerVersao();
  procurarVersaoNova(); // sem await: a faixa "Tem versão nova" aparece na Início quando a loja responder
  Lista.minha.iniciar(); // sem await: o app abre enquanto a lista carrega
  // aberto por link (/l/..., /oferta/...) ou no navegador: direto para a tela
  final pular = kIsWeb || rotas.routeInformationProvider.value.uri.path != '/';
  final boasVindas = novo && !pular;
  final boasVindasFechadas = Completer<void>();
  iniciarAdsense(depoisDe: boasVindas ? boasVindasFechadas.future : null);
  carregarVendidos(); // sem await: os anúncios vendidos chegam antes de a pessoa rolar até o 1º espaço
  // a contagem dos anúncios vai junto quando o app sai da frente (pode não voltar)
  _ciclo = AppLifecycleListener(onHide: contagem.enviar);
  iniciarAvisos(); // sem await: tocar numa notificação abre o mercado quando o app já está de pé
  _telasNoAnalytics();
  runApp(ListenableBuilder(
    listenable: Listenable.merge([corDoApp, temaDoApp]),
    builder: (_, _) => MaterialApp.router(
      title: 'Promoção na Mão',
      debugShowCheckedModeBanner: false,
      theme: temaApp(corDoApp.value, Brightness.light),
      darkTheme: temaApp(corDoApp.value, Brightness.dark),
      themeMode: temaDoApp.value,
      routerConfig: rotas,
      builder: (_, filho) => Abertura(
        pular: pular,
        child: BoasVindas(
          mostrar: boasVindas,
          aoFechar: () => boasVindasFechadas.isCompleted ? null : boasVindasFechadas.complete(),
          // faixa "DEV" no canto para não confundir com o app publicado
          child: ehProd ? filho! : Banner(message: 'DEV', location: BannerLocation.topEnd, child: filho!),
        ),
      ),
    ),
  ));
}

/// Analytics: uma "tela vista" por troca de rota, com o MOLDE do caminho ("/l/:codigo"),
/// nunca o caminho de verdade, que levaria o código secreto da lista.
void _telasNoAnalytics() {
  String? ultima;
  rotas.routerDelegate.addListener(() {
    if (rotas.routerDelegate.currentConfiguration.isEmpty) return;
    // rotas.state = a rota do topo, inclusive as abertas com push (oferta, mercado); o fullPath da
    // currentConfiguration ignora as do push e só via as trocas de aba
    final rota = rotas.state;
    final tela = rota.fullPath ?? '';
    // compara o caminho de verdade (só aqui dentro, nunca enviado): oferta aberta da comparação de outra oferta
    // tem o mesmo molde ("/oferta/:id") e também é tela nova
    final caminho = rota.uri.path;
    if (tela.isEmpty || caminho == ultima) return;
    ultima = caminho;
    novaTela(tela); // tela nova: o que é contado ao aparecer conta de novo; guarda de onde veio
    FirebaseAnalytics.instance.logScreenView(screenName: tela);
  });
}
