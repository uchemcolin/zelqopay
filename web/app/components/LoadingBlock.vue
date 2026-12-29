<!-- Page-level spinner used while wallet data loads. -->
<template>
  <div class="flex flex-col items-center justify-center gap-3 py-10" role="status" aria-live="polite">
    <span class="spinner" aria-hidden="true" />
    <p class="text-sm" style="color: var(--muted)">{{ label }}</p>
  </div>
</template>

<script setup lang="ts">
withDefaults(defineProps<{ label?: string }>(), { label: 'Loading…' })
</script>
