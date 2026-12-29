<!-- Root Nuxt shell. Theme class lives on html so dark stays the default. -->
<template>
  <NuxtLayout>
    <NuxtPage />
  </NuxtLayout>
</template>

<script setup lang="ts">
// Root shell. NuxtLayout wraps every page (default.vue). NuxtPage renders the
// current route. Dark is the default html class from nuxt.config.ts; the
// theme plugin then applies the saved zelqo_theme value on the client.
</script>
