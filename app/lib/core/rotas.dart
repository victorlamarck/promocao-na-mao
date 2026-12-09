import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../features/avisos/meus_avisos_page.dart';
import '../features/sobre/sobre_page.dart';
import '../features/busca/busca_page.dart';
import '../features/inicio/inicio_page.dart';
import '../features/lista/lista.dart';
import '../features/lista/lista_page.dart';
import '../features/lista/lista_recebida_page.dart';
import '../features/menu/menu_do_app.dart';
import '../features/mercado/mercado_page.dart';
import '../features/mercado/mercados_page.dart';
import '../features/oferta/oferta_page.dart';
import 'modelos.dart';
import 'widgets.dart';

// Cada tela tem endereço próprio no web: /oferta/123 e /l/<código> podem ser compartilhados no WhatsApp.
final rotas = GoRouter(
    // Links do site vêm com barra no fim (/mercado/big-mais/); as rotas do app não têm.
    redirect: (_, s) => s.uri.path.length > 1 && s.uri.path.endsWith('/') ? s.uri.path.substring(0, s.uri.path.length - 1) : null,
    routes: [
  // Uma pilha por aba: trocar de aba e voltar mantém a tela como estava (rolagem, busca, filtros).
  StatefulShellRoute(
    builder: (_, _, abas) => _ComAbas(abas),
    // O mesmo do StatefulShellRoute.indexedStack, mais o ExcludeFocus: a aba escondida solta o teclado.
    navigatorContainerBuilder: (_, abas, telas) => IndexedStack(index: abas.currentIndex, children: [
      for (final (i, tela) in telas.indexed)
        ExcludeFocus(excluding: i != abas.currentIndex, child: TickerMode(enabled: i == abas.currentIndex, child: tela)),
    ]),
    branches: [
      StatefulShellBranch(routes: [GoRoute(path: '/', builder: (_, _) => const SafeArea(child: InicioPage()))]),
      StatefulShellBranch(routes: [
        GoRoute(path: '/buscar', builder: (_, s) => SafeArea(child: BuscaPage(termoInicial: s.uri.queryParameters['q'] ?? ''))),
      ]),
      StatefulShellBranch(routes: [GoRoute(path: '/mercados', builder: (_, _) => const MercadosPage())]),
      StatefulShellBranch(routes: [
        GoRoute(path: '/lista', builder: (_, s) => ListaPage(abrirCompartilhar: s.uri.queryParameters['compartilhar'] == '1')),
      ]),
    ],
  ),
  // Detalhes ficam fora das abas (tela cheia, sem a barra): abrem por cima com push e o voltar do Android
  // volta à aba de onde saíram, do jeito que ela estava. Por link abrem sozinhos, com o botão Início.
  GoRoute(path: '/mercado/:slug', builder: (_, s) => MercadoPage(slug: s.pathParameters['slug']!)),
  GoRoute(path: '/oferta/:id', builder: (_, s) => OfertaPage(id: int.tryParse(s.pathParameters['id']!) ?? 0, oferta: s.extra as Oferta?)),
  GoRoute(path: '/avisos', builder: (_, _) => const MeusAvisosPage()),
  GoRoute(path: '/sobre', builder: (_, _) => const SobrePage()),
  GoRoute(path: '/l/:codigo', builder: (_, s) => ListaRecebidaPage(codigo: s.pathParameters['codigo']!)),
]);

/// Scaffold das abas: o voltar do Android fecha o menu ☰ antes de qualquer outra coisa.
final _scaffoldDasAbas = GlobalKey<ScaffoldState>();

/// As 4 abas do protótipo: Início, Buscar, Mercados, Lista.
class _ComAbas extends StatelessWidget {
  const _ComAbas(this.abas);
  final StatefulNavigationShell abas;

  /// Voltar do Android nas abas (pedido do dev, 09/11/2026): fora da Início, vai para a Início; na Início, pergunta
  /// antes de fechar o app. As telas abertas por cima (oferta, mercado...) voltam normal: estão em outra rota.
  /// No web o voltar é do navegador e não muda.
  Future<void> _voltar(BuildContext context) async {
    // o PopScope fica acima do Scaffold, então o menu aberto não segura o voltar sozinho
    if (_scaffoldDasAbas.currentState?.isDrawerOpen ?? false) return _scaffoldDasAbas.currentState!.closeDrawer();
    if (abas.currentIndex != 0) return abas.goBranch(0);
    final sair = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Sair do app?'),
        content: const Text('Você realmente quer sair do app?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sair')),
        ],
      ),
    );
    if (sair == true) await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: kIsWeb,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) _voltar(context);
      },
      child: Scaffold(
        key: _scaffoldDasAbas,
        drawer: const MenuDoApp(),
        body: abas,
        bottomNavigationBar: DaLista(
          ler: (l) => l.quantidadeTotal,
          builder: (context, n) {
            // quantos itens tem na lista, no ícone da aba
            Widget icone(IconData i) => Badge.count(count: n, isLabelVisible: n > 0, child: Icon(i));
            return NavigationBar(
              selectedIndex: abas.currentIndex,
              onDestinationSelected: (i) {
                // a aba guarda a tela, então a Lista recarrega ao voltar (sem internet, mostra o que já tinha)
                if (i == 3) Lista.minha.carregar();
                abas.goBranch(i, initialLocation: i == abas.currentIndex);
              },
              destinations: [
                const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Início'),
                const NavigationDestination(icon: Icon(Icons.search), label: 'Buscar'),
                const NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Mercados'),
                NavigationDestination(icon: icone(Icons.checklist_outlined), selectedIcon: icone(Icons.checklist), label: 'Lista'),
              ],
            );
          },
        ),
      ));
}
