// node --test (Node 24 roda TypeScript direto). Mesmos casos do app/test/logica_test.dart.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { reais, valeAte, nomeDaOferta, tamanho, intercalar, distanciaKm, textoDistancia, porUnidade, avisoValidade, hojeEmGV, atualizadoEm, atacado, condicaoCurta, condicaoTexto, type Oferta } from './formato.ts';

test('atacado: selo e condição curta no card', () => {
  const com = (condicao: string | null) => ({ condicao }) as Oferta;
  const atac = 'preço de atacado: vale na compra em quantidade (mesma fragrância/sabor)';
  assert.equal(atacado(com(atac)), true);
  assert.equal(condicaoCurta(com(atac)), null);
  assert.equal(condicaoCurta(com(`${atac}; leve 12 pague 11`)), 'leve 12 pague 11');
  assert.equal(atacado(com('leve 12 pague 11')), false);
  assert.equal(condicaoCurta(com('leve 12 pague 11')), 'leve 12 pague 11');
  assert.equal(atacado(com(null)), false);
});

test('condição curta: sem o preço clube que o card já mostra (regra do app)', () => {
  const com = (condicao: string, preco_clube: number | null = 14.9) => ({ condicao, preco_clube }) as Oferta;
  assert.equal(condicaoCurta(com('preço clube: exclusivo bigmais+ você')), null);
  assert.equal(condicaoCurta(com('preço clube: exclusivo bigmais+ você; ganhe +1 selinho extra comprando 1 un.')),
    'ganhe +1 selinho extra comprando 1 un.');
  assert.equal(condicaoCurta(com('preço por quilo na peça;preço clube: exclusivo Meu BH')), 'preço por quilo na peça');
  assert.equal(condicaoCurta(com('preço app: exclusivo no app Meu Atacadão')), 'preço app: exclusivo no app Meu Atacadão'); // só "preço clube" sai
  // sem preço de clube no card, a condição é a única informação: fica
  assert.equal(condicaoCurta(com('preço clube: exclusivo bigmais+ você', null)), 'preço clube: exclusivo bigmais+ você');
});

test('reais', () => {
  assert.equal(reais(4.99), 'R$ 4,99');
  assert.equal(reais(1234.5), 'R$ 1.234,50');
  assert.equal(reais(0), 'R$ 0,00');
});

test('validade: 03/11/2026 é terça', () => assert.equal(valeAte('2026-11-03'), 'Vale até terça, 03/11'));

test('nome da oferta', () => {
  assert.equal(nomeDaOferta({ itens: [{ nome: 'Arroz 5kg', marca: 'Camil' }], texto_original: 'x' }), 'Arroz 5kg Camil');
  assert.equal(nomeDaOferta({ itens: [{ nome: 'A' }, { nome: 'B' }], texto_original: 'A ou B R$ 1,99' }), 'A ou B');
  const t = 'Mac Espag ou Cortado Don Sapore 400g R$ 1,99';
  assert.equal(nomeDaOferta({ itens: [{ nome: 'Macarrão Espaguete', marca: 'Don Sapore' }, { nome: 'Macarrão Cortado', marca: 'Don Sapore' }], texto_original: t }),
    'Macarrão Espaguete ou Macarrão Cortado Don Sapore');
  assert.equal(nomeDaOferta({ itens: [{ nome: 'Cerveja Pilsen', marca: 'Brahma' }, { nome: 'Cerveja Pilsen', marca: 'Skol' }], texto_original: t }),
    'Cerveja Pilsen Brahma ou Cerveja Pilsen Skol');
  assert.equal(nomeDaOferta({ itens: [], texto_original: t }), t);

});

test('tamanho da embalagem: selo na foto do card (igual ao app)', () => {
  const emb = (itens: Oferta['itens'], preco_por = 'embalagem') => tamanho({ itens, preco_por });
  assert.equal(emb([{ quantidade: 430, unidade: 'g' }]), '430g');
  assert.equal(emb([{ quantidade: 1.5, unidade: 'l' }]), '1,5l');
  assert.equal(emb([{ quantidade: 32, unidade: 'un' }]), 'c/32');
  assert.equal(emb([{ quantidade: 1, unidade: 'un' }]), null);
  assert.equal(emb([{ quantidade: 1, unidade: 'kg' }, { quantidade: 2, unidade: 'kg' }]), '1kg ou 2kg');
  assert.equal(emb([{ quantidade: 500, unidade: 'ml' }, { quantidade: null, unidade: 'ml' }]), null); // "A/B" não distribuído
  assert.equal(emb([{ quantidade: 1, unidade: 'kg' }], 'kg'), null);
});

test('anúncio a cada 8 ofertas, nunca sobrando no fim sem 8 antes', () => {
  const r = intercalar([...Array(17).keys()], ['a', 'b', 'c'], 8);
  assert.deepEqual(r.map((x) => ('anuncio' in x ? x.anuncio : '.')).join(''), '........a........b.');
  assert.equal(intercalar([1, 2], ['a'], 8).length, 2);
});

test('distância', () => {
  assert.ok(Math.abs(distanciaKm(-18.85, -41.95, -18.86, -41.95) - 1.11) < 0.01);
  assert.equal(textoDistancia(0.83), '800 m');
  assert.equal(textoDistancia(2.14), '2,1 km');
});

test('preço por unidade', () => {
  assert.equal(porUnidade(4.76, 'kg'), 'R$ 4,76 o kg');
  assert.equal(porUnidade(null, 'kg'), null);
  assert.equal(porUnidade(9.98, 'l', 4.99), 'R$ 9,98 o litro');
  assert.equal(porUnidade(4.99, 'kg', 4.99), null); // igual ao preço: não repete
  assert.equal(porUnidade(1.5, 'un', 9), 'R$ 1,50 cada'); // pacote
  assert.equal(porUnidade(3.49, 'un', 3.49), null); // unidade solta: "cada" repetiria o preço
  assert.equal(porUnidade(2.5, null), null);
});

test('avisoValidade: hoje, amanhã, venceu, e nada quando falta mais', () => {
  assert.equal(avisoValidade('2026-10-20', '2026-10-20'), 'Vence hoje');
  assert.equal(avisoValidade('2026-11-01', '2026-10-31'), 'Vence amanhã');
  assert.equal(avisoValidade('2026-10-19', '2026-10-20'), 'Encarte venceu');
  assert.equal(avisoValidade('2026-10-25', '2026-10-20'), null);
});

test('hojeEmGV usa o fuso de Brasília', () => {
  assert.equal(hojeEmGV(new Date('2026-10-21T02:30:00Z')), '2026-10-20'); // 23:30 em GV
});

test('atualizadoEm na hora de GV', () => {
  assert.equal(atualizadoEm('2026-10-21T11:12:00+00:00'), 'Ofertas atualizadas em 21/10 às 08:12');
  assert.equal(atualizadoEm('2026-10-21T02:30:00Z'), 'Ofertas atualizadas em 20/10 às 23:30');
});

test('Boa do Dia: sem o "preço não impresso no encarte" (a página diz "Preço só na loja")', () => {
  const com = (condicao: string) => ({ condicao, preco_clube: null }) as Oferta;
  const boa = 'Boa do Dia: só sexta 04/12/26; preço não impresso no encarte';
  assert.equal(condicaoCurta(com(boa)), 'Boa do Dia: só sexta 04/12/26');
  assert.equal(condicaoTexto(com(boa)), 'Boa do Dia: só sexta 04/12/26');
  assert.equal(condicaoTexto(com('preço não impresso no encarte')), null);
});
