// Theme defaults to dark and persists in localStorage.
export function useTheme() {
  const theme = useState<'light' | 'dark'>('zelqo_theme', () => 'dark')

  function apply(next: 'light' | 'dark') {
    theme.value = next
    if (!import.meta.client) return
    document.documentElement.classList.toggle('dark', next === 'dark')
    localStorage.setItem('zelqo_theme', next)
  }

  function init() {
    if (!import.meta.client) return
    const saved = localStorage.getItem('zelqo_theme')
    if (saved === 'dark' || saved === 'light') {
      apply(saved)
      return
    }
    apply(window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light')
  }

  function toggle() {
    apply(theme.value === 'dark' ? 'light' : 'dark')
  }

  return { theme, init, toggle, apply }
}
