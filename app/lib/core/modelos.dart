// Modelos das views da API (docs/banco.md, "API para o app"). fromJson à mão.
// Dinheiro chega como número do Postgres (numeric); no app só é exibido, nunca somado.

import 'config.dart';

double? _num(Object? v) => (v as num?)?.toDouble();

class Oferta {
  Oferta.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        textoOriginal = j['texto_original'] as String,
        preco = _num(j['preco']),
        precoDe = _num(j['preco_de']),
        precoClube = _num(j['preco_clube']),
        precoPor = j['preco_por'] as String,
        condicao = j['condicao'] as String?,
        restricaoTipo = j['restricao_tipo'] as String?,
        restricaoLojas = (j['restricao_lojas'] as List?)?.cast<int>() ?? const [],
        secao = j['secao'] as String?,
        validadeFim = DateTime.parse(j['validade_fim'] as String),
        redeId = j['rede_id'] as int,
        redeNome = j['rede_nome'] as String,
        redeSlug = j['rede_slug'] as String,
        itens = (j['itens'] as List).cast<Map<String, dynamic>>(),
        precoReferencia = _num(j['preco_referencia']),
        unidadeReferencia = j['unidade_referencia'] as String?,
        precoComparado = _num(j['preco_comparado']),
        unidadeComparada = j['unidade_comparada'] as String?,
        foto = j['foto'] as String?,
        categoria = j['categoria'] as String?;

  final int id;
  final String textoOriginal;
  final double? preco, precoDe, precoClube, precoReferencia;
  final String precoPor;
  final String? condicao, restricaoTipo, secao, unidadeReferencia;

  /// Só nas ofertas de comparar_oferta: R$/kg, l ou un do item que casou (numa oferta "A ou B" o
  /// precoReferencia é nulo, mas o item comparado tem preço por unidade).
  final double? precoComparado;
  final String? unidadeComparada;

  /// R$/kg, l ou un para mostrar e comparar: o do item comparado, senão o da oferta.
  double? get porUnidadeValor => precoComparado ?? precoReferencia;
  String? get porUnidadeTipo => unidadeComparada ?? unidadeReferencia;
  final List<int> restricaoLojas;
  final DateTime validadeFim;
  final int redeId;
  final String redeNome, redeSlug;
  final List<Map<String, dynamic>> itens;

  /// Caminho da foto do produto no R2 (a do 1º item que tem foto; migration 22 do privado); nulo sem foto.
  final String? foto;
  String? get fotoUrl => foto == null ? null : '$fotosUrl/$foto';

  /// Categoria principal do produto ("Mercearia", "Bebidas"...; migration 23 do privado): ícone quando não há foto.
  final String? categoria;

  /// Código do produto do catálogo (migration 20), para o aviso "produto em oferta"; nulo se a oferta não tem
  /// produto ou se as alternativas ("A ou B") são produtos diferentes.
  String? get produtoCodigo {
    final codigos = itens.map((i) => i['produto_codigo'] as String?).toSet();
    return codigos.length == 1 ? codigos.first : null;
  }

  /// Produto do catálogo para o gráfico de preço: o do 1º item que tem um.
  // shortcut: numa oferta "A ou B" de produtos diferentes, mostra só o histórico do 1º.
  int? get produtoId => itens.map((i) => i['produto_id'] as int?).nonNulls.firstOrNull;

  /// Nome para o card, montado dos itens (o texto do encarte às vezes traz preço e regras):
  /// "Macarrão Espaguete ou Macarrão Cortado Don Sapore". Sem itens, o texto do encarte.
  String get nome {
    if (itens.isEmpty) return textoOriginal;
    String junta(List<Object?> partes) => partes.whereType<String>().join(' ');
    final marcas = itens.map((i) => i['marca']).toSet();
    if (marcas.length == 1) return junta([itens.map((i) => i['nome']).whereType<String>().toSet().join(' ou '), marcas.first]);
    return itens.map((i) => junta([i['nome'], i['marca']])).toSet().join(' ou ');
  }

  /// Tamanho da embalagem para o selo na foto do card ("430g", "1,5l", "c/12"; "1kg ou 2kg" se as alternativas
  /// diferem). Nulo no vendido a peso (o preço já é do kg), quando algum item não tem tamanho e no "1 un".
  String? get tamanho {
    if (precoPor != 'embalagem') return null;
    String numero(num n) => n == n.roundToDouble() ? n.toInt().toString() : n.toString().replaceAll('.', ',');
    final tamanhos = <String>{};
    for (final i in itens) {
      final q = i['quantidade'] as num?, u = i['unidade'] as String?;
      if (q == null || u == null) return null;
      if (u == 'un' && q == 1) continue;
      tamanhos.add(u == 'un' ? 'c/${numero(q)}' : '${numero(q)}$u');
    }
    return tamanhos.isEmpty ? null : tamanhos.join(' ou ');
  }

  /// Oferta de folheto de atacado (a rede pode ter um de varejo e um de atacado, com produtos iguais):
  /// a condição começa com "preço de atacado".
  // shortcut: depende do texto da extração; virar coluna na API se outra rede tiver folheto de atacado.
  bool get atacado => condicao?.startsWith('preço de atacado') ?? false;

  /// Partes da condição para mostrar, sem o "preço não impresso no encarte" da extração: a tela já diz
  /// "Preço só na loja" e explica (o Boa do Dia do Atacadão não traz preço).
  // shortcut: as partes vêm separadas por ";" e com esses começos na extração; se mudar, o card volta a repetir.
  Iterable<String> get _partesCondicao =>
      (condicao ?? '').split(';').map((p) => p.trim()).where((p) => p.isNotEmpty && !p.startsWith('preço não impresso'));

  /// Condição inteira para a tela da oferta; nulo se não sobrar nada.
  String? get condicaoTexto => _partesCondicao.isEmpty ? null : _partesCondicao.join('; ');

  /// Condição para o card, sem o que ele já mostra: o "preço de atacado: ..." (selo "Preço de atacado") e o
  /// "preço clube: ..." quando há preço de clube (etiqueta "R$ X com bigmais+"). O texto todo fica na tela da oferta.
  String? get condicaoCurta {
    final resto = _partesCondicao
        .where((p) => !p.startsWith('preço de atacado') && !(precoClube != null && p.startsWith('preço clube')))
        .join('; ');
    return resto.isEmpty ? null : resto;
  }
}

/// Ids das ofertas com o menor R$/kg, R$/l ou R$/un entre as que têm a mesma unidade (selo "Mais barato").
/// Só conta unidade com 2 ofertas ou mais: sozinha não é "mais barata" que nada.
Set<int> maisBaratas(List<Oferta> ofertas) {
  final porTipo = <String, List<Oferta>>{};
  for (final o in ofertas) {
    if (o.porUnidadeValor != null && o.porUnidadeTipo != null) (porTipo[o.porUnidadeTipo!] ??= []).add(o);
  }
  return {
    for (final grupo in porTipo.values.where((g) => g.length > 1))
      for (final o in grupo)
        if (o.porUnidadeValor == grupo.map((o) => o.porUnidadeValor!).reduce((a, b) => a < b ? a : b)) o.id,
  };
}

/// Resposta de comparar_oferta: o mesmo produto em outros encartes e os parecidos (outra marca ou tamanho).
class Comparacao {
  Comparacao.fromJson(Map<String, dynamic> j)
      : mesmo = (j['mesmo'] as List).map((o) => Oferta.fromJson(o as Map<String, dynamic>)).toList(),
        similares = (j['similares'] as List).map((o) => Oferta.fromJson(o as Map<String, dynamic>)).toList();

  const Comparacao.vazia()
      : mesmo = const [],
        similares = const [];

  final List<Oferta> mesmo, similares;
}

class Rede {
  Rede.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        nome = j['nome'] as String,
        slug = j['slug'] as String,
        ofertas = j['ofertas'] as int,
        lojas = j['lojas'] as int,
        ate = DateTime.parse(j['ate'] as String),
        // pode faltar no cache salvo por uma versão anterior
        atualizadoEm = j['atualizado_em'] == null ? null : DateTime.parse(j['atualizado_em'] as String).toLocal();

  final int id, ofertas, lojas;
  final String nome, slug;
  final DateTime ate;
  final DateTime? atualizadoEm;
}

class Anuncio {
  Anuncio.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        formato = j['formato'] as String,
        titulo = j['titulo'] as String,
        texto = j['texto'] as String?,
        imagemUrl = j['imagem_url'] as String?,
        // link pronto, montado pelo banco a partir da ação (migration 32 do privado): WhatsApp, Instagram, site, mapa, ligar
        linkUrl = j['link_url'] as String?,
        acao = j['acao'] as String?,
        // cupom do comércio local (migration 30 do privado); vale até o fim do anúncio
        cupomCodigo = j['cupom_codigo'] as String?,
        cupomRegra = j['cupom_regra'] as String?,
        fim = j['fim'] == null ? null : DateTime.parse(j['fim'] as String);

  final int id;
  final String formato, titulo;
  final String? texto, imagemUrl, linkUrl, acao, cupomCodigo, cupomRegra;
  final DateTime? fim;
}
