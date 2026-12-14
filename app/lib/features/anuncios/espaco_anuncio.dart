import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../core/analytics.dart';
import '../../core/config.dart';
import '../../core/formato.dart';
import '../../core/modelos.dart';
import '../../core/tema.dart';
import '../../core/widgets.dart';
import 'admob.dart' if (dart.library.js_interop) 'adsense_web.dart';
import 'anuncios.dart';

/// Selo obrigatório em tudo que é pago (docs/design.md, "Anúncios").
class SeloAnuncio extends StatelessWidget {
  const SeloAnuncio({super.key, this.texto = 'Anúncio'});
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: context.cores.tertiaryContainer, borderRadius: BorderRadius.circular(8)),
        child: Text(texto, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.cores.onTertiaryContainer)),
      );
}

/// Os espaços de anúncio de uma tela (docs/design.md, "Anúncios"). Cada espaço decide o que mostra uma vez, quando
/// aparece ([rodizio], o 10/90), e guarda: rolar para cima e para baixo não troca o anúncio. Um anúncio vendido conta
/// 1 visualização por espaço nesta tela. Criado no State da tela; tela nova (ou a mesma aberta de novo) decide de novo.
class EspacosDaTela {
  EspacosDaTela(this.formato, this.espaco);

  /// Formato do banco: feed (no meio das ofertas) ou banner (página da oferta).
  final String formato;

  /// Onde está, para o Analytics: inicio, mercado, busca ou oferta.
  final String espaco;

  final _decididos = <int, Anuncio?>{};
  final _vistos = <int>{};

  /// O espaço [numero] (0, 1, 2... na ordem da tela).
  Widget espacoNumero(int numero) => _Espaco(this, numero);

  Anuncio? _decidir(int numero) => _decididos.putIfAbsent(numero, () => rodizio.decidir(formato, vendidos));

  void _viu(int numero, Anuncio a) {
    if (!_vistos.add(numero)) return;
    contagem.visto(a.id);
    evento('anuncio_visto', {'anuncio_id': a.id, 'espaco': espaco});
  }
}

class _Espaco extends StatelessWidget {
  const _Espaco(this.tela, this.numero);
  final EspacosDaTela tela;
  final int numero;

  @override
  Widget build(BuildContext context) {
    final a = tela._decidir(numero);
    if (a == null) {
      final reserva = _AnuncieAqui(tela.espaco);
      return blocoAdsense(selo: const SeloAnuncio(), reserva: reserva) ?? reserva;
    }
    return _AoSerVisto(
      chave: '${identityHashCode(tela)}:$numero',
      aoVer: () => tela._viu(numero, a),
      child: _AnuncioVendido(a, tela.espaco),
    );
  }
}

/// Visualização de verdade (o padrão do mercado de anúncios): pelo menos metade na tela por 1 segundo. Contar no
/// build inflaria o número, porque a lista monta os itens um pouco antes de eles entrarem na tela.
class _AoSerVisto extends StatefulWidget {
  const _AoSerVisto({required this.chave, required this.aoVer, required this.child});
  final String chave;
  final VoidCallback aoVer;
  final Widget child;

  @override
  State<_AoSerVisto> createState() => _AoSerVistoState();
}

class _AoSerVistoState extends State<_AoSerVisto> {
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => VisibilityDetector(
        key: ValueKey('anuncio-visto-${widget.chave}'),
        onVisibilityChanged: (info) {
          if (info.visibleFraction >= 0.5) {
            _timer ??= Timer(const Duration(seconds: 1), widget.aoVer);
          } else {
            _timer?.cancel();
            _timer = null;
          }
        },
        child: widget.child,
      );
}

/// Anúncio vendido: a arte larga do anunciante (1200×370, Guia do Anunciante no privado) ocupa o espaço, com o selo
/// "Patrocinado" e o botão da ação por cima. Sem arte (ou se ela não carregar), o título e o texto no lugar.
/// O cupom, quando há, vem numa faixa embaixo.
class _AnuncioVendido extends StatelessWidget {
  const _AnuncioVendido(this.a, this.espaco);
  final Anuncio a;
  final String espaco;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final uri = linkDoAnuncio(a.linkUrl);
    final (rotulo, icone) = botaoDaAcao(a.acao);
    final imagem = a.imagemUrl;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
        container: true,
        button: uri != null,
        excludeSemantics: true,
        label: ['Patrocinado', a.titulo, ?a.texto, if (uri != null) rotulo].join('. '),
        child: Material(
          color: c.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: c.outlineVariant)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: uri == null
                ? null
                : () {
                    contagem.clique(a.id);
                    evento('anuncio_clique', {'anuncio_id': a.id, 'espaco': espaco});
                    launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
            child: SizedBox(
              height: alturaDoEspaco,
              child: Stack(fit: StackFit.expand, children: [
                if (imagem != null)
                  Image.network(imagem, fit: BoxFit.cover, errorBuilder: (_, _, _) => _TextoDoAnuncio(a))
                else
                  _TextoDoAnuncio(a),
                const Positioned(top: 8, left: 8, child: SeloAnuncio(texto: 'Patrocinado')),
                if (uri != null) Positioned(right: 8, bottom: 8, child: _BotaoDaAcao(rotulo, icone)),
              ]),
            ),
          ),
        ),
      ),
      if (a.cupomCodigo != null || a.cupomRegra != null) _Cupom(a),
    ]);
  }
}

/// No lugar da arte: título e texto embaixo do selo, uma linha cada (limites do Guia do Anunciante: 40 e 80).
class _TextoDoAnuncio extends StatelessWidget {
  const _TextoDoAnuncio(this.a);
  final Anuncio a;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 36, 12, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(a.titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          if (a.texto case final t?)
            Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: context.cores.onSurfaceVariant)),
        ]),
      );
}

/// O botão desenhado por cima da arte. Só aparência: o toque é do anúncio inteiro.
class _BotaoDaAcao extends StatelessWidget {
  const _BotaoDaAcao(this.rotulo, this.icone);
  final String rotulo;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
        Icon(icone, size: 16, color: c.onPrimary),
        Text(rotulo, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.onPrimary)),
      ]),
    );
  }
}

/// Espaço sem anúncio (nem vendido, nem do Google): o convite ao comércio local. O toque também é contado.
class _AnuncieAqui extends StatelessWidget {
  const _AnuncieAqui(this.espaco);
  final String espaco;

  @override
  Widget build(BuildContext context) {
    // contatoAnuncie é da config do dev (WhatsApp ou mailto: no prod)
    final uri = Uri.tryParse(contatoAnuncie);
    return Semantics(
      container: true,
      label: 'Anúncio',
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: uri == null
              ? null
              : () {
                  contagem.clique(null);
                  evento('anuncie_aqui_clique', {'espaco': espaco});
                  launchUrl(uri, mode: LaunchMode.externalApplication);
                },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SeloAnuncio(),
              const SizedBox(height: 8),
              const Text('Anuncie aqui', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('Seu comércio para quem está fazendo as compras em Governador Valadares.',
                  style: TextStyle(fontSize: 13, color: context.cores.onSurfaceVariant)),
              const SizedBox(height: 8),
              Text('Quero anunciar', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: context.cores.primary)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Cupom do comércio local: código (toque copia), regra e validade (o fim do anúncio).
class _Cupom extends StatelessWidget {
  const _Cupom(this.a);
  final Anuncio a;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final codigo = a.cupomCodigo;
    final detalhe = [a.cupomRegra, if (a.fim != null) 'até ${diaMes(a.fim!)}'].whereType<String>().join(' · ');
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
          color: c.secondaryContainer, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.outlineVariant)),
      child: Row(children: [
        Icon(Icons.local_offer_outlined, size: 18, color: c.onSecondaryContainer),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (codigo != null)
              Text('Cupom $codigo', style: TextStyle(fontWeight: FontWeight.w800, color: c.onSecondaryContainer)),
            if (detalhe.isNotEmpty)
              Text(detalhe, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.onSecondaryContainer)),
          ]),
        ),
        if (codigo != null)
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: codigo));
              evento('cupom_copiado', {'anuncio_id': a.id});
              avisar(context, 'Cupom $codigo copiado', verLista: false);
            },
            child: const Text('Copiar'),
          ),
      ]),
    );
  }
}
