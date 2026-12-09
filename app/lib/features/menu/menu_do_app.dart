import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/tema.dart';
import '../sugestao/fale_com_a_gente.dart';

/// Menu lateral (☰ na Início): o que não é do dia a dia fica aqui para não encher o topo da tela.
/// Está no Scaffold das abas (core/rotas.dart), então abre por cima da barra de abas.
class MenuDoApp extends StatelessWidget {
  const MenuDoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    // fecha o menu e faz a ação (no mesmo quadro: o context ainda vale para abrir a folha ou a tela)
    VoidCallback fechaE(void Function(BuildContext) acao) => () {
          Navigator.pop(context);
          acao(context);
        };
    return NavigationDrawer(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(28, 16, 16, 16),
        child: Text('Promoção na Mão', style: fredoka(22, cor: c.primary)),
      ),
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 28),
        leading: const Icon(Icons.feedback_outlined),
        title: const Text('Fale com a gente'),
        onTap: fechaE(faleComAGente),
      ),
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 28),
        leading: const Icon(Icons.palette_outlined),
        title: const Text('Aparência'),
        onTap: fechaE(escolherAparencia),
      ),
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 28),
        leading: const Icon(Icons.info_outline),
        title: const Text('Sobre o app'),
        onTap: fechaE((context) => context.push('/sobre')),
      ),
    ]);
  }
}

/// Folha "Aparência": tema (automático, claro, escuro) e cor do app.
void escolherAparencia(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [
          Text('Aparência', style: fredoka(22)),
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
                onSelectionChanged: (s) => escolherTemaDoApp(s.first),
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
                    onTap: () => escolherCorDoApp(cor),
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
        ]),
      ),
    );
