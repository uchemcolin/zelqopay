<!-- Switches dark and light without leaving the current page. -->
<script setup lang="ts">
// Theme toggle button. Calls useTheme so the choice persists in localStorage
// under zelqo_theme. ready stays false until onMounted so SSR markup matches
// the default dark icon and hydration does not flash the wrong glyph.
const { theme, toggle, init } = useTheme()
const ready = ref(false)
onMounted(() => {
  // Re-run init in case the plugin ran before this component mounted.
  init()
  ready.value = true
})
</script>

<template>
  <button
    class="btn-ghost inline-flex h-10 w-10 items-center justify-center"
    type="button"
    :aria-label="ready && theme === 'dark' ? 'Switch to light theme' : 'Switch to dark theme'"
    @click="toggle"
  >
    <!-- Sun icon when dark is active (click to go light). Moon otherwise. -->
    <svg v-if="ready && theme === 'dark'" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
      <circle cx="12" cy="12" r="4" />
      <path d="M12 3v2M12 19v2M4.2 4.2l1.4 1.4M18.4 18.4l1.4 1.4M3 12h2M19 12h2M4.2 19.8l1.4-1.4M18.4 5.6l1.4-1.4" />
    </svg>
    <svg v-else width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
      <path d="M20 14.5A8 8 0 1 1 9.5 4 6.5 6.5 0 0 0 20 14.5z" />
    </svg>
  </button>
</template>
