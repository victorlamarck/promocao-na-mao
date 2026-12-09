// GA4 no modo de consentimento (carregado pelo src/layouts/Base.astro, com o id no data-ga).
// Sem aceite, sem cookie (contagem anônima); o aceite fica em src/lib/medir.ts.
(function () {
  const gaId = document.currentScript.dataset.ga;
  if (gaId) {
    window.dataLayer = window.dataLayer || [];
    window.gtag = function () { window.dataLayer.push(arguments); };
    let aceito = null;
    try { aceito = localStorage.getItem('consentimento'); } catch (e) { /* sem storage: sem aceite */ }
    const v = aceito === 'sim' ? 'granted' : 'denied';
    window.gtag('consent', 'default', { analytics_storage: v, ad_storage: v, ad_user_data: v, ad_personalization: v });
    window.gtag('js', new Date());
    // A lista recebida (/l/<código>) vai para o GA sem o código: quem tem o código pode marcar os itens.
    const semCodigo = (u) => u.replace(/\/l\/[^/?#]+/, '/l/');
    window.gtag('config', gaId, { page_location: semCodigo(location.href), page_referrer: semCodigo(document.referrer) });
  }
})();
