import tailwindcss from '@tailwindcss/vite'

// ZelqoPay Nuxt app config. The API base already includes /api/v1, so
// composables call paths like /wallet rather than /api/v1/wallet.
export default defineNuxtConfig({
  compatibilityDate: '2025-07-15',
  devtools: { enabled: false },
  css: ['~/assets/css/main.css'],

  vite: {
    plugins: [tailwindcss()],
  },

  runtimeConfig: {
    // Server-side base. Prefer NUXT_API_BASE, then the public env, then localhost.
    apiBase: process.env.NUXT_API_BASE || process.env.NUXT_PUBLIC_API_BASE || 'http://localhost:8080/api/v1',
    public: {
      // Browser base. useApi reads this on the client. Already includes /api/v1.
      apiBase: process.env.NUXT_PUBLIC_API_BASE || 'http://localhost:8080/api/v1',
    },
  },

  app: {
    head: {
      title: 'ZelqoPay',
      // Dark is the default html class. The theme plugin may switch to light
      // after reading localStorage zelqo_theme on the client.
      htmlAttrs: { class: 'dark' },
      meta: [
        { name: 'viewport', content: 'width=device-width, initial-scale=1' },
        // LinkedIn and other crawlers read these tags from the raw HTML.
        // They do not run JavaScript, so the tags must be server-rendered.
        { name: 'description', content: 'NGN digital wallet with a double-entry ledger. Fund, send, and withdraw in naira.' },
        { property: 'og:title', content: 'ZelqoPay' },
        { property: 'og:description', content: 'NGN digital wallet with a double-entry ledger. Fund, send, and withdraw in naira.' },
        { property: 'og:type', content: 'website' },
        { property: 'og:url', content: 'https://zelqopay-web.zelqopay.workers.dev/' },
        { property: 'og:image', content: 'https://zelqopay-web.zelqopay.workers.dev/og.png' },
        { property: 'og:image:width', content: '1200' },
        { property: 'og:image:height', content: '627' },
        { name: 'twitter:card', content: 'summary_large_image' },
        { name: 'twitter:title', content: 'ZelqoPay' },
        { name: 'twitter:description', content: 'NGN digital wallet with a double-entry ledger. Fund, send, and withdraw in naira.' },
        { name: 'twitter:image', content: 'https://zelqopay-web.zelqopay.workers.dev/og.png' },
      ],
      link: [
        { rel: 'icon', href: '/logo.png' },
        { rel: 'canonical', href: 'https://zelqopay-web.zelqopay.workers.dev/' },
      ],
    },
  },

  nitro: {
    // Cloudflare Workers module preset for production deploys.
    preset: "cloudflare_module",

    cloudflare: {
      deployConfig: true,
      nodeCompat: true
    }
  },

  modules: ["nitro-cloudflare-dev"]
})
