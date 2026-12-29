<!-- Empty list copy for history, inbox, and admin tables. -->
<script setup lang="ts">
defineProps<{ title: string, body?: string }>()
</script>

<template>
  <div class="surface rounded-3xl px-6 py-10 text-center">
    <p class="font-medium">{{ title }}</p>
    <p v-if="body" class="mt-2 text-sm" style="color: var(--muted)">{{ body }}</p>
  </div>
</template>
