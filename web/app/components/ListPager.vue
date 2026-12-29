<!-- Previous/next pager bound to Laravel pagination metadata. -->
<script setup lang="ts">
// Pager for history, inbox, and admin lists. page and pageSize are two-way
// models so the parent can send page and per_page to the Laravel API.
// total and totalPages come from the paginator (total, last_page).
const page = defineModel<number>('page', { default: 1 })
const pageSize = defineModel<number>('pageSize', { default: 15 })
const props = defineProps<{ total: number, totalPages: number, disabled?: boolean }>()
const emit = defineEmits<{ change: [] }>()
const sizes = [10, 15, 25, 50]
// 1-based range shown as "from–to of total". Empty lists show 0–0 of 0.
const from = computed(() => props.total === 0 ? 0 : (page.value - 1) * pageSize.value + 1)
const to = computed(() => Math.min(props.total, page.value * pageSize.value))

// Clamp to [1, totalPages]. Skip the emit if the page did not actually change
// (for example clicking Previous on page 1).
function go(next: number) {
  const clamped = Math.min(Math.max(1, next), Math.max(1, props.totalPages))
  if (clamped === page.value) return
  page.value = clamped
  emit('change')
}

// Changing rows-per-page always returns to page 1 so the user sees the start
// of the new page size, then asks the parent to reload.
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
