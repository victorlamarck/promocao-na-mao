import { test } from 'node:test';
import assert from 'node:assert/strict';
import { decidir, rodizioNovo, botaoDaAcao, linkDoAnuncio, Contagem } from './anuncios.ts';

test('10/90: exatamente 1 a cada 10 espaços é vendido, revezando', () => {
  const r = { n: 0, v: 0 };
  const espacos = Array.from({ length: 30 }, () => decidir(r, ['a', 'b']));
  assert.deepEqual(espacos.filter(Boolean), ['a', 'b', 'a']);
  assert.equal(espacos[0], 'a');
  assert.ok(espacos.slice(1, 10).every((x) => x === null)); // os 9 do Google / "Anuncie aqui"
  // começo sorteado: com o contador em 7, o vendido cai no 4º espaço
  const r2 = { n: 7, v: 0 };
  assert.deepEqual([1, 2, 3, 4].map(() => decidir(r2, ['x'])), [null, null, null, 'x']);
  // vez do vendido sem nenhum: o espaço fica com o Google (e o contador anda)
  const r3 = { n: 0, v: 0 };
  assert.equal(decidir(r3, []), null);
  assert.equal(r3.n, 1);
  assert.ok(rodizioNovo(0.99).n === 9 && rodizioNovo(0).n === 0);
  // o 1º anunciante também é sorteado: com dois no ar, metade das visitas começa por cada um
  assert.equal(decidir({ ...rodizioNovo(0, 0), n: 0 }, ['a', 'b']), 'a');
  assert.equal(decidir({ ...rodizioNovo(0, 0.001), n: 0 }, ['a', 'b']), 'b');
});

test('ação do anúncio: botão e links aceitos', () => {
  assert.equal(botaoDaAcao('whatsapp'), 'Chamar no WhatsApp');
  assert.equal(botaoDaAcao('mapa'), 'Como chegar');
  assert.equal(botaoDaAcao(null), 'Saiba mais');
  assert.equal(linkDoAnuncio('https://wa.me/5533999999999'), 'https://wa.me/5533999999999');
  assert.equal(linkDoAnuncio('tel:+553332710000'), 'tel:+553332710000');
  assert.equal(linkDoAnuncio('javascript:alert(1)'), undefined);
  assert.equal(linkDoAnuncio('http://padaria.com.br'), undefined);
  assert.equal(linkDoAnuncio(null), undefined);
});

test('contagem: junta, respeita os limites da função e devolve se falhar', () => {
  const c = new Contagem();
  for (let i = 0; i < 150; i++) c.visto(1);
  c.clique(1);
  c.clique(null);
  const itens = c.retirar();
  assert.deepEqual(itens, [{ anuncio: 1, vistos: 100, cliques: 1 }, { anuncio: null, vistos: 0, cliques: 1 }]);
  assert.ok(c.vazia);
  c.devolver(itens);
  assert.deepEqual(c.retirar(), itens);
});
