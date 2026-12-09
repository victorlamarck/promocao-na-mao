import { defineConfig } from 'astro/config';
import preact from '@astrojs/preact';
import sitemap from '@astrojs/sitemap';

// Site estático: as páginas de ofertas são geradas no build (a esteira refaz a cada
// atualização dos dados e todo dia de madrugada). Busca e lista rodam no navegador.
export default defineConfig({
  site: process.env.SITE_URL ?? 'https://www.promocaonamao.com.br',
  integrations: [preact(), sitemap({ filter: (p) => !p.includes('/l/') })],
  // Content-Security-Policy (no <meta> de cada página): só rodam os scripts do próprio site (o Astro põe o hash de cada
  // script embutido), o GA e o Pixel da Meta. Um script injetado (XSS) não roda. Os estilos ficam livres (o risco é baixo
  // e há style="" no HTML). O frame-ancestors e o resto ficam no cabeçalho do firebase.json.
  // Script novo de outro domínio (ex.: AdSense): incluir o domínio aqui, senão o navegador bloqueia.
  security: {
    csp: {
      scriptDirective: {
        resources: ["'self'", 'https://www.googletagmanager.com', 'https://connect.facebook.net'],
      },
      styleDirective: {
        resources: ["'self'", "'unsafe-inline'", 'https://fonts.googleapis.com'],
      },
    },
  },
});
