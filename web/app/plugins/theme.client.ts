// Applies the saved theme before paint on the client.
export default defineNuxtPlugin(() => {
  const { init } = useTheme()
  init()
})
