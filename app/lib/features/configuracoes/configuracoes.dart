import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/analytics.dart';
import '../../core/config.dart';
import '../../core/tema.dart';
import '../../core/versao.dart';
import '../sugestao/fale_com_a_gente.dart';

/// Folha "Configurações" (ícone de engrenagem na Início, ao lado do sino): um menu com Fale com a gente, Aparência e
/// Sobre o app. Cada item troca o conteúdo DENTRO da mesma folha (seta para voltar ao menu), sem fechar e abrir outra:
/// a altura acompanha com AnimatedSize e o conteúdo troca com um esmaecer curto. O voltar do Android, numa tela
/// de dentro, volta ao menu; no menu, fecha a folha.
Future<void> abrirConfiguracoes(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true, // por cima da barra de abas
      isScrollControlled: true, // o teclado do Fale com a gente não cobre o botão Enviar
      showDragHandle: true,
      builder: (_) => const _Configuracoes(),
    );

enum _Tela {
  menu('Configurações', Icons.settings_outlined),
  fale('Fale com a gente', Icons.feedback_outlined),
  aparencia('Aparência', Icons.palette_outlined),
  sobre('Sobre o app', Icons.info_outline);

  const _Tela(this.titulo, this.icone);
  final String titulo;
  final IconData icone;
}

class _Configuracoes extends StatefulWidget {
  const _Configuracoes();

  @override
  State<_Configuracoes> createState() => _ConfiguracoesState();
}

class _ConfiguracoesState extends State<_Configuracoes> {
  var _tela = _Tela.menu;

  void _ir(_Tela tela) => setState(() => _tela = tela);

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _tela == _Tela.menu,
        onPopInvokedWithResult: (saiu, _) {
          if (!saiu) _ir(_Tela.menu);
        },
        child: SingleChildScrollView(
          // rola quando falta altura (teclado aberto em paisagem ou celular pequeno)
          padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              // a tela que sai e a que entra no mesmo lugar, presas no topo (o padrão centraliza e "pula")
              layoutBuilder: (atual, anteriores) =>
                  Stack(alignment: Alignment.topCenter, children: [...anteriores, ?atual]),
              child: KeyedSubtree(key: ValueKey(_tela), child: _conteudo()),
            ),
          ),
        ),
      );

  Widget _conteudo() => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (_tela != _Tela.menu)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: IconButton(
                  tooltip: 'Voltar', onPressed: () => _ir(_Tela.menu), icon: const Icon(Icons.arrow_back)),
            ),
          Expanded(child: Text(_tela.titulo, style: fredoka(22))),
        ]),
        const SizedBox(height: 12),
        switch (_tela) {
          _Tela.menu => Column(children: [
              for (final t in [_Tela.fale, _Tela.aparencia, _Tela.sobre])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(t.icone),
                  title: Text(t.titulo),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _ir(t),
                ),
            ]),
          _Tela.fale => const FaleComAGente(),
          _Tela.aparencia => const _Aparencia(),
          _Tela.sobre => const _Sobre(),
        },
      ]);
}

/// Tema (automático, claro, escuro) e cor do app.
class _Aparencia extends StatelessWidget {
  const _Aparencia();

  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [
      const Text('Tema', style: TextStyle(fontWeight: FontWeight.w700)),
      ValueListenableBuilder(
        valueListenable: temaDoApp,
        builder: (context, atual, _) => SizedBox(
          width: double.infinity,
          child: SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            // sem ícone: "Automático" quebrava em duas linhas num celular de 412 dp
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Automático')),
              ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Escuro')),
            ],
            selected: {atual},
            onSelectionChanged: (s) {
              evento('tema_escolhido', {'tema': s.first.name});
              escolherTemaDoApp(s.first);
            },
          ),
        ),
      ),
      const Text('Cor', style: TextStyle(fontWeight: FontWeight.w700)),
      ValueListenableBuilder(
        valueListenable: corDoApp,
        builder: (context, atual, _) => Wrap(spacing: 12, children: [
          for (final (cor, nome) in coresDoApp)
            // O círculo mostra a cor que o app usa neste tema (no escuro o grafite sumia no fundo).
            if (temaApp(cor, Theme.of(context).brightness).colorScheme case final esquema)
            Semantics(
              label: 'Usar $nome',
              selected: atual == cor,
              button: true,
              child: InkResponse(
                onTap: () {
                  evento('cor_escolhida', {'cor': nome});
                  escolherCorDoApp(cor);
                },
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: esquema.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: atual == cor ? Theme.of(context).colorScheme.onSurface : Colors.transparent, width: 3),
                  ),
                  child: atual == cor ? Icon(Icons.check, color: esquema.onPrimary) : null,
                ),
              ),
            ),
        ]),
      ),
      ]);
}

/// A versão instalada (com Atualizar se a loja tem uma mais nova), avaliar na loja e a política de privacidade.
class _Sobre extends StatelessWidget {
  const _Sobre();

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Promoção na Mão: ofertas dos supermercados de Governador Valadares numa lista só.',
          style: TextStyle(color: c.onSurfaceVariant)),
      const SizedBox(height: 8),
      ValueListenableBuilder(
        valueListenable: versaoNova,
        builder: (_, nova, _) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.info_outline),
          title: Text('Versão $versaoMostrada'),
          subtitle: Text(nova ? 'Tem versão nova na loja' : 'Versão do app instalada'),
          trailing: nova ? FilledButton(onPressed: atualizarApp, child: const Text('Atualizar')) : null,
        ),
      ),
      if (podeAvaliar)
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.star_outline),
          title: Text('Avaliar o app'),
          subtitle: Text('Gostando? Sua avaliação ajuda mais gente a achar o app.'),
          onTap: avaliarNaLoja,
        ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.privacy_tip_outlined),
        title: const Text('Política de privacidade'),
        onTap: () => launchUrl(Uri.parse(linkDoSite('/privacidade')), mode: LaunchMode.externalApplication),
      ),
    ]);
  }
}
