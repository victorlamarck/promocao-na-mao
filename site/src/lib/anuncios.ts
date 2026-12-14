// Regras dos anúncios (docs/design.md, "Anúncios"), iguais às do app: 10/90, ação do toque e contagem.
// Só lógica, sem navegador: testada em anuncios.test.ts. O que mexe na página está em anuncios-navegador.ts.

/** De cada 10 espaços que aparecem, 1 é anúncio vendido; os outros 9 são do Google ou "Anuncie aqui". */
export const espacosPorVendido = 10;

/** Onde o contador está: `n` = espaços que já apareceram nesta visita, `v` = qual vendido é o próximo. */
export interface Rodizio { n: number; v: number }

/** O começo é sorteado nos dois: em que espaço cai o 1º vendido (`n`) e qual anunciante vem primeiro (`v`). Sem o
 * sorteio do `v`, quem abre o site poucas vezes via sempre o 1º da lista e os outros quase nunca apareciam. */
export const rodizioNovo = (sorteio = Math.random(), sorteioVendido = Math.random()): Rodizio =>
  ({ n: Math.floor(sorteio * espacosPorVendido), v: Math.floor(sorteioVendido * 1000) });

/** O espaço que acabou de aparecer: um dos `vendidos` (revezando) ou null (vez do Google). Anda o contador. */
export function decidir<A>(r: Rodizio, vendidos: A[]): A | null {
  if (r.n++ % espacosPorVendido !== 0 || vendidos.length === 0) return null;
  return vendidos[r.v++ % vendidos.length];
}

/** Texto do botão pela ação cadastrada no banco (migration 32 do privado). */
export const botaoDaAcao = (acao: string | null) =>
  ({ whatsapp: 'Chamar no WhatsApp', instagram: 'Ver no Instagram', site: 'Ver o site', mapa: 'Como chegar', ligar: 'Ligar' })[acao ?? ''] ??
  'Saiba mais';

/** O link que o banco montou: só https e telefone abrem (nada de javascript: e afins). */
export function linkDoAnuncio(link: string | null): string | undefined {
  if (!link) return undefined;
  if (/^https:\/\/[^\s]+$/.test(link)) return link;
  if (/^tel:\+[0-9]{12,13}$/.test(link)) return link;
  return undefined;
}

export interface ItemContagem { anuncio: number | null; vistos: number; cliques: number }

/** Junta vistos e cliques para mandar de uma vez à função anuncio_registrar. `null` = "Anuncie aqui". */
export class Contagem {
  private vistos = new Map<number | null, number>();
  private cliques = new Map<number | null, number>();

  visto(id: number) { this.vistos.set(id, (this.vistos.get(id) ?? 0) + 1); }
  clique(id: number | null) { this.cliques.set(id, (this.cliques.get(id) ?? 0) + 1); }
  get vazia() { return this.vistos.size === 0 && this.cliques.size === 0; }

  /** Tira o que juntou, nos limites da função: até 20 itens, 100 vistos e 20 cliques por item. */
  retirar(): ItemContagem[] {
    const ids = [...new Set([...this.vistos.keys(), ...this.cliques.keys()])].slice(0, 20);
    const itens = ids.map((id) => ({ anuncio: id, vistos: Math.min(this.vistos.get(id) ?? 0, 100), cliques: Math.min(this.cliques.get(id) ?? 0, 20) }));
    for (const id of ids) { this.vistos.delete(id); this.cliques.delete(id); }
    return itens;
  }

  /** O envio falhou (sem internet): volta para a próxima. */
  devolver(itens: ItemContagem[]) {
    for (const i of itens) {
      if (i.vistos) this.vistos.set(i.anuncio, (this.vistos.get(i.anuncio) ?? 0) + i.vistos);
      if (i.cliques) this.cliques.set(i.anuncio, (this.cliques.get(i.anuncio) ?? 0) + i.cliques);
    }
  }
}
