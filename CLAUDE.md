# Promoção na Mão — app e site (repositório público)

Ofertas dos supermercados de Governador Valadares-MG numa lista só. Documentação em [`docs/`](docs/README.md).
**Este repositório é público**: app Flutter e site Astro. Banco, coleta e extração dos encartes ficam no
repositório **privado `promocao-na-mao-dados`** (clonado ao lado: `../promocao-na-mao-dados`).

## Repositório público: cuidados
- Nada secreto no git: chaves e configs ficam nos secrets do GitHub e em arquivos ignorados
  (`app/config/prod.json`, `google-services.json`, `GoogleService-Info.plist`, `firebase_options_*.dart`,
  `key.properties`, `upload.jks`, contas de serviço `promocaonamao-*.json`). Antes de commitar, olhar o `git status`.
- O que pode aparecer: a chave **publishable** do Supabase e os IDs do AdMob (vão dentro do app de qualquer jeito).
- Esteiras: PR de fork não recebe secrets; nenhuma usa `pull_request_target`. Não criar esteira que rode código de PR
  de fora com secret.
- Não escrever aqui estratégia de negócio, coletores ou dados dos supermercados (vão para o repositório privado).

## Stack
- Flutter (`app/`, celular) e Astro + Preact (`site/`, web). Backend: Supabase (Postgres) do repositório privado.
- Desenvolvedor domina Flutter; **partes de backend devem ser explicadas didaticamente**.

## API do banco (o contrato com o repositório privado)
Só leitura pela chave publishable (RLS) e funções `security definer`; nada escreve direto nas tabelas.
- Views: `oferta_lista` (uma linha por oferta vigente; `itens[]` com `produto_id`, `produto_codigo` e `produto_foto`, migration 20; `foto` = caminho da foto do produto no R2, `https://fotos.promocaonamao.com.br/<foto>`, migration 22; `categoria` = categoria principal do produto, ícone quando não há foto, migration 23), `oferta_inicio` (as mesmas linhas + `ordem`: rodízio entre mercados na Início, migration 21), `rede_com_ofertas` (mercados com ofertas hoje; `atualizado_em`
  = última importação), `anuncio_vigente` (`link_url` montado pelo banco a partir da `acao`, migration 32); tabelas `loja` (lat/lng), `produto` e `rede` (nomes na tela "Meus avisos").
- Funções: `buscar_ofertas(termo)`, `anuncio_registrar(origem, contagens)` (vistos e cliques dos anúncios vendidos, migration 32), `secoes_da_rede(slug)`,
  `comparar_oferta(oferta_id)` (`{mesmo, similares}`, linhas da `oferta_lista` + `preco_comparado`/`unidade_comparada`), `historico_produto(produto_id)` (períodos de preço dos últimos 90 dias por mercado, migration 29: gráfico na tela da oferta do app; o site mostra só uma prévia borrada), `lista_criar`, `lista_ler`,
  `lista_adicionar`, `lista_quantidade`, `lista_marcar`, `lista_nomear`, `lista_esvaziar`, `lista_apagar`, `lista_comparar` (total da lista em cada mercado, migration 24), `lista_ler` com `produto_codigo` nos itens (migration 25), `enviar_sugestao(tipo, texto, contato, versao, plataforma)`, `busca_registrar(termo, com_resultado)` (termos mais buscados, agregados, sem quem buscou; migration 35: app e site chamam quando o termo fica 2 s na tela). `site_funil_registrar(etapa, publico, criativo)` (funil do site por anúncio, agregado, sem cookie; migration 36: o site chama na chegada do anúncio e no clique em baixar). Tempo real: canal **privado** `lista-<id>` (`private: true`; só ouvir, migration 34).
- **Cotas por IP** (migration 34): `lista_criar` 20/h, `lista_adicionar` 300/h, `enviar_sugestao` 5/h, `historico_produto` 300/h
  (passou: erro "muitas ações seguidas"); `anuncio_registrar` ignora o excesso (500 vistos e 30 cliques por IP e dia).
- Mudança na API: primeiro o PR com a migration no repositório privado, depois o PR aqui.
- Regras: "hoje" no fuso America/Sao_Paulo; ofertas vencidas são apagadas do banco todo dia.

## Design — detalhes em `docs/design.md`
- Em torno da **lista de compras**: adicionar oferta → "Onde você vai comprar?" (mais barato marcado) → lista
  agrupada por mercado → **compartilhada por link** (só ver / marcar o que pegou). 4 abas: Início, Buscar, Mercados, Lista.
- Identidade "Vizinho amigo": Fredoka (títulos/preços) + Nunito; **cor do app escolhida por quem usa**
  (verde-água #1E7A66 padrão, roxo, azul-petróleo, framboesa, grafite); claro e escuro.
- Anúncios = renda do dev: nativos, selo "Anúncio"/"Patrocinado", máx. 1 a cada 8 ofertas, sem pop-up, nunca na Lista.
  **Nunca supermercado patrocinado**; 10/90 (1 a cada 10 espaços é vendido, o resto é do Google); arte 1200×370;
  ação do toque; contagem de vistos e cliques (`docs/design.md`, "Anúncios").
- O app mostra o texto original e a imagem do próprio encarte; "Atualizado hoje às 08:12" na Início.

## Site — detalhes em `docs/site.md`
- Páginas de ofertas geradas no build (refeito depois de cada importação, por aviso do repositório privado, e às 00:05);
  busca e lista no navegador com as mesmas funções do banco. www.promocaonamao.com.br.
- `cd site && npm run dev`; `npm test`; `npx astro check`.
- Páginas exigidas pela Play: `/privacidade` (AdSense e AdMob), `/apagar-dados`, `ads.txt` e `app-ads.txt`.
  Material da loja (ficha, segurança dos dados, capturas) em `docs/loja/`.

## App Flutter (celular) — detalhes em `docs/app.md`
- `app/`: setState/ChangeNotifier (sem pacote), pastas por funcionalidade, fromJson à mão, go_router.
- `cd app && flutter run -d chrome --dart-define-from-file=config/dev.json` (Supabase local do repositório privado); `flutter test`.
- Flavors dev/prod: `app/config/*.json` + `--flavor` no celular (Firebase por flavor, arquivos fora do git); prod não abre com config obrigatória vazia.
- Versão na Play (teste interno): **0.2.3+7** (`br.com.promocaonamao.app`). Firebase só Crashlytics/Analytics/push.
- Anúncios: 10/90 entre os do comércio local (`anuncio`) e o **AdMob** (`features/anuncios/`: nativo com
  `ADMOB_NATIVO`/`ADMOB_NATIVO_IOS`, senão o banner; IDs de teste no dev, reais em `config/prod.json` → secret
  `APP_CONFIG_PROD`; build prod falha sem `ADMOB_APP_ID`). `docs/app.md#anúncios-no-app-admob`.
- **Erros do R8 só aparecem no release** (0.2.0–0.2.2: WorkManager do AdMob, shared_preferences 2.5): antes de cada `.aab`,
  testar o release do flavor dev no celular (abrir, trocar a cor, fechar/reabrir, anúncio, lista, sem internet; logcat
  sem ANR/FATAL). Travados de propósito no `pubspec.yaml`: `shared_preferences_android` 2.4.28 e
  `webview_flutter_wkwebview` 3.25.1 (iOS); `work-runtime` 2.12.0 forçado no `build.gradle.kts`.

## Produção e esteiras
- **Branches:** trabalho em PRs para `dev` (publica o site dev); PR `dev` → `main` publica o prod.
- `.github/workflows/`: `app.yml` (análise/testes), `android.yml` (só no botão, do `main`: `.aab` prod assinado → teste
  interno do Play como rascunho; **toda versão nova do app atualiza `release.txt` (≤300 caracteres) e o topo do
  `versions.txt`**, formato em `docs/app.md#publicar-no-android`), `ios.yml` (só no botão; roda em Mac) e `site.yml`
  (dev → site dev, `main` → prod; também no aviso `repository_dispatch: dados`, às 00:05 e no botão).
- Repositório público: minutos das esteiras grátis (inclusive Mac).
- MCP (`.mcp.json`, só leitura): `firebase` (Crashlytics; projetos `promocaonamao-f08a7` dev, `promocaonamao-1` prod).
  O 1º start frio é lento: `MCP_TIMEOUT` alto no `.claude/settings.local.json`.
