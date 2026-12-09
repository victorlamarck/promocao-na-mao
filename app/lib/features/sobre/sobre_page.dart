import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config.dart';
import '../../core/tema.dart';
import '../../core/versao.dart';
import '../sugestao/fale_com_a_gente.dart';

/// "Sobre o app" (ícone ⓘ na Início): a versão, atualizar (se a loja tem uma mais nova), avaliar, falar com a gente
/// e a política de privacidade.
class SobrePage extends StatelessWidget {
  const SobrePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Scaffold(
      appBar: AppBar(title: const Text('Sobre o app')),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Promoção na Mão', style: fredoka(24, cor: c.primary)),
                Text(
                  'Ofertas dos supermercados de Governador Valadares numa lista só.',
                  style: TextStyle(color: c.onSurfaceVariant),
                ),
              ],
            ),
          ),
          ValueListenableBuilder(
            valueListenable: versaoNova,
            builder: (_, nova, _) => ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text('Versão $versaoMostrada'),
              subtitle: Text(nova ? 'Tem versão nova na loja' : 'Versão do app instalada'),
              trailing: nova ? FilledButton(onPressed: atualizarApp, child: const Text('Atualizar')) : null,
            ),
          ),
          if (podeAvaliar)
            ListTile(
              leading: const Icon(Icons.star_outline),
              title: const Text('Avaliar o app'),
              subtitle: const Text('Gostando? Sua avaliação ajuda mais gente a achar o app.'),
              onTap: avaliarNaLoja,
            ),
          ListTile(
            leading: const Icon(Icons.feedback_outlined),
            title: const Text('Fale com a gente'),
            subtitle: const Text('Sugestão ou problema no app'),
            onTap: () => faleComAGente(context),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Política de privacidade'),
            onTap: () => launchUrl(Uri.parse(linkDoSite('/privacidade')), mode: LaunchMode.externalApplication),
          ),
        ],
      ),
    );
  }
}
