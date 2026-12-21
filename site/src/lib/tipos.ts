// Tipos de produto com página fixa (/ofertas/<slug>/): "café em oferta em Governador Valadares". O endereço não muda
// quando a oferta vence, então o Google tem tempo de conhecer a página (a de cada oferta some com o encarte).
// Quem é do tipo sai do nome do item ("Café Moído Intenso"), que começa pelo produto: por isso as regras olham o começo.
import type { Oferta } from './formato';

export interface Tipo {
  slug: string;
  nome: string;
  /** no meio da frase: "ofertas de café" */
  frase: string;
  /** unidade que compara as embalagens (a do `unidade_referencia` do banco) */
  por: 'kg' | 'l' | 'un';
  /** começo do nome, sem acento e em minúsculas */
  sim: RegExp;
  /** tira o que começa igual e é outra coisa */
  nao?: RegExp;
  parecidos: string[];
}

export const tipos: Tipo[] = [
  { slug: 'cafe', nome: 'Café', frase: 'café', por: 'kg', sim: /^cafe\b/, nao: /supercoffee|com leite|gelado/, parecidos: ['leite', 'acucar', 'biscoito'] },
  { slug: 'arroz', nome: 'Arroz', frase: 'arroz', por: 'kg', sim: /^arroz\b/, nao: /\bprot|doce|cne|fgo/, parecidos: ['feijao', 'oleo-de-soja', 'macarrao'] },
  { slug: 'feijao', nome: 'Feijão', frase: 'feijão', por: 'kg', sim: /^feijao\b/, parecidos: ['arroz', 'carne-suina', 'linguica'] },
  { slug: 'acucar', nome: 'Açúcar', frase: 'açúcar', por: 'kg', sim: /^acucar\b/, parecidos: ['cafe', 'leite', 'leite-condensado'] },
  { slug: 'oleo-de-soja', nome: 'Óleo de soja', frase: 'óleo de soja', por: 'l', sim: /^oleo (de )?soja\b/, parecidos: ['azeite', 'arroz', 'feijao'] },
  { slug: 'leite', nome: 'Leite', frase: 'leite', por: 'l', sim: /^leite\b/, nao: /condensado|de coco|fermentado|\bpo\b|corporal|hidratante/, parecidos: ['cafe', 'iogurte', 'queijo'] },
  { slug: 'macarrao', nome: 'Macarrão', frase: 'macarrão', por: 'kg', sim: /^(macarrao|massa (com ovos|de semola|fresca)|espaguete)\b/, parecidos: ['molho-de-tomate', 'queijo', 'azeite'] },
  { slug: 'molho-de-tomate', nome: 'Molho e extrato de tomate', frase: 'molho e extrato de tomate', por: 'kg', sim: /^(molho de tomate|extrato de tomate|passata)\b/, parecidos: ['macarrao', 'carne-bovina', 'queijo'] },
  { slug: 'azeite', nome: 'Azeite', frase: 'azeite', por: 'l', sim: /^azeite\b/, nao: /dende/, parecidos: ['oleo-de-soja', 'macarrao', 'vinho'] },
  { slug: 'leite-condensado', nome: 'Leite condensado', frase: 'leite condensado', por: 'kg', sim: /^leite condensado\b/, parecidos: ['chocolate', 'leite', 'acucar'] },
  { slug: 'biscoito', nome: 'Biscoito', frase: 'biscoito', por: 'kg', sim: /^(biscoito|bolacha|wafer)\b/, nao: /de queijo/, parecidos: ['chocolate', 'cafe', 'iogurte'] },
  { slug: 'chocolate', nome: 'Chocolate e bombom', frase: 'chocolate e bombom', por: 'kg', sim: /^(chocolate|bombom)\b/, nao: /\bpo\b/, parecidos: ['panetone', 'biscoito', 'leite-condensado'] },
  { slug: 'panetone', nome: 'Panetone', frase: 'panetone', por: 'kg', sim: /^(panett?one|chocott?one)\b/, parecidos: ['chocolate', 'vinho', 'biscoito'] },
  { slug: 'cerveja', nome: 'Cerveja', frase: 'cerveja', por: 'l', sim: /^(cerveja|chopp)\b/, nao: /de vinho/, parecidos: ['refrigerante', 'carne-bovina', 'linguica'] },
  { slug: 'refrigerante', nome: 'Refrigerante', frase: 'refrigerante', por: 'l', sim: /^(kit )?refrigerante\b/, parecidos: ['cerveja', 'biscoito', 'frango'] },
  { slug: 'vinho', nome: 'Vinho', frase: 'vinho', por: 'l', sim: /^vinho\b/, parecidos: ['queijo', 'cerveja', 'azeite'] },
  { slug: 'frango', nome: 'Frango', frase: 'frango', por: 'kg', sim: /^(frango|asa\b|(coxa|sobrecoxa|coxinha da asa|meio (da |de )?asa)|peito de frango|file de peito|file(zinho)? (de peito|sassami)|filezinho|(pe|figado|moela|coracao|sambiquira) de frango)/, parecidos: ['carne-suina', 'linguica', 'carne-bovina'] },
  { slug: 'carne-bovina', nome: 'Carne bovina', frase: 'carne bovina', por: 'kg', sim: /^(picanha|alcatra|miolo d[ae] alcatra|contra ?file|file mignon|bife|lagarto|patinho|maca (de peito|bovina)|cupim|fraldinha|costela|musculo|acem|coxao|cha de|capa de file|capa file|peito (bovino|brisket)|paleta|maminha|chorizo|carne|file de costela|bisteca t|cowboy)\b/, nao: /suin|cozid|brasato|frango|vegetal/, parecidos: ['carne-suina', 'frango', 'linguica'] },
  { slug: 'carne-suina', nome: 'Carne suína', frase: 'carne suína', por: 'kg', sim: /^(pernil|lombo|costelinha|panceta|copa lombo|toucinho|barriga|(bisteca|picanha|alcatra|costela|carne moida|paleta|file mignon) suin)/, parecidos: ['carne-bovina', 'linguica', 'frango'] },
  { slug: 'linguica', nome: 'Linguiça', frase: 'linguiça', por: 'kg', sim: /^linguica\b/, parecidos: ['carne-suina', 'cerveja', 'carne-bovina'] },
  { slug: 'queijo', nome: 'Queijo', frase: 'queijo', por: 'kg', sim: /^(queijo|mussarela|mucarela|muzzarela)\b/, parecidos: ['presunto', 'vinho', 'manteiga'] },
  { slug: 'presunto', nome: 'Presunto e mortadela', frase: 'presunto e mortadela', por: 'kg', sim: /^(presunto|apresuntado|mortadela)\b/, parecidos: ['queijo', 'manteiga', 'linguica'] },
  { slug: 'iogurte', nome: 'Iogurte', frase: 'iogurte', por: 'kg', sim: /^iogurte\b/, parecidos: ['leite', 'queijo', 'biscoito'] },
  { slug: 'manteiga', nome: 'Manteiga e margarina', frase: 'manteiga e margarina', por: 'kg', sim: /^(manteiga|margarina)\b/, parecidos: ['queijo', 'presunto', 'cafe'] },
  { slug: 'ovos', nome: 'Ovos', frase: 'ovos', por: 'un', sim: /^ovos?\b/, nao: /codorna|pascoa|chocolate/, parecidos: ['frango', 'manteiga', 'leite'] },
  { slug: 'frutas-e-verduras', nome: 'Frutas, verduras e legumes', frase: 'frutas, verduras e legumes', por: 'kg', sim: /^(abacate|abacaxi|abobora|abobrinha|alface|alho\b|ameixa|banana|batata (doce|inglesa|lavada|baroa)|berinjela|beterraba|brocolis|cebola|cebolinha|cenoura|cereja|chuchu|coco (verde|seco)|couve|goiaba|inhame|jilo|kiwi|laranja|limao|maca\b|mamao|mandioca|manga|maracuja|melancia|melao|mexerica|morango|pepino|pera\b|pessego|pimentao|quiabo|repolho|tangerina|tomate|uva\b|vagem)/, nao: /peito|bovina|conserva|calda|congelad|sec[ao]|passa|pelado|polpa|empanad/, parecidos: ['ovos', 'arroz', 'frango'] },
  { slug: 'sabao-para-roupa', nome: 'Sabão para roupa', frase: 'sabão para roupa', por: 'kg', sim: /^(kit )?(lava[- ]roupas|sabao (em po|liquido))/, parecidos: ['papel-higienico', 'fralda'] },
  { slug: 'papel-higienico', nome: 'Papel higiênico', frase: 'papel higiênico', por: 'un', sim: /^papel higienico\b/, parecidos: ['sabao-para-roupa', 'fralda'] },
  { slug: 'fralda', nome: 'Fralda', frase: 'fralda', por: 'un', sim: /^fraldas?\b/, parecidos: ['papel-higienico', 'leite', 'sabao-para-roupa'] },
  { slug: 'racao', nome: 'Ração para cães e gatos', frase: 'ração para cães e gatos', por: 'kg', sim: /^(racao|alimento umido)\b/, parecidos: ['frango', 'papel-higienico'] },
];

const semAcento = (s: string) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().trim();
const doTipo = (t: Tipo, nome: string) => { const n = semAcento(nome); return t.sim.test(n) && !t.nao?.test(n); };

/** O tipo da oferta: todos os itens dela têm de ser dele ("Presunto ou Queijo" não entra em nenhum). */
export const tipoDaOferta = (o: Pick<Oferta, 'itens'>): Tipo | undefined =>
  tipos.find((t) => o.itens.length > 0 && o.itens.every((i) => doTipo(t, i.nome ?? '')));

/** As ofertas do tipo, da mais em conta para a mais cara por kg, litro ou unidade; depois as que não dá para comparar. */
export function ofertasDoTipo(t: Tipo, ofertas: Oferta[]): Oferta[] {
  const comparavel = (o: Oferta) => o.preco_referencia != null && o.unidade_referencia === t.por;
  const valor = (o: Oferta) => (comparavel(o) ? o.preco_referencia! : Math.min(o.preco ?? Infinity, o.preco_clube ?? Infinity));
  return ofertas.filter((o) => tipoDaOferta(o) === t)
    .sort((a, b) => Number(comparavel(b)) - Number(comparavel(a)) || (valor(a) < valor(b) ? -1 : valor(a) > valor(b) ? 1 : a.id - b.id));
}
