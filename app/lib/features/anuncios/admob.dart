import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/config.dart';

// Celular: o AdSense não roda em app; a rede do Google aqui é o AdMob (mesmos anunciantes e pagamento).
// shortcut: no iPhone, sem a pergunta de rastreamento (ATT) o anúncio é só não personalizado (rende menos);
// pôr o app_tracking_transparency se a receita do iPhone pesar.
bool get _celular => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
bool get _ativo => _celular && (admobNativo.isNotEmpty || admobBloco.isNotEmpty);

/// Altura do espaço do Google (o mesmo do anúncio vendido): reservada desde o começo, a lista não pula.
const alturaDoEspaco = 110.0;

void iniciarAdsense() {
  if (_ativo) MobileAds.instance.initialize();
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
          ))
      ..load();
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
