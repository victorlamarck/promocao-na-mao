import test from 'node:test';
import assert from 'node:assert/strict';
import { ofertasDoTipo, tipoDaOferta, tipos } from './tipos.ts';
import type { Oferta } from './formato.ts';

const slug = (...nomes: string[]) => tipoDaOferta({ itens: nomes.map((nome) => ({ nome })) })?.slug;

test('tipoDaOferta: pelo começo do nome, sem confundir com o que só leva o ingrediente', () => {
  assert.equal(slug('Café Moído Intenso'), 'cafe');
  assert.equal(slug('Cápsula de Café'), undefined);
  assert.equal(slug('Leite Longa Vida Integral'), 'leite');
  assert.equal(slug('Leite Condensado'), 'leite-condensado');
  assert.equal(slug('Leite em Pó Integral'), undefined);
  assert.equal(slug('Chopp de Vinho Lata'), undefined);
  assert.equal(slug('Biscoito de Queijo'), undefined);
  assert.equal(slug('Picanha Suína Temperada'), 'carne-suina');
  assert.equal(slug('Picanha Bovina Resfriada'), 'carne-bovina');
  assert.equal(slug('Maçã de Peito Bovina'), 'carne-bovina');
  assert.equal(slug('Maçã Gala'), 'frutas-e-verduras');
  assert.equal(slug('Tomate Pelado'), undefined);
  assert.equal(slug('Lava-Louças'), undefined);
});

test('tipoDaOferta: etiqueta com produtos de tipos diferentes não entra em nenhum', () => {
  assert.equal(slug('Presunto', 'Apresuntado'), 'presunto');
  assert.equal(slug('Presunto', 'Queijo Mussarela'), undefined);
  assert.equal(slug(), undefined);
});

test('ofertasDoTipo: do menor preço por kg para o maior; sem comparação, no fim', () => {
  const cafe = (id: number, preco: number, ref: number | null) =>
    ({ id, preco, preco_clube: null, preco_referencia: ref, unidade_referencia: ref ? 'kg' : null, itens: [{ nome: 'Café' }] }) as Oferta;
  assert.deepEqual(ofertasDoTipo(tipos[0], [cafe(1, 5, null), cafe(2, 30, 60), cafe(3, 20, 80)]).map((o) => o.id), [2, 3, 1]);
});

test('os parecidos existem e nenhum slug se repete', () => {
  const slugs = tipos.map((t) => t.slug);
  assert.equal(new Set(slugs).size, slugs.length);
  for (const t of tipos) for (const p of t.parecidos) assert.ok(slugs.includes(p) && p !== t.slug, `${t.slug} → ${p}`);
});
