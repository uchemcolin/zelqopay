<!-- Maps transaction and KYC statuses to colour tokens. -->
<script setup lang="ts">
// Status pill used on wallet, history, KYC, inbox, and admin rows.
// Green: completed money or verified KYC. Amber: waiting. Red: failed or reversed.
const props = defineProps<{ value: string }>()
const tone = computed(() => {
  const value = props.value.toLowerCase()
  if (['success', 'completed', 'verified', 'sent', 'active'].includes(value)) return 'bg-green/15 text-green'
  if (['pending', 'initiated', 'unverified'].includes(value)) return 'bg-pending/15 text-pending'
  if (['failed', 'rejected', 'reversed', 'suspended'].includes(value)) return 'bg-danger/15 text-danger'
  // Unknown statuses (role names, etc.) keep the default ink colour.
  return 'bg-black/5 text-current'
})
</script>

<template>
  <span class="rounded-full px-2.5 py-1 text-xs font-medium capitalize" :class="tone">{{ value }}</span>
</template>
