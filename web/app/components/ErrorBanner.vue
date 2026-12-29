<!-- Shows API, network, and session errors with an optional retry. -->
<template>
  <div class="rounded-2xl border px-4 py-3" style="border-color: rgba(229, 72, 77, 0.35); background: rgba(229, 72, 77, 0.08)">
    <p class="text-sm text-danger">{{ message }}</p>
    <button v-if="retryLabel" class="btn-ghost mt-3 text-sm" type="button" @click="$emit('retry')">{{ retryLabel }}</button>
  </div>
</template>

<script setup lang="ts">
// Error banner for API failures, network errors, and session expiry.
// retryLabel defaults to "Try again". The layout overrides it to "Log in"
// when the zelqo_token cookie has already been cleared by a 401.
withDefaults(defineProps<{ message: string, retryLabel?: string }>(), { retryLabel: 'Try again' })
defineEmits<{ retry: [] }>()
</script>
