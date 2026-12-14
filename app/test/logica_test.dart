import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:promocao_na_mao/core/analytics.dart';
import 'package:promocao_na_mao/core/avaliacao.dart';
import 'package:promocao_na_mao/core/formato.dart';
import 'package:promocao_na_mao/core/localizacao.dart';
import 'package:promocao_na_mao/core/modelos.dart';
import 'package:promocao_na_mao/core/paginador.dart';
import 'package:promocao_na_mao/features/anuncios/anuncios.dart';

Oferta oferta(int id) => Oferta.fromJson({
      'id': id, 'texto_original': 'Item $id', 'preco': 4.99, 'preco_por': 'embalagem',
      'validade_fim': '2026-11-03', 'rede_id': 4, 'rede_nome': 'Big Mais', 'rede_slug': 'big-mais',
      'itens': [{'nome': 'Isotônico', 'marca': 'Powerade', 'quantidade': 500, 'unidade': 'ml'}],
    });

Anuncio anuncio(int id) => Anuncio.fromJson({'id': id, 'formato': 'feed', 'titulo': 'A$id'});

void main() {
  test('reais', () {
    expect(reais(4.99), 'R\$ 4,99');
    expect(reais(29), 'R\$ 29,00');
    expect(reais(1234.5), 'R\$ 1.234,50');
  });

  test('quando os dados foram atualizados', () {
    final quando = DateTime(2026, 10, 19, 8, 5);
    expect(atualizado(quando, DateTime(2026, 10, 19, 23, 59)), 'Atualizado hoje às 08:05');
    expect(atualizado(quando, DateTime(2026, 10, 20, 0, 1)), 'Atualizado ontem às 08:05');
    expect(atualizado(quando, DateTime(2026, 10, 22)), 'Atualizado em 19/10 às 08:05');
  });

  test('validade em português simples', () {
    final fim = DateTime(2026, 11, 3); // terça
    expect(valeAte(fim), 'Vale até terça, 03/11');
    expect(faltam(fim, DateTime(2026, 10, 18, 23, 59)), 'Faltam 16 dias');
    expect(faltam(fim, DateTime(2026, 11, 2)), 'Falta 1 dia');
    expect(faltam(fim, DateTime(2026, 11, 3, 8)), 'Vence hoje');
    expect(avisoValidade(fim, DateTime(2026, 11, 3, 23)), 'Vence hoje');
    expect(avisoValidade(fim, DateTime(2026, 11, 2)), 'Vence amanhã');
    expect(avisoValidade(fim, DateTime(2026, 11, 4)), 'Encarte venceu');
    expect(avisoValidade(fim, DateTime(2026, 10, 31)), isNull);
    expect(porUnidade(4.76, 'kg'), 'R\$ 4,76 o kg');
    expect(porUnidade(null, 'kg'), isNull);
    expect(porUnidade(1.99, 'l'), 'R\$ 1,99 o litro');
    expect(porUnidade(12.99, 'kg', preco: 12.99), isNull); // repetiria o preço
    expect(porUnidade(1.5, 'un', preco: 9), 'R\$ 1,50 cada'); // pacote: o "cada" diz algo a mais
    expect(porUnidade(3.5, 'un', preco: 3.5), isNull);
  });

  test('nome do card: montado dos itens, sem o preço do texto do encarte', () {
    expect(oferta(1).nome, 'Isotônico Powerade');
    Oferta com(List<Map<String, dynamic>> itens) => Oferta.fromJson({
          'id': 1, 'texto_original': 'Mac Espag ou Cortado Don Sapore 400g R\$ 1,99', 'preco_por': 'embalagem',
          'validade_fim': '2026-11-03', 'rede_id': 4, 'rede_nome': 'Mart Minas', 'rede_slug': 'mart-minas', 'itens': itens,
        });
    expect(com([{'nome': 'Macarrão Espaguete', 'marca': 'Don Sapore'}, {'nome': 'Macarrão Cortado', 'marca': 'Don Sapore'}]).nome,
        'Macarrão Espaguete ou Macarrão Cortado Don Sapore');
    expect(com([{'nome': 'Cerveja Pilsen', 'marca': 'Brahma'}, {'nome': 'Cerveja Pilsen', 'marca': 'Skol'}]).nome,
        'Cerveja Pilsen Brahma ou Cerveja Pilsen Skol');
    expect(com([{'nome': 'Leite', 'marca': null}, {'nome': 'Leite', 'marca': null}]).nome, 'Leite');
    expect(com([]).nome, 'Mac Espag ou Cortado Don Sapore 400g R\$ 1,99');

    // tamanho da embalagem: selo na foto do card (o nome fica sem ele)
    expect(com([{'nome': 'Filé de Salmão Pedaço', 'marca': 'Bem Fresco', 'quantidade': 430, 'unidade': 'g'}]).tamanho, '430g');
    expect(com([{'nome': 'Refrigerante', 'marca': 'Sukita', 'quantidade': 1.5, 'unidade': 'l'}]).tamanho, '1,5l');
    expect(com([{'nome': 'Papel Higiênico', 'marca': 'Mili', 'quantidade': 32, 'unidade': 'un'}]).tamanho, 'c/32');
    expect(com([{'nome': 'Panela', 'marca': 'Tramontina', 'quantidade': 1, 'unidade': 'un'}]).tamanho, isNull);
    expect(com([{'nome': 'Arroz Japonês', 'marca': 'Rei Arthur', 'quantidade': 1, 'unidade': 'kg'},
      {'nome': 'Arroz Parboilizado', 'marca': 'Rei Arthur', 'quantidade': 2, 'unidade': 'kg'}]).tamanho, '1kg ou 2kg');
    expect(com([{'nome': 'Amaciante', 'marca': 'Downy', 'quantidade': 500, 'unidade': 'ml'},
      {'nome': 'Amaciante', 'marca': 'Comfort', 'quantidade': null, 'unidade': 'ml'}]).tamanho, isNull); // "A/B" não distribuído
    Oferta aPeso(Map<String, dynamic> j) => Oferta.fromJson({...j, 'preco_por': 'kg'});
    expect(aPeso({'id': 1, 'texto_original': 'x', 'validade_fim': '2026-11-03', 'rede_id': 4, 'rede_nome': 'M', 'rede_slug': 'm',
      'itens': [{'nome': 'Melancia', 'marca': null, 'quantidade': 1, 'unidade': 'kg'}]}).tamanho, isNull);

    // aviso de produto: só quando a oferta é de um produto só do catálogo
    expect(com([{'nome': 'Café', 'produto_codigo': 'cafe-pilao-500g'}]).produtoCodigo, 'cafe-pilao-500g');
    expect(com([{'nome': 'Café', 'produto_codigo': 'cafe-pilao-500g'}, {'nome': 'Café', 'produto_codigo': 'cafe-pilao-500g'}]).produtoCodigo,
        'cafe-pilao-500g');
    expect(com([{'nome': 'Café', 'produto_codigo': 'cafe-pilao-500g'}, {'nome': 'Café', 'produto_codigo': 'cafe-melitta-500g'}]).produtoCodigo,
        isNull);
    expect(com([{'nome': 'Café', 'produto_codigo': null}]).produtoCodigo, isNull);

    // atacado: selo "Preço de atacado" e, no card, a condição sem o que o selo já diz
    Oferta cond(String? condicao, {double? clube}) => Oferta.fromJson({
          'id': 1, 'texto_original': 'Café', 'preco_por': 'embalagem', 'condicao': condicao, 'preco_clube': clube,
          'validade_fim': '2026-11-03', 'rede_id': 4, 'rede_nome': 'Mart Minas', 'rede_slug': 'mart-minas', 'itens': [],
        });
    // clube: o card já mostra "R$ 14,90 com bigmais+"; a parte "preço clube: ..." da condição só repetiria
    const clube = 'preço clube: exclusivo bigmais+ você';
    expect(cond(clube, clube: 14.9).condicaoCurta, isNull);
    expect(cond('preço por quilo na peça; $clube', clube: 14.9).condicaoCurta, 'preço por quilo na peça');
    expect(cond(clube).condicaoCurta, clube); // sem preço de clube no card, a condição é a única que avisa
    const atac = 'preço de atacado: vale na compra em quantidade (mesma fragrância/sabor)';
    expect(cond(atac).atacado, isTrue);
    expect(cond(atac).condicaoCurta, isNull);
    expect(cond('$atac; leve 12 pague 11').condicaoCurta, 'leve 12 pague 11');
    expect(cond('leve 12 pague 11').atacado, isFalse);
    expect(cond('leve 12 pague 11').condicaoCurta, 'leve 12 pague 11');
    expect(cond(null).atacado, isFalse);
    // Boa do Dia do Atacadão: sem preço; "preço não impresso no encarte" não aparece (a tela diz "Preço só na loja")
    const boa = 'Boa do Dia: só sexta 04/12/26; preço não impresso no encarte';
    expect(cond(boa).condicaoCurta, 'Boa do Dia: só sexta 04/12/26');
    expect(cond(boa).condicaoTexto, 'Boa do Dia: só sexta 04/12/26');
    expect(cond('preço não impresso no encarte').condicaoTexto, isNull);
    expect(cond('$atac; leve 12 pague 11').condicaoTexto, '$atac; leve 12 pague 11');
    expect(com([]).produtoCodigo, isNull);
  });

  test('1 espaço de anúncio a cada 8 ofertas, numerados', () {
    final ofertas = List.generate(20, oferta);
    final espacos = intercalar(ofertas).whereType<EspacoAnuncio>().toList();
    expect(intercalar(ofertas)[8], isA<EspacoAnuncio>());
    expect(espacos.map((e) => e.numero), [0, 1]);
    expect(intercalar(ofertas.sublist(0, 7)).whereType<EspacoAnuncio>(), isEmpty);
  });

  test('10/90: exatamente 1 a cada 10 espaços é vendido, revezando, só do formato', () {
    final vendidos = [anuncio(1), anuncio(2), Anuncio.fromJson({'id': 3, 'formato': 'banner', 'titulo': 'B'})];
    final r = Rodizio(0, 0);
    final feed = [for (var i = 0; i < 30; i++) r.decidir('feed', vendidos)?.id];
    expect(feed.where((id) => id != null), [1, 2, 1]); // espaços 1, 11 e 21: revezando os dois do feed
    expect(feed[0], 1);
    expect(feed.sublist(1, 10), everyElement(isNull)); // os 9 do Google
    // começo sorteado no meio: o vendido cai no 4º espaço (o contador anda de 7 para 10)
    final r2 = Rodizio(7);
    expect([for (var i = 0; i < 4; i++) r2.decidir('banner', vendidos)?.id], [null, null, null, 3]);
    // o 1º anunciante também é sorteado: começando no 2º, o revezamento é 2, 1
    final r3 = Rodizio(0, 1);
    expect([for (var i = 0; i < 11; i++) r3.decidir('feed', vendidos)?.id].whereType<int>(), [2, 1]);
    // vez do vendido sem nenhum do formato: vai para o Google
    expect(Rodizio(0).decidir('banner', [anuncio(1)]), isNull);
    expect(Rodizio(0).decidir('feed', []), isNull);
  });

  test('ação do anúncio: texto do botão e links aceitos', () {
    expect(botaoDaAcao('whatsapp').$1, 'Chamar no WhatsApp');
    expect(botaoDaAcao('mapa').$1, 'Como chegar');
    expect(botaoDaAcao(null).$1, 'Saiba mais'); // anúncio antigo, sem ação
    expect(linkDoAnuncio('https://wa.me/5533999999999'), isNotNull);
    expect(linkDoAnuncio('tel:+553332710000'), isNotNull);
    expect(linkDoAnuncio('tel:*#06#'), isNull);
    expect(linkDoAnuncio('javascript:alert(1)'), isNull);
    expect(linkDoAnuncio('http://padaria.com.br'), isNull);
    expect(linkDoAnuncio(null), isNull);
  });

  test('contagem dos anúncios: junta, manda a cada 30 s e guarda se falhar', () {
    fakeAsync((tempo) {
      final enviados = <List<Map<String, Object?>>>[];
      var falhar = true;
      final c = ContagemAnuncios((itens) async {
        if (falhar) throw Exception('sem internet');
        enviados.add(itens);
      });
      c.visto(1);
      c.visto(1);
      c.clique(1);
      c.clique(null); // "Anuncie aqui"
      tempo.elapse(const Duration(seconds: 29));
      expect(enviados, isEmpty); // ainda juntando
      tempo.elapse(const Duration(seconds: 1)); // 1ª tentativa falha: guarda
      falhar = false;
      c.visto(2);
      tempo.elapse(ContagemAnuncios.espera);
      expect(enviados, hasLength(1));
      expect(enviados.single, unorderedEquals([
        {'anuncio': 1, 'vistos': 2, 'cliques': 1},
        {'anuncio': null, 'vistos': 0, 'cliques': 1},
        {'anuncio': 2, 'vistos': 1, 'cliques': 0},
      ]));
      tempo.elapse(const Duration(minutes: 5));
      expect(enviados, hasLength(1)); // nada novo, nada enviado
    });
  });

  test('avaliação: nunca na 1ª abertura e no máximo 1 vez a cada 90 dias', () {
    final agora = DateTime(2026, 11, 20);
    expect(devePedirAvaliacao(aberturas: 1, agora: agora), isFalse);
    expect(devePedirAvaliacao(aberturas: 2, agora: agora), isTrue);
    expect(devePedirAvaliacao(aberturas: 9, ultimoPedido: agora.subtract(const Duration(days: 89)), agora: agora), isFalse);
    expect(devePedirAvaliacao(aberturas: 9, ultimoPedido: agora.subtract(const Duration(days: 90)), agora: agora), isTrue);
  });

  test('eventos ao aparecer: uma vez por chave em cada tela', () {
    novaTela();
    expect(eventoUmaVezPorTela('anuncio_visto', 'inicio:1'), isTrue);
    expect(eventoUmaVezPorTela('anuncio_visto', 'inicio:1'), isFalse); // rolou e voltou: não conta de novo
    expect(eventoUmaVezPorTela('anuncio_visto', 'busca:1'), isTrue);
    expect(eventoUmaVezPorTela('lista_comparada', 'inicio:1'), isTrue); // outro evento, conta separada
    novaTela(); // o main.dart zera ao trocar de tela
    expect(eventoUmaVezPorTela('anuncio_visto', 'inicio:1'), isTrue);
    novaTela();
  });

  test('origem da oferta: a tela anterior, o link ou o aviso', () {
    novaTela('/buscar');
    novaTela('/oferta/:id');
    expect(nomeDaTela(), 'oferta');
    expect(origemDaTela(abertaDireto: false), 'busca');
    expect(origemDaTela(abertaDireto: true), 'link'); // sem tela atrás: veio por link
    novaTela('/oferta/:id'); // oferta aberta a partir da comparação de outra oferta
    expect(origemDaTela(abertaDireto: false), 'oferta');
    veioDeAviso(); // tocou na notificação: vale mais que a tela anterior, e só uma vez
    expect(origemDaTela(abertaDireto: false), 'aviso');
    expect(origemDaTela(abertaDireto: false), 'oferta');
    expect(nomeDaTela('/mercado/:slug'), 'mercado');
    expect(nomeDaTela('/l/:codigo'), 'lista_recebida');
    novaTela();
  });

  test('tempo em faixas', () {
    expect(faixaDeTempo(const Duration(milliseconds: 400)), 'ate_1s');
    expect(faixaDeTempo(const Duration(milliseconds: 2999)), '1_a_3s');
    expect(faixaDeTempo(const Duration(seconds: 3)), '3_a_6s');
    expect(faixaDeTempo(const Duration(seconds: 9)), 'mais_6s');
  });

  test('link de anúncio: só https abre', () {
    expect(linkDoAnuncio('https://bigmais.com.br/oferta')?.host, 'bigmais.com.br');
    for (final ruim in ['tel:33999999999', 'intent://x#Intent;end', 'javascript:alert(1)', 'http://x.com', 'https:', 'nada', '', null]) {
      expect(linkDoAnuncio(ruim), isNull, reason: '$ruim');
    }
  });

  test('paginador: páginas seguidas, fim e resposta antiga descartada', () async {
    final dados = List.generate(30, (i) => i);
    final p = Paginador<int>((de, ate) async => dados.sublist(de, (ate + 1).clamp(0, dados.length)), porPagina: 24);
    await p.proxima(() {});
    expect(p.itens.length, 24);
    expect(p.fim, isFalse);
    await p.proxima(() {});
    expect(p.itens, dados);
    expect(p.fim, isTrue);

    final lenta = Paginador<int>((de, ate) => Future.delayed(const Duration(milliseconds: 20), () => [99]));
    final antiga = lenta.proxima(() {});
    lenta.reiniciar();
    await antiga;
    expect(lenta.itens, isEmpty);
  });

  test('distância entre lojas de GV', () {
    // Atacadão (Travessa Rio Bahia) → Big Mais Vila Isa: ~2 km em linha reta
    final d = distanciaKm(-18.87923, -41.95878, -18.89751, -41.948715);
    expect(d, closeTo(2.27, 0.05));
    expect(textoDistancia(0.8), '800 m');
    expect(textoDistancia(1.44), '1,4 km');
  });

  Oferta comUnidade(int id, double? valor, String? tipo, {bool comparada = false}) => Oferta.fromJson({
        ...{'id': id, 'texto_original': 'Item $id', 'preco': 4.99, 'preco_por': 'embalagem', 'validade_fim': '2026-11-03',
            'rede_id': 4, 'rede_nome': 'Big Mais', 'rede_slug': 'big-mais', 'itens': []},
        if (comparada) ...{'preco_comparado': valor, 'unidade_comparada': tipo}
        else ...{'preco_referencia': valor, 'unidade_referencia': tipo},
      });

  test('selo "mais barato": menor R\$ por unidade entre as da mesma unidade', () {
    final ofertas = [
      comUnidade(1, 9.90, 'l'),
      comUnidade(2, 7.14, 'l'), // mais barata por litro
      comUnidade(3, 4.00, 'kg'), // única por kg: não ganha selo
      comUnidade(4, null, null), // "A ou B" sem preço por unidade
      comUnidade(5, 7.14, 'l', comparada: true), // empate: as duas ganham
    ];
    expect(maisBaratas(ofertas), {2, 5});
    expect(maisBaratas([]), isEmpty);
  });

  test('comparação: preço do item comparado vale mais que o da oferta', () {
    final c = Comparacao.fromJson({
      'mesmo': [],
      'similares': [
        {'id': 9, 'texto_original': 'Iate ou Coroa 2L', 'preco': 3.99, 'preco_por': 'embalagem', 'validade_fim': '2026-10-25',
         'rede_id': 1, 'rede_nome': 'Coelho Diniz', 'rede_slug': 'coelho-diniz', 'itens': [],
         'preco_referencia': null, 'unidade_referencia': null, 'preco_comparado': 1.995, 'unidade_comparada': 'l'},
      ],
    });
    expect(c.mesmo, isEmpty);
    expect((c.similares.single.porUnidadeValor, c.similares.single.porUnidadeTipo), (1.995, 'l'));
    expect(oferta(1).porUnidadeValor, isNull);
  });
}
