<!-- Activity list with search, type, status, date filters, and pagination. -->
<template>
  <div>
    <h1 class="text-2xl font-semibold">Activity</h1>
    <p class="mt-1 text-sm" style="color: var(--muted)">Filter by type, status, date, or reference.</p>
    <form class="surface mt-4 grid gap-3 rounded-3xl p-4 md:grid-cols-5" @submit.prevent="apply">
      <input v-model="filters.q" class="field" placeholder="Search reference">
      <select v-model="filters.type" class="field">
        <option value="">All types</option>
        <option>funding</option>
        <option>transfer</option>
        <option>withdrawal</option>
        <option>reversal</option>
      </select>
      <select v-model="filters.status" class="field">
        <option value="">All statuses</option>
        <option>pending</option>
        <option>success</option>
        <option>completed</option>
        <option>failed</option>
        <option>reversed</option>
      </select>
      <input v-model="filters.from" type="date" class="field">
      <input v-model="filters.to" type="date" class="field">
      <div class="flex gap-2 md:col-span-5">
        <BusyButton class="!w-auto px-5" :busy="loading" busy-label="Filtering…">Apply filters</BusyButton>
        <button class="btn-ghost" type="button" :disabled="loading" @click="clear">Clear</button>
      </div>
    </form>
    <!-- Active filters as removable chips. Removing one re-runs the query from page 1. -->
    <div class="mt-3 flex flex-wrap gap-2">
      <button v-for="chip in chips" :key="chip.key" class="btn-ghost text-sm" type="button" :disabled="loading" @click="remove(chip.key)">{{ chip.label }} ×</button>
    </div>
    <ErrorBanner v-if="error" class="mt-4" :message="error" @retry="load" />
    <LoadingBlock v-if="loading" label="Loading activity…" />
    <div v-else class="mt-4 space-y-2">
      <div v-for="tx in rows" :key="tx.id" class="surface flex items-center justify-between rounded-2xl px-4 py-3">
        <div>
          <p class="capitalize">{{ tx.type }}</p>
          <p class="text-xs" style="color: var(--muted)">{{ tx.reference }}</p>
        </div>
        <div class="text-right">
          <p>{{ naira(tx.amount_kobo) }}</p>
          <StatusBadge :value="tx.status" />
        </div>
      </div>
      <EmptyState v-if="!rows.length && !error" title="No matching activity" body="Try a different filter or date range." />
    </div>
    <ListPager v-model:page="page" v-model:page-size="pageSize" :total="total" :total-pages="lastPage" :disabled="loading" @change="load" />
  </div>
</template>

<script setup lang="ts">
// Activity history. Auth required. Filters and Laravel pagination (page,
// per_page, last_page, total) are sent as query params to GET /transactions.
definePageMeta({ middleware: 'auth' })
const api = useApi()
const rows = ref<any[]>([])
const page = ref(1)
const pageSize = ref(15)
const total = ref(0)
const lastPage = ref(1)
const loading = ref(true)
const error = ref('')
const filters = reactive({ q: '', type: '', status: '', from: '', to: '' })
// Only non-empty filters become chips, so the user can drop one without clearing all.
const chips = computed(() => Object.entries(filters).filter(([, value]) => value).map(([key, value]) => ({ key, label: `${key}: ${value}` })))

// GET /transactions with page, per_page, and any filled filters. Empty filter
// keys are omitted so the API treats them as "all".
async function load() {
  loading.value = true
  error.value = ''
  try {
    const params = new URLSearchParams({ page: String(page.value), per_page: String(pageSize.value) })
    Object.entries(filters).forEach(([key, value]) => { if (value) params.set(key, value) })
    const result = await api.request<Page<any>>(`/transactions?${params}`)
    rows.value = result.data || []
    total.value = result.total || 0
    lastPage.value = result.last_page || 1
  } catch (e) {
    error.value = apiErrorMessage(e)
  } finally {
    loading.value = false
  }
}

// Applying filters always resets to page 1 so the user does not land on an empty later page.
function apply() {
  page.value = 1
  load()
}

// Wipe every filter field, then reload from page 1.
function clear() {
  filters.q = ''
  filters.type = ''
  filters.status = ''
  filters.from = ''
  filters.to = ''
  apply()
}

// Drop a single chip (one filter key) and reload from page 1.
function remove(key: string) {
  ;(filters as any)[key] = ''
  apply()
}

onMounted(load)
</script>
