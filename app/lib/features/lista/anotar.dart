import 'package:flutter/material.dart';

import '../../core/widgets.dart';
import 'lista.dart';

/// "Anotar": item escrito à mão, sem mercado (ex.: pão francês). Usado na Início e na tela da lista.
/// [verLista] liga o "Ver lista" do aviso; na própria lista ele não faz sentido.
Future<void> anotarNaLista(BuildContext context, {bool verLista = true}) async {
  final texto = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => const _FolhaAnotar());
  if (texto == null || texto.trim().isEmpty || !context.mounted) return;
  try {
    await Lista.minha.anotar(texto);
    if (context.mounted) avisar(context, 'Anotado na lista', verLista: verLista);
  } catch (_) {
    if (context.mounted) avisar(context, 'Não deu para anotar agora. Tenta de novo?', verLista: false);
  }
}

/// Folha do "Anotar": devolve o texto ao fechar. Dona do próprio campo.
class _FolhaAnotar extends StatefulWidget {
  const _FolhaAnotar();

  @override
  State<_FolhaAnotar> createState() => _FolhaAnotarState();
}

class _FolhaAnotarState extends State<_FolhaAnotar> {
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: TextField(
          controller: _texto,
          autofocus: true,
          maxLength: 120, // limite do banco (lista_item.texto)
          textInputAction: TextInputAction.done,
          onSubmitted: (t) => Navigator.pop(context, t),
          decoration: InputDecoration(
            labelText: 'Anotar item na lista',
            hintText: 'Ex.: pão francês',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            suffixIcon: IconButton(tooltip: 'Anotar', onPressed: () => Navigator.pop(context, _texto.text), icon: const Icon(Icons.add)),
          ),
        ),
      );
}
