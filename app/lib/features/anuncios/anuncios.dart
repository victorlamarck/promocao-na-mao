import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/modelos.dart';

/// Regra do protótipo: no máximo 1 espaço de anúncio a cada 8 ofertas.
const ofertasPorAnuncio = 8;

/// Regra 10/90 (docs/design.md, "Anúncios"): de cada 10 espaços que aparecem, 1 é anúncio vendido pelo dev e os
/// outros 9 vão para a rede do Google (AdMob/AdSense) ou "Anuncie aqui".
const espacosPorVendido = 10;

/// Link de um anúncio vendido (montado pelo banco a partir da ação, migration 32 do privado): só https e telefone
/// abrem; intent:, javascript: etc. viram null.
Uri? linkDoAnuncio(String? link) {
  final uri = Uri.tryParse(link ?? '');
  if (uri == null) return null;
  if (uri.scheme == 'https' && uri.host.isNotEmpty) return uri;
  if (uri.scheme == 'tel' && RegExp(r'^\+[0-9]{12,13}$').hasMatch(uri.path)) return uri;
  return null;
}

/// Texto e ícone do botão do anúncio, pela ação cadastrada no banco.
(String, IconData) botaoDaAcao(String? acao) => switch (acao) {
      'whatsapp' => ('Chamar no WhatsApp', Icons.chat_outlined),
      'instagram' => ('Ver no Instagram', Icons.photo_camera_outlined),
      'site' => ('Ver o site', Icons.open_in_new),
      'mapa' => ('Como chegar', Icons.place_outlined),
      'ligar' => ('Ligar', Icons.call_outlined),
      _ => ('Saiba mais', Icons.arrow_forward),
    };

/// Um espaço de anúncio na lista de ofertas. [numero]: qual espaço é na tela (0, 1, 2...). O que ele mostra só é
/// decidido quando ele aparece ([Rodizio]).
class EspacoAnuncio {
  const EspacoAnuncio(this.numero);
  final int numero;
}

/// Ofertas com um [EspacoAnuncio] depois de cada [ofertasPorAnuncio].
List<Object> intercalar(List<Oferta> ofertas) {
  final lista = <Object>[];
  for (var i = 0; i < ofertas.length; i++) {
    lista.add(ofertas[i]);
    if ((i + 1) % ofertasPorAnuncio == 0) lista.add(EspacoAnuncio((i + 1) ~/ ofertasPorAnuncio - 1));
  }
  return lista;
}

/// O 10/90: um contador para o app todo, de todas as telas. Cada espaço que aparece conta 1; a cada
/// [espacosPorVendido], um é anúncio vendido (revezando os anunciantes). O começo é sorteado ao abrir o app, para
/// nem todo mundo ver o vendido logo no 1º espaço, e o 1º anunciante também: sem isso, quem abre o app poucas vezes
/// via sempre o 1º da lista.
class Rodizio {
  Rodizio([int? inicio, int? primeiroVendido])
      : _n = inicio ?? Random().nextInt(espacosPorVendido),
        _vendido = primeiroVendido ?? Random().nextInt(1000);
  int _n;
  int _vendido;

  /// O espaço que acabou de aparecer: um anúncio vendido do [formato] ou null (vez do Google). Na vez do vendido sem
  /// nenhum do formato no ar, o espaço vai para o Google.
  Anuncio? decidir(String formato, List<Anuncio> vendidos) {
    if (_n++ % espacosPorVendido != 0) return null;
    final doFormato = [for (final a in vendidos) if (a.formato == formato) a];
    return doFormato.isEmpty ? null : doFormato[_vendido++ % doFormato.length];
  }
}

/// O do app; os testes trocam por um com começo fixo.
var rodizio = Rodizio();

final _db = Supabase.instance.client;

/// Anúncios vendidos no ar hoje (os dois formatos), para o [rodizio]. Fica na memória.
var vendidos = const <Anuncio>[];
DateTime? _carregadosEm;

/// Lê os vendidos do banco; no máximo a cada 30 minutos (o main.dart chama ao abrir e cada tela com anúncio também).
Future<void> carregarVendidos() async {
  final em = _carregadosEm;
  if (em != null && DateTime.now().difference(em) < const Duration(minutes: 30)) return;
  _carregadosEm = DateTime.now();
  try {
    vendidos = (await _db.from('anuncio_vigente').select().order('id')).map(Anuncio.fromJson).toList();
  } catch (_) {
    _carregadosEm = null; // sem internet: tenta de novo na próxima tela
  }
}

/// Contagem de visualizações e cliques dos anúncios vendidos (tabela anuncio_contagem do banco, migration 32 do
/// privado), para o relatório do anunciante. Junta na memória e manda de tempos em tempos (não uma chamada por
/// anúncio visto). `null` = "Anuncie aqui" (só cliques).
class ContagemAnuncios {
  ContagemAnuncios(this._enviar);
  final Future<void> Function(List<Map<String, Object?>> itens) _enviar;

  // limites da função anuncio_registrar: 20 itens por chamada, 100 vistos e 20 cliques por item
  static const _itens = 20, _maxVistos = 100, _maxCliques = 20;
  static const espera = Duration(seconds: 30);

  final _vistos = <int?, int>{}, _cliques = <int?, int>{};
  Timer? _timer;
  var _enviando = false;

  void visto(int anuncio) => _somar(_vistos, anuncio);
  void clique(int? anuncio) => _somar(_cliques, anuncio);

  void _somar(Map<int?, int> m, int? id) {
    m.update(id, (v) => v + 1, ifAbsent: () => 1);
    _timer ??= Timer(espera, enviar);
  }

  /// Manda o que juntou (o main.dart também chama quando o app vai para o fundo). Sem internet, guarda para a próxima.
  Future<void> enviar() async {
    _timer?.cancel();
    _timer = null;
    if (_enviando) return;
    final ids = {..._vistos.keys, ..._cliques.keys}.take(_itens).toList();
    if (ids.isEmpty) return;
    final itens = <Map<String, Object?>>[
      for (final id in ids)
        {'anuncio': id, 'vistos': min(_vistos.remove(id) ?? 0, _maxVistos), 'cliques': min(_cliques.remove(id) ?? 0, _maxCliques)},
    ];
    _enviando = true;
    try {
      await _enviar(itens);
    } catch (_) {
      for (final i in itens) {
        final id = i['anuncio'] as int?;
        if (i['vistos'] case final int v when v > 0) _vistos.update(id, (x) => x + v, ifAbsent: () => v);
        if (i['cliques'] case final int c when c > 0) _cliques.update(id, (x) => x + c, ifAbsent: () => c);
      }
    } finally {
      _enviando = false;
    }
    if (_vistos.isNotEmpty || _cliques.isNotEmpty) _timer ??= Timer(espera, enviar);
  }
}

final contagem = ContagemAnuncios((itens) => _db.rpc('anuncio_registrar', params: {'origem': 'app', 'contagens': itens}));
