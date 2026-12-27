# App Flutter (`app/`)

**Celular (Android/iOS).** O site é outro projeto, em Astro: ver [site.md](site.md). O app ainda roda no
Chrome (`-d chrome`) para desenvolver, mas não é publicado no web. Segue o protótipo de [design.md](design.md).
Decisões de estrutura (19/10/2026, `docs/decisoes.md` do repositório privado `promocao-na-mao-dados`): estado com `setState` /
`ChangeNotifier` (sem pacote), pastas por funcionalidade, `fromJson` à mão, rotas com `go_router`.

## Rodar

```
# o Supabase local vem do repositório privado promocao-na-mao-dados (clonado ao lado deste):
cd ../promocao-na-mao-dados && npx supabase start -x storage-api,imgproxy,edge-runtime,logflare,vector,supavisor,mailpit   # com Realtime
node extracao/importar.mjs                     # depois de um db reset
cd ../promocao-na-mao
cd app && flutter run -d chrome --dart-define-from-file=config/dev.json
flutter test                                   # lógica: preço, datas, anúncios, paginação, distância
flutter build web --dart-define-from-file=config/prod.json   # publicar
```

## Flavors: dev e prod

Cada flavor tem duas partes:

1. **Config do Dart**: `app/config/dev.json` / `prod.json`, lido com `--dart-define-from-file`
   (web e celular).
2. **Flavor nativo** (só celular, `--flavor dev|prod`): um app separado no aparelho, com o seu
   projeto Firebase. Os dois podem ficar instalados lado a lado.

| | dev | prod |
|---|---|---|
| ID Android / iOS | `br.com.promocaonamao.app.dev` | `br.com.promocaonamao.app` |
| Nome no celular | Promoção DEV | Promoção na Mão |
| Firebase | `promocaonamao-f08a7` | `promocaonamao-1` |

```
flutter run -d chrome --dart-define-from-file=config/dev.json               # web
flutter run --flavor dev --dart-define-from-file=config/dev.json            # celular
flutter build appbundle --flavor prod --dart-define-from-file=config/prod.json
```

O app confere se o `--flavor` bate com o `FLAVOR` do json e não abre se não bater. No VS Code,
o Run tem "app (dev/prod)" para o web e "celular (dev/prod)" (`.vscode/launch.json`).

**Firebase** (`firebase_core`), com um projeto por flavor, no web e no celular. O `main.dart`
escolhe `firebase_options_dev.dart` ou `firebase_options_prod.dart` pelo `FLAVOR`. Nenhum desses
arquivos **vai para o git** (`.gitignore`). Para gerá-los de novo, rode de dentro de `app/`:

```
flutterfire configure --project=promocaonamao-f08a7 --out=lib/firebase_options_dev.dart --platforms=android,ios,web --android-package-name=br.com.promocaonamao.app.dev --ios-bundle-id=br.com.promocaonamao.app.dev --web-app-id=1:29175678966:web:fa9c303feea245f4e629d7 --android-out=android/app/src/dev/google-services.json --ios-out=ios/config/dev/GoogleService-Info.plist --ios-build-config=Debug-dev --yes
flutterfire configure --project=promocaonamao-1 --out=lib/firebase_options_prod.dart --platforms=android,ios,web --android-package-name=br.com.promocaonamao.app --ios-bundle-id=br.com.promocaonamao.app --web-app-id=1:37454516892:web:52e3d9c23b282d0dd89359 --android-out=android/app/src/prod/google-services.json --ios-out=ios/config/prod/GoogleService-Info.plist --ios-build-config=Release-prod --yes
```

**Sempre com os IDs explícitos.** Sem eles, o flutterfire usa o ID padrão do projeto e cria
apps cruzados no Firebase. Isso já aconteceu uma vez e deixou 2 apps sobrando para apagar.
O comando gera:
- `lib/firebase_options_<flavor>.dart`;
- `android/app/src/<flavor>/google-services.json`, que o plugin `com.google.gms.google-services`
  escolhe pelo flavor;
- `ios/config/<flavor>/GoogleService-Info.plist`, que a etapa "Firebase do flavor" do Xcode
  copia para dentro do app (o build falha se o arquivo faltar);
- `firebase.json`.

Num clone novo o app não compila sem esses arquivos. Rode os dois comandos acima, ou deixe que
a esteira os escreva a partir dos secrets.

No iOS, cada flavor é uma scheme (`dev`, `prod`) com as configurações `Debug-dev`, `Release-prod`
etc., que o `--flavor` do Flutter exige. As configurações sem flavor (`Debug`, `Release`) valem
como dev. O iOS é compilado só pela esteira (não há Mac).

No emulador Android, `127.0.0.1` é o próprio emulador. Para usar o Supabase local, rode antes
`adb reverse tcp:54321 tcp:54321`.

O `config/dev.json` vai para o git (só aponta para o Supabase local). O `config/prod.json` fica
só na máquina do dev e no secret `APP_CONFIG_PROD` da esteira.

- **dev**: Supabase local; faixa "DEV" no canto da tela. Sem arquivo nenhum, o app roda como dev.
- **prod**: o app **não abre** se faltar `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`,
  `CONTATO_ANUNCIE` ou `CONTATO_SUGESTAO` (erro dizendo qual falta) — evita publicar apontando
  para o banco local ou com contato vazio.

| Variável | Para quê | dev |
|---|---|---|
| `FLAVOR` | `dev` ou `prod` | `dev` |
| `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` | banco | Supabase local |
| `APP_URL` | base dos links de lista compartilhada (`<APP_URL>/l/<código>`) | endereço aberto no navegador |
| `ADSENSE_CLIENT`, `ADSENSE_SLOT` | AdSense nos espaços sem anúncio vendido | vazio → "Anuncie aqui" |
| `CONTATO_ANUNCIE`, `CONTATO_SUGESTAO` | links "Quero anunciar" e "Sugerir mercado" | WhatsApp sem número |

## Esteira (`.github/workflows/app.yml`)

Só roda se mudar `app/`: análise e testes, em PR e push na `main`. Não publica nada no web,
porque o web é o site ([site.md](site.md)).

O `APP_URL` do `config/prod.json` é `https://www.promocaonamao.com.br`: os links de lista que o app
compartilha (`/l/<código>`) abrem no site, para quem recebe não precisar instalar nada.

Secrets (*Settings → Secrets and variables → Actions*):

| Secret | Conteúdo |
|---|---|
| `FIREBASE_OPTIONS_DEV`, `FIREBASE_OPTIONS_PROD` | o arquivo `app/lib/firebase_options_<flavor>.dart` inteiro |
| `APP_CONFIG_PROD` | o arquivo `app/config/prod.json` inteiro |
| `FIREBASE_SA_DEV`, `FIREBASE_SA_PROD` | conta de serviço de cada projeto (*Firebase Hosting Admin*), usada pela esteira do **site** |

Os secrets das esteiras Android e iOS estão nas seções [Publicar no Android](#publicar-no-android) e [iPhone](#iphone-testflight).

## Estrutura

```
lib/
  main.dart                  Supabase, cor do app, lista do aparelho, AdSense, tema claro/escuro
  core/
    config.dart              flavor (config/*.json via --dart-define-from-file)
    tema.dart                identidade "Vizinho amigo": cor escolhida (5), Fredoka + Nunito, cores dos mercados
    modelos.dart             Oferta, Rede, Anuncio (fromJson)
    formato.dart             "R$ 4,99", "Vale até terça, 03/11", "Faltam 16 dias", "R$ 4,76 o kg"
    paginador.dart           lista paginada (.range) que descarta resposta de busca antiga
    localizacao.dart         distância até a loja mais perto de cada rede (pede a localização uma vez)
    widgets.dart             CardOferta, BotaoAdicionar/Contador, AvatarMercado, Etiqueta, avisos
    rotas.dart               go_router + 4 abas
  features/
    inicio/                  Sua lista, anotar item, mercados perto, ofertas de hoje (+ anúncio a cada 8)
    busca/                   buscar_ofertas, Filtros (vários mercados, esconder atacado), ordem (menor preço, R$/kg)
    mercado/                 Mercados (distância) e Mercado (categorias, anúncio a cada 8)
    oferta/                  detalhe + "Adicionar à lista" fixo
    lista/                   Lista (estado + tempo real), Minha lista, anotar item, compartilhar, lista recebida
    anuncios/                10/90 (Rodizio), vendidos (Supabase) / AdMob nativo / "Anuncie aqui", contagem
```

## Rotas (endereços compartilháveis no web)

- **Voltar do Android** nas abas (`_ComAbas` em `core/rotas.dart`): fora da Início vai para a Início; na Início, o diálogo
  "Você realmente quer sair do app?" antes de fechar. Telas abertas por cima (oferta, mercado, avisos) voltam normal; o web não muda.

`/` Início · `/buscar?q=` · `/mercados` · `/lista` (abas) · `/mercado/<slug>` · `/oferta/<id>` ·
`/l/<código>` (lista recebida).

As abas são um `StatefulShellRoute` (uma pilha por aba): trocar de aba e voltar mantém a tela como estava
(rolagem, busca, filtros; a Início não busca de novo). Os detalhes (`/oferta`, `/mercado`, `/l`) ficam fora das abas:
abrem por cima com `push`, sem a barra, e o voltar do Android devolve a aba de onde saíram. A oferta tocada num card
vai como `extra` e aparece na hora; lojas, banner e comparação chegam em paralelo.

## Lista de compras

- Sem login: a lista nasce no primeiro "Adicionar"; o código de dono fica no aparelho
  (`shared_preferences`). Backend: `docs/banco.md` do repositório privado `promocao-na-mao-dados`.
- "Adicionar" põe o item no grupo do **mercado da oferta** (sem comparar mercados no MVP);
  "Anotar item" (na Início e na Minha lista) cria item sem mercado.
- Compartilhar: "Só ver" ou "Ver e marcar o que já pegou"; copiar link ou WhatsApp. Quem recebe
  marca o que pegou e quem mandou vê na hora (Supabase Realtime, canal privado `lista-<id>`: só ouvir; migration 34 do privado).
- "Esvaziar lista" (embaixo dos itens, com confirmação): `lista_esvaziar` (migration 18) tira todos os itens de uma vez;
  a lista e os links compartilhados continuam valendo (quem recebeu vê a lista vazia).
- "Apagar minha lista" (no fim da folha de compartilhar, com confirmação): `lista_apagar` (migration 10);
  os links param de abrir e o próximo "Adicionar" cria outra lista.
- Selo de validade (`SeloValidade`, `avisoValidade` em `core/formato.dart`): "Vence hoje" / "Vence amanhã"
  em amarelo no card e nos itens da lista; "Encarte venceu" em vermelho nos itens cuja oferta já acabou.

## Fale com a gente (sugestões e problemas)

Configurações (engrenagem da Início) → "Fale com a gente" (`features/sugestao/`): Sugestão ou Problema no app, texto
(até 1.000) e WhatsApp/e-mail opcional → `enviar_sugestao` (migration 19 do privado; tabela `sugestao`, lida no
painel do Supabase). Vai junto a versão do app (`versaoDoApp` em `core/versao.dart`, lida do próprio app; "0.12.0+25")
e a plataforma. Está na política de privacidade do site.

## Configurações (`features/configuracoes/`)

O topo da Início tem só o sino de **Meus avisos** e a engrenagem de **Configurações**, lado a lado. A engrenagem abre
uma folha de baixo com um menu: **Fale com a gente**, **Aparência** (tema e cor) e **Sobre o app**. Cada item troca o
conteúdo **dentro da mesma folha** (seta para voltar ao menu), sem fechar e abrir outra: `AnimatedSize` acompanha a
altura e `AnimatedSwitcher` esmaece o conteúdo. O voltar do Android numa tela de dentro volta ao menu; no menu, fecha.
A folha abre no navegador raiz (`useRootNavigator`), por cima da barra de abas.

"Sobre o app" mostra a **versão** instalada ("Versão 0.13.0", com **Atualizar** quando a loja tem uma mais nova),
**Avaliar o app** (abre a avaliação na loja, sempre; só no app da Play ou da App Store) e a política de privacidade.
O pedido automático de avaliação (`core/avaliacao.dart`) continua igual.

## Versão nova na loja (`core/versao.dart`)

Ao abrir, o app pergunta à loja se há versão mais nova e, se houver, mostra na Início a faixa "Tem versão nova
do app" (Atualizar / Agora não; "Agora não" esconde por 3 dias). Nada no banco: publicar na loja já basta.
- **Android:** a própria Play responde (`in_app_update`); "Atualizar" abre a tela de atualização da Play sem sair
  do app. Só funciona no app instalado pela Play (no `flutter run` e no release dev, nunca aparece).
- **iPhone:** a busca pública da Apple (`itunes.apple.com/lookup?bundleId=...&country=br`) dá a versão publicada;
  compara número a número com a do app. TestFlight não conta (a busca só vê a App Store).
- Eventos no Analytics: `versao_nova_vista`, `versao_nova_atualizar`, `versao_nova_dispensada`, `avaliar_na_loja`.

## Comparação entre mercados (decisão de 22/10/2026)

- **Tela da oferta:** `comparar_oferta(oferta_id)` (migration 17 do privado). Primeiro "O mesmo produto em outros
  encartes" (mesmo produto do catálogo) e, embaixo, "Parecidos" (mesmo nome genérico, outra marca ou tamanho; 5 e
  "Ver mais"). Tudo pelo R$/kg, litro ou unidade (`Oferta.porUnidadeValor`). Selo "Mais barato por litro" = sai
  mais em conta que esta oferta. Se a comparação falhar, a oferta aparece sem ela.
- **Busca:** selo "Mais barato por kg/litro" no menor R$/unidade entre os resultados já carregados com a mesma
  unidade (`maisBaratas` em `core/modelos.dart`; precisa de 2 ou mais).
- **Lista:** cada mercado mostra o total da compra (preço × quantidade) e, se tiver, o total com o clube
  (`totalDoMercado` em `features/lista/grupos.dart`). Anotados à mão (sem preço) ficam fora.
  Acima dos grupos, "Quanto a lista sai em cada mercado" (`ComparacaoDaLista`, `lista_comparar` da migration 24 do
  privado): a oferta mais barata de hoje do mesmo produto em cada mercado × a quantidade, "8 de 10 itens" quando falta
  algum; selo "Mais barato" só para quem tem todos. Aparece com 2 mercados ou mais; sem internet, não aparece.

## Sem internet (sinal ruim no mercado)

- A lista (a minha e a recebida) é salva no aparelho a cada leitura. Sem conexão, aparece a última versão
  com o aviso "Sem internet" e o botão "Tentar"; marcar e editar ficam desligados até a conexão voltar.
- A primeira página do Início e de cada mercado ("Tudo") também ficam salvas (`core/cache.dart`, `comCache`).
  Busca, oferta e lista de mercados ainda precisam de internet.

## Ícones e abertura

- Fontes em `assets/icone/` (feitos do símbolo de `site/public/favicon.svg`): `icone.png`, `frente.png`
  (ícone adaptativo do Android) e as versões `_dev` com o selo "DEV", para não confundir os dois instalados.
  Regenerar: `dart run flutter_launcher_icons` (configs `flutter_launcher_icons-dev.yaml` / `-prod.yaml`).
  **Ele estraga o `project.pbxproj`** (passa para LF): confira com `git diff` e restaure; as linhas
  `ASSETCATALOG_COMPILER_APPICON_NAME` (`AppIcon-dev` / `AppIcon-prod`) já estão certas.
- Tela nativa (igual nos dois flavors): verde da marca com a etiqueta **sem o sorriso** (`abertura.png`),
  `dart run flutter_native_splash:create` (`flutter_native_splash.yaml`).
- Em seguida `core/abertura.dart` continua na mesma escala (48 unidades = 192 dp): a etiqueta balança
  pelo furo, o sorriso se desenha e tudo some em ~1 s, com as ofertas carregando por baixo. Pulada quando o
  app abre por link, no web e com "remover animações" do sistema.
- Depois dela, só na primeira abertura, as **boas-vindas** (`features/boas_vindas/`): 3 telas (ofertas de GV, comparar,
  lista compartilhada) com "Pular". "Primeira vez" = nada guardado no aparelho (SharedPreferences vazio), lido antes
  do Supabase: quem atualiza o app já tem cache/cor/lista e não vê. Não aparecem por link nem no web.

## Links do site abrem o app (Android)

O `AndroidManifest.xml` tem um `intent-filter` com `autoVerify` para `/l/`, `/oferta/` e `/mercado/`
no host do flavor (`linkHost` em `build.gradle.kts`). O go_router recebe o caminho e tira a barra do fim.
Os links que o app compartilha saem de `linkDoSite()` (`core/config.dart`). Detalhes e o lado do site
em [site.md](site.md#celular-abrir-no-app-ou-no-navegador).

## Publicar no Android

O build de release **exige a chave de publicação** (sem ela, falha avisando; nunca sai com a de debug):

1. Uma vez: `keytool -genkey -v -keystore %USERPROFILE%\promocaonamao-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
   e guarde o `.jks` e as senhas num lugar seguro (sem eles, não dá para atualizar o app na loja).
2. `app/android/key.properties` (fora do git):
   `storePassword=…`, `keyPassword=…`, `keyAlias=upload`, `storeFile=C:/Users/<você>/promocaonamao-upload.jks`.
3. `flutter build appbundle --flavor prod --dart-define-from-file=config/prod.json`.
4. Com a Play App Signing, a digital que vai no `ANDROID_SHA256` do `APP_CONFIG_PROD` é a da
   **chave de assinatura do app** no Play Console (Configuração → Integridade do app).

### Pela esteira (`.github/workflows/android.yml`)

**Publica sozinha** quando chega ao `main` uma versão nova: um push no `main` que muda a linha `version:` do
`app/pubspec.yaml` (decisão de 22/10/2026: subir a versão é a decisão de publicar; mudar só um pacote do pubspec
não publica). O botão Actions → **Android** → Run workflow (branch `main`) fica para reenviar depois de uma falha.
A esteira compila o `.aab` prod assinado e manda para o **teste interno como rascunho**; liberar e promover a
produção é no Play Console. Rotina completa: skill `/subir-versao`.

A cada versão nova:
1. Suba a versão em `app/pubspec.yaml` (o número depois do `+` sempre; a Play recusa um versionCode repetido).
2. `release.txt` (raiz): as mudanças da versão em até 300 caracteres, uma por linha começando com `- `.
   Vira o "Novidades" do Play (pt-BR).
3. `versions.txt` (raiz): a mesma entrada no **topo**, no formato `v X.Y.Z`, linha em branco, os itens,
   linha de 119 `_`, linha em branco (fins de linha CRLF).

A esteira falha se o topo do `versions.txt` não for a versão do pubspec ou se o `release.txt` passar de 300.

Uma vez, os secrets (Settings → Secrets and variables → Actions), além dos do `app.yml`:

| Secret | De onde vem |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\promocaonamao-upload.jks"))` |
| `ANDROID_KEY_PROPERTIES` | o seu `android/key.properties`, trocando a linha do arquivo por `storeFile=upload.jks` |
| `GOOGLE_SERVICES_PROD` | conteúdo de `app/android/app/src/prod/google-services.json` |
| `PLAY_SERVICE_ACCOUNT_JSON` | chave JSON de uma conta de serviço (abaixo) |

Conta de serviço (é o "usuário robô" que a esteira usa para falar com o Play):
1. No Google Cloud (qualquer projeto, pode ser o do Firebase prod): IAM → Contas de serviço → Criar;
   sem papel no Cloud. Na conta criada: Chaves → Adicionar chave → JSON (baixa o arquivo).
2. Ative a **Google Play Android Developer API** nesse projeto.
3. Play Console → Usuários e permissões → Convidar usuário com o e-mail da conta de serviço;
   em Permissões do app, dê acesso ao Promoção na Mão com "Lançar em trilhas de teste" (e "Lançar no
   ambiente de produção" se for publicar em `production` pela esteira).
4. Cole o JSON no secret e apague o arquivo baixado.

A primeira versão de um app novo tem que ser enviada à mão no Play Console; enquanto o app não foi
publicado em nenhuma trilha, use status `draft`.

O manifest principal declara `INTERNET` (o Flutter só a põe no debug/profile) e `ACCESS_COARSE_LOCATION`;
o iOS tem o texto `NSLocationWhenInUseUsageDescription`.

## iPhone (TestFlight)

**Como funciona a assinatura.** A Apple só instala app assinado. A assinatura junta duas peças: o **certificado**
(prova que quem assina é o nosso time; tem uma chave privada que só nós temos) e o **perfil** (autoriza aquele
certificado a assinar o app `br.com.promocaonamao.app` para a App Store, com Push). Normalmente o Xcode, num Mac,
cria as duas. Aqui fazemos uma vez no Windows (`openssl` do Git) e guardamos nos secrets, como a keystore do
Android; a esteira (`.github/workflows/ios.yml`, Mac do GitHub, grátis porque o repositório é público) põe os dois
num chaveiro temporário, assina (`Release-prod` com assinatura **manual** no `project.pbxproj`) e envia com a
**chave da API do App Store Connect**, que faz o papel da conta de serviço da Play.
Por que não a assinatura automática pela chave da API: ela cria um certificado novo em cada Mac do GitHub e a
chave privada some junto com o Mac; na rodada seguinte a Apple recusa ("private key is not installed", 08/11/2026).

**Uma vez (dev, na conta Apple):**
1. developer.apple.com → Certificates, Identifiers & Profiles → **Identifiers** → `+` → App IDs → App:
   Bundle ID **explícito** `br.com.promocaonamao.app`, descrição "Promocao na Mao", capability **Push Notifications**
   marcada (o app pede no `Runner.entitlements`; ver "Avisos" abaixo para a chave APNs).
2. appstoreconnect.apple.com → **Apps** → `+` → New App: iOS, nome "Promoção na Mão", Português (Brasil),
   o bundle ID acima, SKU `promocaonamao`.
3. App Store Connect → Users and Access → **Integrations** → App Store Connect API → Team Keys → `+`:
   nome `esteira-github`, acesso **App Manager** basta para enviar. Baixe o `AuthKey_XXXX.p8` (só dá para baixar
   **uma vez**) e anote o **Key ID** e o **Issuer ID** (no topo da tela).
4. developer.apple.com → Account → Membership details → **Team ID**.
5. `powershell -ExecutionPolicy Bypass -File C:\projetos\promocao\cadastrar-secrets-ios.ps1` (pasta controladora):
   `APPSTORE_KEY_P8` (do Downloads), `GOOGLE_SERVICE_INFO_PROD` (do `ios/config/prod/`), e cola `APPLE_TEAM_ID`,
   `APPSTORE_KEY_ID`, `APPSTORE_ISSUER_ID`. Guarde o `.p8` em lugar seguro e apague do Downloads.
6. Certificado e perfil: `powershell -ExecutionPolicy Bypass -File C:\projetos\promocao\assinatura-ios.ps1`.
   A 1ª rodada gera a chave e o `pedido.csr` em `%USERPROFILE%\promocao-assinatura-ios` e mostra o que fazer no
   portal: **Certificates** → `+` → **Apple Distribution** com o `pedido.csr` → baixar; **Profiles** → `+` →
   **App Store Connect** → o App ID e o certificado novo → nome **exato** `Promocao na Mao App Store` → baixar.
   A 2ª rodada monta o `.p12` e cadastra `IOS_DIST_P12`, `IOS_DIST_P12_SENHA` e `IOS_PERFIL`. Guarde a pasta em
   lugar seguro. O certificado vale 1 ano e o perfil também: ao vencer, refazer este passo (apagar a pasta antes).
   Mudou capability no App ID (ex.: ligar outra): regerar só o perfil no portal e rodar a 2ª parte de novo.

**Cada build:** sozinho, quando a versão nova do `pubspec.yaml` chega ao `main` (junto com a esteira Android; o
`/subir-versao` já faz isso). Para reenviar sem mudar a versão: Actions → **iOS** → Run workflow (branch `main`) →
marcar **"Assinar e enviar ao TestFlight"** (cuidado: o mesmo `+N` a Apple recusa; só serve se o envio anterior falhou).
Leva ~20 min; depois o App Store Connect processa ~15 min. TestFlight → Teste interno → adicionar quem é do time;
no iPhone, instalar o app **TestFlight** e aceitar o convite. O número do build é o `+N` do `pubspec.yaml`: cada
envio precisa de um número maior que o anterior (o `/subir-versao` já sobe).

Já resolvido no projeto: só iPhone (`TARGETED_DEVICE_FAMILY = 1`, sem capturas de iPad) e
`ITSAppUsesNonExemptEncryption = false` no `Info.plist` (o TestFlight não para perguntando de criptografia).
A esteira também manda os símbolos (dSYM) ao Crashlytics de prod, para o travamento do iPhone vir com o nome das
funções. No botão sem a marca, a esteira só compila (sem assinatura), para testar o projeto.

Não precisa de iPhone em **Devices** (o archive já assina com o perfil da App Store). Os certificados
**Apple Development** criados pela esteira antiga podem ser revogados em Certificates; a Apple limita a 3 os de
**Distribution**: se recusar, revogar um antigo que não seja o do `promocao-assinatura-ios`.

## Anúncios no app (AdMob)

O AdSense é só para sites; no app, a rede do Google é o **AdMob** (mesmos anunciantes, pagamento junto com o
AdSense). As regras (10/90, tamanho, ação, contagem) estão em `docs/design.md`, "Anúncios". No código:
- `features/anuncios/anuncios.dart`: o contador do 10/90 (`Rodizio`, um para o app todo), os anúncios vendidos na
  memória (`carregarVendidos`, no máximo a cada 30 min), o botão da ação e a contagem (`ContagemAnuncios` →
  `anuncio_registrar`, migration 32 do privado; manda a cada 30 s e quando o app sai da frente).
- `features/anuncios/espaco_anuncio.dart`: `EspacosDaTela` (no State de cada tela: cada espaço decide quando aparece
  e guarda), a arte do vendido, o "Anuncie aqui" e a visualização de verdade (`visibility_detector`: metade na tela
  por 1 s).
- `features/anuncios/admob.dart`: a vez do Google. Anúncio **nativo** (modelo "small" com as cores do tema) quando
  há o bloco nativo; senão o banner 320×100; se o Google não tiver anúncio, "Anuncie aqui".
Android e iPhone; nunca na Lista.

| Onde | Dev | Prod |
|---|---|---|
| ID do app Android (`ca-app-pub-…~…`) | ID de teste do Google (fixo no `build.gradle.kts`) | `ADMOB_APP_ID` no `config/prod.json` → manifest. Build de release **falha sem ele** |
| ID do bloco Android (`ca-app-pub-…/…`) | bloco de teste do Google (`config.dart`) | `ADMOB_BLOCO` no `config/prod.json` (vazio = sem AdMob, só "Anuncie aqui") |
| ID do app iPhone | ID de teste do Google (fixo no `Info.plist`) | `ADMOB_APP_ID_IOS` no `config/prod.json`; a esteira `ios.yml` grava no `Info.plist` (sem ele, aviso e fica o de teste) |
| ID do bloco iPhone | bloco de teste do Google (`config.dart`) | `ADMOB_BLOCO_IOS` no `config/prod.json` (vazio = sem AdMob no iPhone) |
| Bloco **nativo** Android | bloco nativo de teste do Google (`config.dart`) | `ADMOB_NATIVO` no `config/prod.json`; com ele, o banner não é usado (vazio = continua o banner) |
| Bloco **nativo** iPhone | bloco nativo de teste do Google (`config.dart`) | `ADMOB_NATIVO_IOS` no `config/prod.json` (idem) |

Configurar (dev, uma vez): criar a conta em admob.google.com **com a mesma conta Google do AdSense** (mesmo
`pub-…`), adicionar o app Android (`br.com.promocaonamao.app`; ligar à ficha da Play quando publicada), criar um
bloco **Banner**, pôr os dois IDs no `config/prod.json` e no secret `APP_CONFIG_PROD`. O site serve
`/app-ads.txt` (igual ao `ads.txt`), que o AdMob confere no site da ficha da Play. Nunca clicar nos próprios
anúncios de verdade: testar sempre no flavor dev (anúncios de teste).

iPhone (uma vez): no AdMob, **Apps → Adicionar app → iOS** (ainda não publicado; ligar à App Store depois),
criar um bloco **Banner**, pôr `ADMOB_APP_ID_IOS` e `ADMOB_BLOCO_IOS` no `config/prod.json` e rodar o
`cadastrar-secrets.ps1` (atualiza o `APP_CONFIG_PROD`). O `Info.plist` tem o `SKAdNetworkItems` do Google e dos
compradores de outras redes que disputam o espaço pelo AdMob (lista em
https://developers.google.com/admob/ios/3p-skadnetworks; atualizada em 10/12/2026, 50 itens).

Anúncio nativo (uma vez, Android e iPhone): no AdMob, em cada app, **Blocos de anúncios → Adicionar → Nativo**
(nome "Feed nativo"), pôr os IDs em `ADMOB_NATIVO` e `ADMOB_NATIVO_IOS` no `config/prod.json` e rodar o
`cadastrar-secrets.ps1`. O modelo "small" do Google é desenhado pelo próprio plugin (sem código nativo).
**Rastreamento no iPhone (ATT, desde a 0.13.2):** sem o "Permitir" da Apple o Google só mostra anúncio não
personalizado, que paga bem menos. O app pergunta uma vez por aparelho (`app_tracking_transparency`; texto em
`NSUserTrackingUsageDescription` no `Info.plist`), antes de iniciar o AdMob: na 1ª abertura, depois das boas-vindas;
nas outras, 1,5 s depois de abrir (a Apple ignora o pedido com o app ainda abrindo). Os espaços só pedem anúncio
depois da resposta. Isso exige "Tracking: Yes" no rótulo de privacidade ([privacidade](loja/app-store/privacidade.md)).

## SDK da Meta

Diz ao Gerenciador de Anúncios da Meta quais instalações vieram dos nossos anúncios; sem isso não dá para criar campanha
de instalação. Não mostra anúncio no app. Código: `features/anuncios/meta.dart`; pacote `facebook_app_events`.

- **O que vai:** instalação e `fb_mobile_add_to_cart` ("pôs item na lista", sem produto nem mercado), com o ID de
  publicidade e dados técnicos do aparelho. Lido no log do SDK no Android em 26/12/2026; a abertura não saiu (o registro
  automático está desligado), e no iPhone ela pode ir.
- **Quando liga:** Android, ao abrir; iPhone, só para quem tocou em "Permitir" na pergunta de rastreamento.
- **Tudo automático desligado** no manifest e no `Info.plist`. O `AutoLogMetaData` tem de ficar **desligado**: ligado (o
  padrão do SDK 19), ele manda à Meta o link que abriu o app, e o `/l/<código>` leva o código secreto da lista.
- **Configuração:** `META_APP_ID` e `META_CLIENT_TOKEN` no `config/prod.json` (developers.facebook.com → o app →
  Configurações → Básico e Avançado) e rodar o `cadastrar-secrets.ps1`. Sem os dois, fica desligado e o resto do app
  segue igual. O Android lê no `build.gradle.kts`; o iPhone, na esteira `ios.yml`.
- **iPhone:** o SDK 19 exige o Xcode 26.4, por isso a esteira usa a máquina `macos-26-intel`.
- **Mudou o que vai para a Meta?** Mudam juntos a política (`site/src/pages/privacidade.astro`), o rótulo da Apple e a
  segurança dos dados da Play (`docs/loja/`).

## Avisos de ofertas novas (push)

**Como funciona.** O app assina, no Firebase Cloud Messaging (FCM), um **tópico** por mercado que a pessoa
quer acompanhar: `ofertas-<slug-da-rede>` (ex.: `ofertas-big-mais`, `ofertas-mart-minas`; o slug é o nome da
pasta em `encartes/`). Tópico é uma "lista de transmissão" do próprio FCM: quem envia não precisa saber os
aparelhos, só manda para o tópico — por isso o banco não guarda token de celular nenhum.

Quem envia é a esteira de dados (`.github/workflows/dados.yml` do repositório privado `promocao-na-mao-dados`):
1. `Importar encartes` roda `importar.mjs` com `IMPORTADOS=$RUNNER_TEMP/importados.json`; ele grava ali só os
   encartes **novos** desta rodada (`[{pasta, ofertas}]`; encarte já importado não entra, então repetir a esteira
   não repete aviso).
2. `Avisar ofertas novas` roda `node extracao/avisar.mjs <arquivo>`: junta por rede (uma notificação por rede por
   rodada, somando as ofertas; validade = a maior `validade_fim` dos encartes novos), pula encarte já vencido
   (fuso America/Sao_Paulo) e manda para o tópico pela API HTTP v1 do FCM. A mensagem:
   título "Ofertas novas no <rede>", texto "<N> ofertas, válidas até <dd/mm>. Toque para ver.",
   `data.rota` = `/mercado/<slug>` (o app abre essa tela), canal Android `ofertas`, prioridade normal.
3. Autenticação: a service account do Hosting (secrets `FIREBASE_SA_DEV` no `dev` → projeto promocaonamao-f08a7,
   `FIREBASE_SA_PROD` na `main` → promocaonamao-1). O script assina um JWT com a chave dela (`node:crypto`,
   sem dependência) e troca por um token OAuth2 do Google; o projeto é o `project_id` da própria SA.
4. Esse passo é `continue-on-error`: sem o secret ou sem permissão, sai um `::warning::` e a importação segue
   valendo. Erro numa rede não impede as outras.

Testar sem enviar: `node extracao/avisar.mjs --teste` (autoteste) e
`node extracao/avisar.mjs importados.json --seco` (imprime as mensagens; não chama a rede).
`FCM_VALIDAR=1` faz o FCM validar a mensagem de verdade sem entregar a ninguém.

**No app** (`features/avisos/avisos.dart`): o sino na tela do mercado pede a permissão de notificação
(Android 13+ e iPhone), assina/desassina o tópico e guarda os mercados ligados no aparelho. Tocar na notificação
abre `data.rota`, uma vez só por aviso (`avisoJaAberto`: com o app fechado o Android entrega o toque em dobro). Ícone: `res/drawable/ic_notificacao.xml` (etiqueta branca), cor da marca.

**Produto em oferta** (migration 20 do privado): o sino na tela da **oferta** assina `produto-<codigo>`, o código do
produto do catálogo que vem em `itens[].produto_codigo` (`Oferta.produtoCodigo`; sem sino se a oferta não tem
produto ou se as alternativas são produtos diferentes). Depois do catálogo, `avisar.mjs --produtos` manda
"<produto> em oferta — R$ X no <mercado>, até dd/mm", abrindo `/oferta/<id>`; o mesmo produto no máximo a cada
7 dias. Os produtos ligados ficam no aparelho (`avisos_produtos`). O mesmo sino aparece em cada item da lista que veio
de oferta com produto (`ItemLista.produtoCodigo`, `lista_ler` da migration 25; some depois de pego).

**Oferecer o sino** (`features/avisos/oferecer_aviso.dart`, 21/12/2026: em um mês, só 1 pessoa de GV tinha achado o sino):
depois de "Adicionar", se a oferta tem produto e o aviso está desligado, uma folha pergunta "Avisar na próxima oferta?".
No máximo 1 vez por dia, e nunca mais depois de 2 "Agora não" (`aviso_oferecido_em` e `aviso_recusas` no aparelho).
A permissão de notificação do celular só é pedida depois do "Me avise".

**Meus avisos** (`/avisos`, sino no topo da Início; `features/avisos/meus_avisos_page.dart`): os produtos e mercados
ligados neste aparelho, com os nomes lidos das tabelas `produto` e `rede`; o sino de cada linha desliga (a linha fica
até sair da tela, para religar). Tocar no produto busca por ele; no mercado, abre o mercado. Só no Android e no iPhone.

**iPhone.** A Apple só entrega notificação pelo serviço dela (APNs); o FCM repassa para lá usando uma **chave
APNs** do nosso time. No app: `Runner.entitlements` (`aps-environment`) e `UIBackgroundModes` →
`remote-notification` no `Info.plist`; antes de assinar o tópico, o app espera o token da Apple chegar
(`_esperarApns`). A chave de **produção** está no Firebase do prod desde 21/12/2026. Se precisar de outra: developer.apple.com → **Keys** → `+` → nome "APNs", marcar **Apple Push
Notifications service (APNs)** com o ambiente **Production** (a chave só de Sandbox não entrega no app da loja) → baixar o `.p8` (uma vez só) e anotar o **Key ID**; Firebase do **prod**
(promocaonamao-1) → Configurações do projeto → **Cloud Messaging** → app iOS → **Chave de autenticação de APNs**
→ enviar o `.p8` com o Key ID e o Team ID. Se quiser testar push no app dev, a mesma chave vai no promocaonamao-f08a7.

**Só o dev faz (uma vez por projeto, promocaonamao-f08a7 e promocaonamao-1):**
1. Google Cloud Console do projeto → **IAM e administrador → IAM** → na linha da service account
   `esteira-github@...` → editar → **Adicionar outro papel** → **"Firebase Cloud Messaging API Admin"**
   (`roles/firebasecloudmessaging.admin`) → Salvar.
2. Firebase Console → Configurações do projeto → **Cloud Messaging** → confirmar que a
   **"Firebase Cloud Messaging API (V1)"** está **ativada**.

## Crashlytics e Analytics

- **Crashlytics** (`main.dart`): erros do Flutter e da plataforma viram relatório no console do Firebase do
  flavor. Plugin Gradle `com.google.firebase.crashlytics`.
- **Analytics**: uma "tela vista" por troca de rota com o **molde** do caminho (`/l/:codigo`, `/oferta/:id`),
  nunca o caminho real, que levaria o código secreto da lista. A rota vem de `rotas.state` (a do topo): o
  `currentConfiguration.fullPath` do go_router ignora as telas abertas com `push` (oferta, mercado), que até a
  0.13.2 não apareciam como tela vista. **Sem ID de publicidade**: o manifest remove a
  permissão `AD_ID` e desliga `google_analytics_adid_collection_enabled`.
- **Eventos de ação** (`evento()` e `eventoUmaVezPorTela()` em `core/analytics.dart`; o que é contado ao aparecer
  conta uma vez por tela, e a troca de rota zera a conta):

  | Evento | Quando | Parâmetros |
  |---|---|---|
  | `busca` | o termo ficou 2 s na tela (não conta cada letra) | `com_resultado` (sim/nao). **Sem o termo** no Analytics; o termo vai só para a contagem agregada do banco (`busca_registrar`, migration 35, sem quem buscou), e só sem filtro. A busca espera 2 s sem digitar (o "buscar" do teclado busca na hora) |
  | `item_adicionado` | oferta ou item anotado entrou na lista | `origem` (oferta/anotado), `mercado` (slug) |
  | `lista_compartilhada` | copiou o link ou abriu o WhatsApp | `como` (link/whatsapp), `permissao` |
  | `lista_comparada` | apareceu "Quanto a lista sai em cada mercado" | `mercados` |
  | `aviso_ligado` | ligou um sino | `tipo` (mercado/produto) |
  | `aviso_oferecido` | respondeu à pergunta "Avisar na próxima oferta?" (fechar sem responder = `nao`) | `resposta` (sim/nao) |
  | `notificacao_aberta` | abriu o app tocando num aviso | `tipo` (mercado/produto) |
  | `anuncio_visto` / `anuncio_clique` | anúncio vendido ficou metade na tela por 1 s / foi tocado (o número para o anunciante é o do banco, `anuncio_contagem`) | `anuncio_id`, `espaco` (inicio/mercado/oferta) |
  | `anuncie_aqui_clique` | tocou em "Anuncie aqui" | `espaco` |
  | `cupom_copiado` | copiou o cupom do anúncio (`cupom_codigo`/`cupom_regra` da `anuncio_vigente`, migration 30 do privado; vale até o `fim`) | `anuncio_id` |
  | `dica_vista` / `dica_usada` | dica de uma vez só na tela da oferta apareceu / a pessoa tocou em "Avisar" nela (`features/oferta/dica.dart`; vista fica guardada como `dica_<id>`) | `dica` (sino/grafico) |
  | `oferta_aberta` | abriu a tela de uma oferta (1 vez por abertura, quando já se sabe o mercado) | `origem` (inicio/busca/mercado/oferta = comparação/lista/aviso/link), `mercado` |
  | `oferta_compartilhada` | copiou o link da oferta | `mercado` |
  | `parecidos_ver_mais` | tocou em "Ver mais N parecidos" na comparação | `quantos` |
  | `encarte_aberto` | tocou em "Ver o encarte completo" na oferta | `mercado` |
  | `grafico_periodo` / `grafico_tocado` | trocou o período do gráfico / tocou ou arrastou no gráfico (1 vez por tela) | `periodo` (7D/15D/30D/90D) |
  | `ver_mais` | tocou em "Ver mais ofertas" (quantas páginas a pessoa rola) | `tela` |
  | `busca_filtro` / `busca_ordem` | aplicou os filtros da busca / trocou a ordem | `mercados` (quantos), `sem_atacado` / `ordem` |
  | `categoria_filtrada` | mudou as categorias da Início | `quantas` |
  | `secao_filtrada` | escolheu uma seção do encarte na página do mercado | `mercado`, `secao` |
  | `item_marcado` | marcou um item como pego (1 vez por tela: a lista usada no mercado) | `tela` (lista/lista_recebida) |
  | `mapa_do_mercado` | abriu o mapa do mercado pela lista (foi às compras) | `mercado` |
  | `lista_esvaziada` | esvaziou a lista | `itens` |
  | `lista_recebida_terminou` | quem recebeu a lista tocou em "Avisar que terminei" | `faltando` |
  | `boas_vindas_fim` | fechou as boas-vindas | `como` (pulou/concluiu), `tela` (em qual das telas) |
  | `inicio_carregado` | 1ª carga das ofertas da Início desde que o app abriu | `tempo` (ate_1s/1_a_3s/3_a_6s/mais_6s), `resultado` (ok/vazio/erro) |
  | `erro_carregar` / `erro_tentar` | apareceu "Não conseguimos carregar" (1 vez por tela) / tocou em "Tentar de novo" | `tela` |
  | `cor_escolhida` / `tema_escolhido` | trocou a cor / o tema do app | `cor` (nome) / `tema` (system/light/dark) |
  | `sugestao_enviada` | enviou o "Fale com a gente" (só o tipo; texto e contato nunca vão ao Analytics) | `tipo` |
  | `avaliacao_pedida` | o app pediu avaliação na loja (`core/avaliacao.dart`, pacote `in_app_review`): só da 2ª abertura em diante, no máximo 1 vez a cada 90 dias, depois de copiar o link da lista ou ver quanto ela sai em cada mercado. As lojas ainda decidem se a janela aparece | `momento` (compartilhou/comparacao) |

  Para filtrar pelos parâmetros no console, cadastrá-los como dimensões personalizadas do GA4.
  A origem da oferta vem de `core/analytics.dart`: o `main.dart` guarda a tela anterior a cada troca de rota
  (`novaTela`), o aviso marca `veioDeAviso()` e a oferta sem tela atrás (`!context.canPop()`) conta como `link`.
  Nada pessoal nos parâmetros: sem termo da busca, sem nome de item, sem texto digitado.
- Declarados na política de privacidade e em `docs/loja/seguranca-dos-dados.md`.

## Fontes

Fredoka 600 e Nunito 400/600/700/800 ficam **dentro do app** (`assets/fontes/`, licença OFL), declaradas no
`pubspec.yaml`; o pacote `google_fonts` saiu. Primeira abertura sem internet já mostra as letras certas.

## Ainda não feito

- iPhone: Universal Links (associated domains + `apple-app-site-association`), que dependem da conta Apple.
- Digital da chave de **publicação** no `ANDROID_SHA256` do prod, quando o app for para a Play Store.

- Recorte da imagem do encarte (a extração ainda não marca a posição da etiqueta).
- AdSense testado de verdade (precisa da conta aprovada); AdMob no celular.
