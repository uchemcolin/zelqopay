// Applies the saved theme before paint on the client.
//
// Runs only in the browser (filename ends in .client). Calls useTheme().init()
// so localStorage zelqo_theme (or the OS preference) is applied as soon as
// the app boots, matching the html.dark default from nuxt.config.ts.
export default defineNuxtPlugin(() => {
  const { init } = useTheme()
  init()
})
