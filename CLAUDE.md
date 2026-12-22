# Promoção na Mão — app e site (repositório público)

Ofertas dos supermercados de Governador Valadares-MG numa lista só: app Flutter (`app/`) e site Astro + Preact
(`site/`). Documentação em [`docs/`](docs/README.md). Banco, coleta e extração ficam no repositório **privado**
`promocao-na-mao-dados`, clonado ao lado (`../promocao-na-mao-dados`).

O dev domina Flutter; explique as partes de backend de forma didática.

## Repositório público: cuidados
- Segredo fica nos secrets do GitHub e em arquivos ignorados (`app/config/prod.json`, `google-services.json`,
  `GoogleService-Info.plist`, `firebase_options_*.dart`, `key.properties`, `upload.jks`, `promocaonamao-*.json`). Olhe o
  `git status` antes de commitar: o que sobe aqui fica visível para todos, mesmo apagado depois.
- Podem aparecer: a chave **publishable** do Supabase e os IDs do AdMob, que já vão dentro do app.
- Esteira que roda código de PR de fora fica sem secret; por isso nenhuma usa `pull_request_target`.
- Estratégia de negócio, coletores e dados dos supermercados vão para o repositório privado.

## API do banco (o contrato com o repositório privado)
O app e o site só leem pela chave publishable (RLS) e gravam por funções `security definer`. Definições e parâmetros:
`docs/banco.md` do privado. Mudança na API: primeiro o PR com a migration lá, depois o PR aqui, porque o app novo
chamando função que não existe em produção quebra para todo mundo.

- **Views:** `oferta_lista` (uma linha por oferta vigente; `itens[]` com o produto; `foto` é o caminho no R2, em
  `https://fotos.promocaonamao.com.br/<foto>`; `categoria` dá o ícone quando não há foto), `oferta_inicio` (as mesmas
  linhas + `ordem`, o rodízio entre mercados), `rede_com_ofertas`, `anuncio_vigente` (`link_url` já montado pelo banco).
- **Tabelas de leitura:** `loja`, `produto`, `rede`.
- **Funções:** `buscar_ofertas`, `secoes_da_rede`, `comparar_oferta`, `historico_produto`, `lista_*`, `enviar_sugestao`,
  `anuncio_registrar`, `busca_registrar` (chamada quando o termo fica 2 s na tela), `site_funil_registrar`.
- **Tempo real:** canal **privado** `lista-<id>` (`private: true`), só para ouvir.
- **Cotas por IP:** passou do limite, `lista_criar`, `lista_adicionar`, `enviar_sugestao` e `historico_produto` devolvem
  o erro "muitas ações seguidas"; o `anuncio_registrar` ignora o excesso calado.
- "Hoje" é no fuso America/Sao_Paulo, e as ofertas vencidas são apagadas do banco todo dia.

## Decisões do produto — detalhes em `docs/design.md`
- Tudo gira em torno da **lista de compras**, compartilhada por link e sem login.
- A cor do app é escolha de quem usa: teste mudança de tela em mais de uma cor, no claro e no escuro.
- Anúncios são a renda do dev: com selo, no máximo 1 a cada 8 ofertas, sem pop-up e fora da Lista. De cada 10 espaços,
  1 é vendido e 9 são do Google. **Supermercado não anuncia**, porque o app compara preços entre eles.
- O app mostra o texto original e a imagem do próprio encarte.
- O gráfico de preço completo é só do app; o site mostra uma prévia borrada.

## App — detalhes em `docs/app.md`
- setState/ChangeNotifier (sem pacote de estado), `fromJson` à mão, go_router, pastas por funcionalidade.
- `cd app && flutter run -d edge --dart-define-from-file=config/dev.json` usa o Supabase local do repositório privado.
- Antes do PR: `flutter analyze` e `flutter test`.
- PR que muda `app/` já leva a versão no mesmo ramo (skill `subir-versao`): `version:` do `pubspec.yaml`, `release.txt` e
  topo do `versions.txt`. A linha `version:` nova no `main` publica sozinha no teste interno da Play e no TestFlight.
- **Travados de propósito:** `shared_preferences_android` e `webview_flutter_wkwebview` no `pubspec.yaml`, `work-runtime`
  no `build.gradle.kts`. O motivo e quando destravar estão no comentário ao lado de cada um.
- Erro do R8 só aparece no build de release e já derrubou o app em produção três vezes: o agente testa o release no
  emulador antes de cada versão.

## Site — detalhes em `docs/site.md`
- As páginas de ofertas são geradas no build, então mudança no banco só aparece quando o site é refeito: depois de cada
  importação, às 00:05 e pelo botão da esteira.
- Antes do PR: `cd site && npm test && npx astro check`.
- `/privacidade`, `/apagar-dados`, `ads.txt` e `app-ads.txt` são exigidos pela Play e pelo Google: mantenha no ar.

## Branches
PR para `dev` (publica o site de dev); PR `dev` → `main` publica em produção e só vai com o "aprovado" do dev.
`main` e `dev` só aceitam PR.
