<!-- Inbox of funding, transfer, withdrawal, and KYC notices. -->
<template>
  <div>
    <h1 class="text-2xl font-semibold">Inbox</h1>
    <form class="surface mt-4 grid gap-3 rounded-3xl p-4 sm:grid-cols-3" @submit.prevent="apply">
      <select v-model="filters.type" class="field">
        <option value="">All types</option>
        <option>funding_success</option>
        <option>transfer_sent</option>
        <option>transfer_received</option>
        <option>withdrawal_pending</option>
        <option>withdrawal_success</option>
        <option>kyc_verified</option>
      </select>
      <select v-model="filters.status" class="field">
        <option value="">All statuses</option>
        <option>pending</option>
        <option>sent</option>
        <option>failed</option>
      </select>
      <BusyButton :busy="loading" busy-label="Filtering…">Apply filters</BusyButton>
    </form>
    <ErrorBanner v-if="error" class="mt-4" :message="error" @retry="load" />
    <LoadingBlock v-if="loading" label="Loading inbox…" />
    <div v-else class="mt-4 space-y-2">
      <div v-for="note in rows" :key="note.id" class="surface rounded-2xl px-4 py-3">
        <div class="flex items-center justify-between gap-3">
          <p class="font-medium">{{ note.type.replaceAll('_', ' ') }}</p>
          <StatusBadge :value="note.status" />
        </div>
        <p class="mt-1 text-xs" style="color: var(--muted)">{{ note.created_at }}</p>
      </div>
      <EmptyState v-if="!rows.length && !error" title="No notifications" body="Money and KYC updates will land here." />
    </div>
    <ListPager v-model:page="page" v-model:page-size="pageSize" :total="total" :total-pages="lastPage" :disabled="loading" @change="load" />
  </div>
</template>

<script setup lang="ts">
// Notification inbox. Auth required. Type and status filters plus Laravel
// pagination (page, per_page, last_page, total) go to GET /notifications.
definePageMeta({ middleware: 'auth' })
const api = useApi()
const rows = ref<any[]>([])
const page = ref(1)
const pageSize = ref(15)
const total = ref(0)
const lastPage = ref(1)
const loading = ref(true)
const error = ref('')
const filters = reactive({ type: '', status: '' })

// GET /notifications. Empty type/status are omitted so the API returns all rows.
async function load() {
  loading.value = true
  error.value = ''
  try {
    const params = new URLSearchParams({ page: String(page.value), per_page: String(pageSize.value) })
    if (filters.type) params.set('type', filters.type)
    if (filters.status) params.set('status', filters.status)
    const result = await api.request<Page<any>>(`/notifications?${params}`)
    rows.value = result.data || []
    total.value = result.total || 0
    lastPage.value = result.last_page || 1
  } catch (e) {
    error.value = apiErrorMessage(e)
  } finally {
    loading.value = false
  }
}

// Applying filters always resets to page 1.
function apply() {
  page.value = 1
  load()
}

onMounted(load)
</script>
