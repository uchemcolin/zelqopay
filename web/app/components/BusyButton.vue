<!-- Submit button that stays disabled while the API request is in flight. -->
<template>
  <button :class="kind === 'ghost' ? 'btn-ghost' : 'btn-primary'" :type="type" :disabled="busy || disabled">
    <span v-if="busy" class="inline-flex items-center justify-center gap-2">
      <span class="spinner spinner-sm" aria-hidden="true" />
      {{ busyLabel }}
    </span>
    <span v-else><slot /></span>
  </button>
</template>

<script setup lang="ts">
// Submit (or action) button used on login, money forms, and admin filters.
// While busy is true the button is disabled and shows busyLabel plus a spinner
// so a double-click cannot fire a second POST. kind switches primary vs ghost.
withDefaults(defineProps<{
  busy?: boolean
  disabled?: boolean
  busyLabel?: string
  kind?: 'primary' | 'ghost'
  type?: 'button' | 'submit'
}>(), {
  busy: false,
  disabled: false,
  busyLabel: 'Please wait…',
  kind: 'primary',
  type: 'submit',
})
</script>
