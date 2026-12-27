import 'dart:async';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/config.dart';
import 'meta.dart';

// Celular: o AdSense não roda em app; a rede do Google aqui é o AdMob (mesmos anunciantes e pagamento).
bool get _celular => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
bool get _ativo => _celular && (admobNativo.isNotEmpty || admobBloco.isNotEmpty);

/// Altura do espaço do Google (o mesmo do anúncio vendido): reservada desde o começo, a lista não pula.
const alturaDoEspaco = 110.0;

/// Fica pronto quando o AdMob terminou de iniciar: os espaços só pedem anúncio depois (no iPhone, depois da
/// resposta à pergunta de rastreamento, para o 1º pedido já sair personalizado se a pessoa permitiu).
final _iniciado = Completer<void>();

/// Inicia o AdMob. No iPhone, antes pergunta se o app pode rastrear (ATT, uma vez só por aparelho): sem o "Permitir"
/// o Google só mostra anúncio não personalizado, que paga bem menos. [depoisDe]: na 1ª abertura, o fim das
/// boas-vindas (a janela não aparece por cima delas).
void iniciarAdsense({Future<void>? depoisDe}) {
  if (!_ativo) return;
  () async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) await _perguntarRastreamento(depoisDe);
      iniciarMeta(); // sem await: o anúncio não espera a Meta
      await MobileAds.instance.initialize();
    } catch (_) {
      // sem AdMob: o espaço mostra a reserva ("Anuncie aqui") quando o anúncio falhar
    } finally {
      _iniciado.complete();
    }
  }();
}

Future<void> _perguntarRastreamento(Future<void>? depoisDe) async {
  try {
    if (await AppTrackingTransparency.trackingAuthorizationStatus != TrackingStatus.notDetermined) return;
    await depoisDe;
    // a Apple ignora o pedido com o app ainda abrindo: espera a 1ª tela e a animação de abertura (~1 s)
    await WidgetsBinding.instance.endOfFrame;
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    await AppTrackingTransparency.requestTrackingAuthorization();
  } catch (_) {
    // sem resposta: segue com anúncio não personalizado
  }
}

/// Espaço que é a vez do Google: anúncio nativo do AdMob (ou o banner, enquanto o prod não tem o bloco nativo), com o
/// [selo]; se o Google não tiver anúncio, a [reserva] ("Anuncie aqui").
Widget? blocoAdsense({required Widget selo, required Widget reserva}) =>
    _ativo ? _BlocoAdmob(selo: selo, reserva: reserva) : null;

class _BlocoAdmob extends StatefulWidget {
  const _BlocoAdmob({required this.selo, required this.reserva});
  final Widget selo, reserva;

  @override
  State<_BlocoAdmob> createState() => _BlocoAdmobState();
}

class _BlocoAdmobState extends State<_BlocoAdmob> {
  AdWithView? _anuncio;
  var _pronto = false, _falhou = false;

  void _carregou(Ad _) => mounted ? setState(() => _pronto = true) : null;
  void _falhouAoCarregar(Ad ad, LoadAdError _) {
    ad.dispose();
    if (mounted) setState(() => _falhou = true);
  }

  // Aqui e não no initState: o modelo nativo precisa das cores do tema (context).
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_anuncio != null) return;
    final c = Theme.of(context).colorScheme;
    _anuncio = (admobNativo.isNotEmpty
        ? NativeAd(
            adUnitId: admobNativo,
            request: const AdRequest(),
            listener: NativeAdListener(onAdLoaded: _carregou, onAdFailedToLoad: _falhouAoCarregar),
            // modelo "small" do Google (imagem, título, texto e botão numa faixa): cabe nos 110 de altura
            nativeTemplateStyle: NativeTemplateStyle(
              templateType: TemplateType.small,
              mainBackgroundColor: c.surfaceContainerLow,
              cornerRadius: 16,
              callToActionTextStyle: NativeTemplateTextStyle(
                  textColor: c.onPrimary, backgroundColor: c.primary, style: NativeTemplateFontStyle.bold, size: 14),
              primaryTextStyle:
                  NativeTemplateTextStyle(textColor: c.onSurface, style: NativeTemplateFontStyle.bold, size: 15),
              secondaryTextStyle: NativeTemplateTextStyle(textColor: c.onSurfaceVariant, size: 13),
              tertiaryTextStyle: NativeTemplateTextStyle(textColor: c.onSurfaceVariant, size: 13),
            ),
          )
        : BannerAd(
            adUnitId: admobBloco,
            size: AdSize.largeBanner, // 320×100
            request: const AdRequest(),
            listener: BannerAdListener(onAdLoaded: _carregou, onAdFailedToLoad: _falhouAoCarregar),
          ));
    final anuncio = _anuncio!;
    _iniciado.future.then((_) => mounted ? anuncio.load() : null);
  }

  @override
  void dispose() {
    if (!_falhou) _anuncio?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _falhou
      ? widget.reserva
      : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          widget.selo,
          const SizedBox(height: 6),
          SizedBox(
            height: alturaDoEspaco,
            width: double.infinity,
            child: _pronto
                ? (_anuncio is BannerAd ? Center(child: SizedBox(width: 320, height: 100, child: AdWidget(ad: _anuncio!))) : AdWidget(ad: _anuncio!))
                : null,
          ),
        ]);
}
