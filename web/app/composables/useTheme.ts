// Theme defaults to dark and persists in localStorage.
//
// Shared across the toggle, the client plugin, and any page that needs the
// current theme. Persistence key is zelqo_theme ('light' | 'dark'). SSR cannot
// read localStorage, so the html class starts as dark from nuxt.config.ts and
// the client plugin applies the saved value before paint.

export function useTheme() {
  const theme = useState<'light' | 'dark'>('zelqo_theme', () => 'dark')

  // Writes the theme into shared state, the html.dark class, and localStorage.
  // No-ops on the server because document and localStorage are browser-only.
  function apply(next: 'light' | 'dark') {
    theme.value = next
    if (!import.meta.client) return
    document.documentElement.classList.toggle('dark', next === 'dark')
    localStorage.setItem('zelqo_theme', next)
  }

  // Restores the saved theme. If nothing is stored, follow the OS preference.
  function init() {
    if (!import.meta.client) return
    const saved = localStorage.getItem('zelqo_theme')
    if (saved === 'dark' || saved === 'light') {
      apply(saved)
      return
    }
    apply(window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light')
  }

  // Flips dark <-> light and persists the new value.
  function toggle() {
    apply(theme.value === 'dark' ? 'light' : 'dark')
  }

  return { theme, init, toggle, apply }
}
