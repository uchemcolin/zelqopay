<!-- Maps transaction and KYC statuses to colour tokens. -->
<script setup lang="ts">
const props = defineProps<{ value: string }>()
const tone = computed(() => {
  const value = props.value.toLowerCase()
  if (['success', 'completed', 'verified', 'sent', 'active'].includes(value)) return 'bg-green/15 text-green'
  if (['pending', 'initiated', 'unverified'].includes(value)) return 'bg-pending/15 text-pending'
  if (['failed', 'rejected', 'reversed', 'suspended'].includes(value)) return 'bg-danger/15 text-danger'
  return 'bg-black/5 text-current'
})
</script>

<template>
  <span class="rounded-full px-2.5 py-1 text-xs font-medium capitalize" :class="tone">{{ value }}</span>
</template>
