// Os espaços de anúncio da página, no navegador (o HTML é gerado no build, então a conta do 10/90 é feita aqui,
// a cada vez que a página abre). Cada espaço chega com o "Anuncie aqui" e, num <template>, os anúncios vendidos do
// formato dele (components/Anuncio.astro). O contador fica na sessão: continua de uma página para a outra.
import { supabaseUrl, supabaseChave } from './config';
import { Contagem, decidir, rodizioNovo, type Rodizio } from './anuncios';

const CHAVE = 'anuncios_rodizio';

function lerRodizio(): Rodizio {
  try {
    const r = JSON.parse(sessionStorage.getItem(CHAVE) ?? 'null');
    if (Number.isInteger(r?.n) && Number.isInteger(r?.v)) return r;
  } catch { /* sem sessionStorage (aba anônima travada): começa de novo */ }
  return rodizioNovo();
}

function gravarRodizio(r: Rodizio) {
  try { sessionStorage.setItem(CHAVE, JSON.stringify(r)); } catch { /* idem */ }
}

const contagem = new Contagem();
let timer: ReturnType<typeof setTimeout> | undefined;

/** Manda o que juntou para anuncio_registrar. `saindo`: a página está sendo fechada (keepalive termina o envio). */
function enviar(saindo = false) {
  clearTimeout(timer);
  timer = undefined;
  const itens = contagem.retirar();
  if (itens.length === 0) return;
  fetch(`${supabaseUrl}/rest/v1/rpc/anuncio_registrar`, {
    method: 'POST',
    keepalive: saindo,
    headers: { apikey: supabaseChave, Authorization: `Bearer ${supabaseChave}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ origem: 'site', contagens: itens }),
  }).then((r) => { if (!r.ok) contagem.devolver(itens); }, () => contagem.devolver(itens));
}

const agendar = () => { timer ??= setTimeout(enviar, 30_000); };

/** Visualização de verdade (o padrão do mercado): metade do anúncio na tela por 1 segundo, uma vez por espaço. */
function contarAoVer(el: HTMLElement, id: number) {
  let espera: ReturnType<typeof setTimeout> | undefined;
  const obs = new IntersectionObserver(([e]) => {
    if (e.intersectionRatio >= 0.5) {
      espera ??= setTimeout(() => { obs.disconnect(); contagem.visto(id); agendar(); }, 1000);
    } else {
      clearTimeout(espera);
      espera = undefined;
    }
  }, { threshold: [0, 0.5] });
  obs.observe(el);
}

let ouvindo = false;

/** Um espaço que apareceu: decide o que mostra (anda o contador da sessão) e passa a contar vistos e cliques. */
export function ativarEspaco(espaco: HTMLElement) {
  if (espaco.dataset.ativo) return;
  espaco.dataset.ativo = '1';
  const rodizio = lerRodizio();
  const vendidos = [...(espaco.querySelector('template')?.content.children ?? [])] as HTMLElement[];
  const escolhido = decidir(rodizio, vendidos);
  if (escolhido) espaco.replaceChildren(escolhido.cloneNode(true));
  gravarRodizio(rodizio);

  const v = espaco.querySelector<HTMLElement>('.vendido');
  if (v) {
    const id = Number(v.dataset.id);
    contarAoVer(v, id);
    v.querySelector('a')?.addEventListener('click', () => { contagem.clique(id); agendar(); });
  }
  espaco.querySelector('[data-anuncie]')?.addEventListener('click', () => { contagem.clique(null); agendar(); });
  if (!ouvindo) {
    ouvindo = true;
    addEventListener('visibilitychange', () => { if (document.visibilityState === 'hidden') enviar(true); });
  }
}

/** Os espaços que vieram no HTML da página. Os da busca (montados no navegador) usam o ativarEspaco. */
export function iniciarAnuncios() {
  for (const espaco of document.querySelectorAll<HTMLElement>('.espaco-anuncio')) ativarEspaco(espaco);
}
