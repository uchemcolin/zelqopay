<!-- Previous/next pager bound to Laravel pagination metadata. -->
<script setup lang="ts">
const page = defineModel<number>('page', { default: 1 })
const pageSize = defineModel<number>('pageSize', { default: 15 })
const props = defineProps<{ total: number, totalPages: number, disabled?: boolean }>()
const emit = defineEmits<{ change: [] }>()
const sizes = [10, 15, 25, 50]
const from = computed(() => props.total === 0 ? 0 : (page.value - 1) * pageSize.value + 1)
const to = computed(() => Math.min(props.total, page.value * pageSize.value))

function go(next: number) {
  const clamped = Math.min(Math.max(1, next), Math.max(1, props.totalPages))
  if (clamped === page.value) return
  page.value = clamped
  emit('change')
}

function changeSize() {
  page.value = 1
  emit('change')
}
</script>

<template>
  <div class="mt-4 flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between" role="navigation" aria-label="Pagination">
    <label class="flex items-center gap-2 text-sm" style="color: var(--muted)">
      Rows
      <select v-model.number="pageSize" class="field !w-auto !py-2" :disabled="disabled" @change="changeSize">
        <option v-for="size in sizes" :key="size" :value="size">{{ size }}</option>
      </select>
    </label>
    <p class="text-sm" style="color: var(--muted)">{{ from }}–{{ to }} of {{ total }}</p>
    <div class="flex flex-wrap items-center gap-2">
      <button class="btn-ghost" type="button" :disabled="disabled || page <= 1" @click="go(page - 1)">Previous</button>
      <span class="text-sm">{{ page }} / {{ Math.max(1, totalPages) }}</span>
      <button class="btn-ghost" type="button" :disabled="disabled || page >= totalPages" @click="go(page + 1)">Next</button>
    </div>
  </div>
</template>
