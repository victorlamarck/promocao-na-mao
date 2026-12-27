import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';

import '../../core/config.dart';

// SDK da Meta: diz ao Gerenciador de Anúncios quais instalações vieram dos NOSSOS anúncios no Facebook e no Instagram.
// Não mostra anúncio no app. O que vai e o que fica de fora: docs/app.md#sdk-da-meta.

FacebookAppEvents? _meta;

/// Liga o SDK e conta a instalação (na 1ª vez). No iPhone, só para quem tocou em "Permitir" na pergunta
/// de rastreamento: chamar depois dela. Sem META_APP_ID (dev, web) não faz nada.
Future<void> iniciarMeta() async {
  if (metaAppId.isEmpty || kIsWeb) return;
  try {
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        await AppTrackingTransparency.trackingAuthorizationStatus != TrackingStatus.authorized) {
      return;
    }
    final meta = FacebookAppEvents();
    await meta.initializeSdk();
    await meta.activateApp();
    _meta = meta;
  } catch (_) {
    // sem a Meta o app segue igual; só não conta a instalação
  }
}

/// A pessoa pôs algo na lista: é quem usa o app de verdade, e a campanha pode procurar gente parecida. Vai só o
/// acontecimento, nunca o produto, o mercado ou o código da lista.
void metaItemNaLista() => _meta?.logEvent(name: FacebookAppEvents.eventNameAddedToCart).ignore();
