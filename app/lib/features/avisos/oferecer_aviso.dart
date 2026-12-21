import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/analytics.dart';
import '../../core/modelos.dart';
import '../../core/tema.dart';
import 'avisos.dart';

/// Oferece o sino do produto logo depois de a pessoa pôr a oferta na lista (docs/app.md#avisos-de-ofertas-novas-push):
/// no máximo 1 vez por dia, e nunca mais depois de [maxRecusas] "Agora não".
const maxRecusas = 2;
const _oferecidoEm = 'aviso_oferecido_em', _recusas = 'aviso_recusas';

/// A regra, sem o celular.
bool deveOferecerAviso({required int recusas, DateTime? ultimaVez, required DateTime agora}) =>
    recusas < maxRecusas && (ultimaVez == null || !DateUtils.isSameDay(ultimaVez, agora));

/// Devolve true se a folha apareceu (ela já diz que o item entrou na lista: não mostrar o aviso de baixo também).
Future<bool> oferecerAviso(BuildContext context, Oferta o) async {
  final codigo = o.produtoCodigo;
  if (codigo == null || !avisosDisponiveis || avisoProduto.ligados.value.contains(codigo)) return false;
  final prefs = await SharedPreferences.getInstance();
  final ultima = prefs.getInt(_oferecidoEm);
  final recusas = prefs.getInt(_recusas) ?? 0;
  if (!context.mounted ||
      !deveOferecerAviso(
          recusas: recusas,
          ultimaVez: ultima == null ? null : DateTime.fromMillisecondsSinceEpoch(ultima),
          agora: DateTime.now())) {
    return false;
  }
  await prefs.setInt(_oferecidoEm, DateTime.now().millisecondsSinceEpoch);
  if (!context.mounted) return false;
  final sim = await showModalBottomSheet<bool>(
        context: context,
        useRootNavigator: true, // por cima da barra de abas
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => FolhaAviso(nome: o.nome),
      ) ??
      false; // fechou sem responder: conta como "Agora não"
  evento('aviso_oferecido', {'resposta': sim ? 'sim' : 'nao'});
  if (!sim) {
    await prefs.setInt(_recusas, recusas + 1);
  } else if (context.mounted) {
    await BotaoAviso.produto(codigo: codigo, nome: o.nome).alternarEAvisar(context);
  }
  return true;
}

/// A pergunta. Devolve true em "Me avise".
class FolhaAviso extends StatelessWidget {
  const FolhaAviso({super.key, required this.nome});
  final String nome;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
            Row(spacing: 6, children: [
              Icon(Icons.check_circle, size: 20, color: context.cores.primary),
              const Expanded(child: Text('Adicionado à lista', style: TextStyle(fontWeight: FontWeight.w700))),
            ]),
            Text('Avisar na próxima oferta?', style: fredoka(22)),
            Text('Quando $nome entrar em oferta de novo, a gente avisa no seu celular.', maxLines: 4, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.notifications_none),
              label: const Text('Me avise'),
            ),
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Agora não'),
            ),
          ]),
        ),
      );
}
