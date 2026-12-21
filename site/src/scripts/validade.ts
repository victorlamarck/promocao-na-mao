// Validade no dia de quem abre a página. As páginas são geradas no build, e o build da madrugada pode atrasar horas
// (o agendamento do GitHub não garante o horário): sem isto, a oferta vencida ontem continuava com "Vence hoje".
// Some com o que venceu e refaz o selo "Vence hoje" / "Vence amanhã". Só o HTML do build: o que o Preact desenha
// (busca, lista, comparação) já é montado na hora.
import { avisoValidade, hojeEmGV } from '../lib/formato';

const doBuild = (seletor: string, raiz: ParentNode = document) =>
  [...raiz.querySelectorAll<HTMLElement>(seletor)].filter((el) => !el.closest('astro-island'));
const visiveis = (raiz: ParentNode) => raiz.querySelectorAll('.card:not([hidden])').length;

function refazerSelo(card: HTMLElement, aviso: string | null) {
  let selo = card.querySelector<HTMLElement>('.etiqueta-vence');
  if (!aviso) { selo?.remove(); return; }
  if (!selo) {
    selo = document.createElement('span');
    card.querySelector('.card-mercado')!.after(selo);
  }
  selo.className = `etiqueta etiqueta-vence${aviso === 'Encarte venceu' ? ' venceu' : ''}`;
  selo.textContent = aviso;
}

let feito = ''; // o último dia conferido

function conferir() {
  const hoje = hojeEmGV();
  if (hoje === feito) return;
  feito = hoje;

  let sumiu = false;
  for (const el of doBuild('[data-fim]')) {
    const aviso = avisoValidade(el.dataset.fim!, hoje);
    if (el.classList.contains('card')) refazerSelo(el, aviso);
    // a página da própria oferta (link compartilhado) continua: só avisa que venceu
    if (aviso === 'Encarte venceu' && !el.classList.contains('card-principal')) { el.hidden = true; sumiu = true; }
  }
  if (!sumiu) return;

  // anúncio: continua no máximo 1 a cada 8 ofertas à mostra
  for (const grade of doBuild('.grade-ofertas')) {
    let desdeOUltimo = 0;
    for (const el of grade.children as HTMLCollectionOf<HTMLElement>) {
      if (el.classList.contains('espaco-anuncio')) {
        el.hidden = desdeOUltimo < 8;
        if (!el.hidden) desdeOUltimo = 0;
      } else if (!el.hidden) desdeOUltimo++;
    }
  }
  // página do mercado: "Ver todas as N", seções que ficaram vazias (e o atalho delas) e o total do topo
  for (const mais of doBuild('details.mais') as HTMLDetailsElement[]) {
    const secao = mais.closest('.secao')!;
    mais.querySelector('[data-total]')!.textContent = String(visiveis(secao));
    mais.hidden = visiveis(mais) === 0;
    if (visiveis(secao) === visiveis(mais)) mais.open = true; // as de cima venceram todas
  }
  for (const secao of doBuild('.secao')) {
    if (!secao.querySelector('.card') || visiveis(secao) > 0) continue;
    secao.hidden = true;
    const atalho = secao.id && document.querySelector<HTMLElement>(`.atalhos a[href="#${secao.id}"]`);
    if (atalho) atalho.hidden = true;
  }
  const total = document.getElementById('total-ofertas');
  if (total) total.textContent = String(visiveis(document));
  const vazio = document.getElementById('sem-ofertas'); // página do tipo de produto
  if (vazio) vazio.hidden = visiveis(document) > 0;
}

conferir();
// aba que ficou aberta de um dia para o outro
document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'visible') conferir(); });
