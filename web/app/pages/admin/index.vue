<!-- Admin console. The API still returns 403 unless the token role is admin. -->
<template>
  <div class="space-y-6">
    <div>
      <h1 class="text-2xl font-semibold">Operations</h1>
      <p class="text-sm" style="color: var(--muted)">Inspect wallets, review KYC, reverse with a reason, and reconcile.</p>
    </div>

    <div class="flex flex-wrap gap-2">
      <button v-for="item in tabs" :key="item" class="btn-ghost capitalize" :class="tab === item ? 'bg-green text-white' : ''" type="button" @click="tab = item">{{ item }}</button>
    </div>

    <ErrorBanner v-if="error" :message="error" @retry="load" />
    <LoadingBlock v-if="loading" label="Loading operations…" />

    <section v-if="tab === 'users'" class="space-y-4">
      <form class="surface grid gap-3 rounded-3xl p-4 md:grid-cols-4" @submit.prevent="loadUsers(1)">
        <input v-model="userFilters.q" class="field" placeholder="Search name, email, phone">
        <select v-model="userFilters.role" class="field"><option value="">All roles</option><option>user</option><option>admin</option></select>
        <select v-model="userFilters.kyc_status" class="field"><option value="">All KYC</option><option>unverified</option><option>pending</option><option>verified</option><option>rejected</option></select>
        <BusyButton :busy="busy" busy-label="Filtering…">Filter users</BusyButton>
      </form>
      <div class="space-y-2">
        <div v-for="user in users" :key="user.id" class="surface rounded-2xl p-4">
          <div class="flex flex-wrap items-center justify-between gap-3">
            <div>
              <p class="font-medium">{{ displayName(user) }}</p>
              <p class="text-xs" style="color: var(--muted)">{{ user.email }} · {{ user.phone }}</p>
            </div>
            <div class="flex gap-2"><StatusBadge :value="user.role" /><StatusBadge :value="user.kyc_status" /></div>
          </div>
        </div>
        <EmptyState v-if="!loading && !users.length" title="No users match" />
      </div>
      <ListPager v-model:page="userPage" v-model:page-size="userSize" :total="userTotal" :total-pages="userLast" :disabled="busy" @change="loadUsers()" />
    </section>

    <section v-if="tab === 'transactions'" class="space-y-4">
      <form class="surface grid gap-3 rounded-3xl p-4 md:grid-cols-5" @submit.prevent="loadTx(1)">
        <input v-model="txFilters.q" class="field" placeholder="Search reference">
        <select v-model="txFilters.type" class="field"><option value="">All types</option><option>funding</option><option>transfer</option><option>withdrawal</option><option>reversal</option></select>
        <select v-model="txFilters.status" class="field"><option value="">All statuses</option><option>pending</option><option>success</option><option>completed</option><option>failed</option><option>reversed</option></select>
        <input v-model="txFilters.from" type="date" class="field">
        <input v-model="txFilters.to" type="date" class="field">
        <BusyButton class="md:col-span-5 !w-auto px-5" :busy="busy" busy-label="Filtering…">Filter transactions</BusyButton>
      </form>
      <div class="space-y-2">
        <div v-for="tx in transactions" :key="tx.id" class="surface rounded-2xl p-4">
          <div class="flex flex-wrap items-center justify-between gap-3">
            <div>
              <p class="capitalize">{{ tx.type }} · {{ naira(tx.amount_kobo) }}</p>
              <p class="text-xs" style="color: var(--muted)">{{ tx.reference }}</p>
            </div>
            <div class="flex items-center gap-2">
              <StatusBadge :value="tx.status" />
              <button class="btn-ghost text-sm" type="button" :disabled="busy" @click="retry(tx.id)">{{ busy ? 'Working…' : 'Retry' }}</button>
              <button class="rounded-lg bg-danger/15 px-3 py-1 text-sm text-danger" type="button" :disabled="busy" @click="reverse(tx.id)">Reverse</button>
            </div>
          </div>
        </div>
        <EmptyState v-if="!loading && !transactions.length" title="No transactions match" />
      </div>
      <ListPager v-model:page="txPage" v-model:page-size="txSize" :total="txTotal" :total-pages="txLast" :disabled="busy" @change="loadTx()" />
    </section>

    <section v-if="tab === 'kyc'" class="space-y-4">
      <form class="surface grid gap-3 rounded-3xl p-4 sm:grid-cols-3" @submit.prevent="loadKyc(1)">
        <select v-model="kycFilters.status" class="field"><option value="">All statuses</option><option>pending</option><option>verified</option><option>rejected</option></select>
        <select v-model="kycFilters.type" class="field"><option value="">All documents</option><option>nin</option><option>passport</option><option>drivers_license</option></select>
        <BusyButton :busy="busy" busy-label="Filtering…">Filter KYC</BusyButton>
      </form>
      <div v-for="item in kyc" :key="item.id" class="surface mb-2 flex flex-wrap items-center justify-between gap-3 rounded-2xl p-4">
        <div>
          <p>{{ item.document_type }}</p>
          <p class="text-xs" style="color: var(--muted)">{{ item.id }}</p>
        </div>
        <div class="flex items-center gap-2">
          <StatusBadge :value="item.status" />
          <button class="rounded-lg bg-green px-3 py-1 text-sm text-white" type="button" :disabled="busy" @click="review(item.id, true)">Approve</button>
          <button class="btn-ghost text-sm" type="button" :disabled="busy" @click="review(item.id, false)">Reject</button>
        </div>
      </div>
      <EmptyState v-if="!loading && !kyc.length" title="KYC queue is empty" />
      <ListPager v-model:page="kycPage" v-model:page-size="kycSize" :total="kycTotal" :total-pages="kycLast" :disabled="busy" @change="loadKyc()" />
    </section>

    <section v-if="tab === 'audit'" class="space-y-4">
      <form class="surface grid gap-3 rounded-3xl p-4 sm:grid-cols-3" @submit.prevent="loadAudit(1)">
        <input v-model="auditFilters.q" class="field" placeholder="Search action">
        <input v-model="auditFilters.from" type="date" class="field">
        <BusyButton :busy="busy" busy-label="Filtering…">Filter audit</BusyButton>
      </form>
      <div v-for="row in audit" :key="row.id" class="surface mb-2 rounded-2xl p-4 text-sm">
        <p>{{ row.action }} · {{ row.target_type }}</p>
        <p class="text-xs" style="color: var(--muted)">{{ row.created_at }}</p>
      </div>
      <ListPager v-model:page="auditPage" v-model:page-size="auditSize" :total="auditTotal" :total-pages="auditLast" :disabled="busy" @change="loadAudit()" />
    </section>

    <section v-if="tab === 'reconciliation'" class="space-y-4">
      <div class="flex justify-end">
        <BusyButton class="!w-auto px-4" type="button" :busy="busy" busy-label="Running…" @click="reconcile">Run now</BusyButton>
      </div>
      <div v-for="run in runs" :key="run.id" class="surface mb-2 rounded-2xl p-4 text-sm">
        <StatusBadge :value="run.status" /> · matched {{ run.matched_count }} · discrepancies {{ run.discrepancy_count }}
      </div>
      <ListPager v-model:page="runPage" v-model:page-size="runSize" :total="runTotal" :total-pages="runLast" :disabled="busy" @change="loadRuns()" />
    </section>
  </div>
</template>

<script setup lang="ts">
// Admin operations console. Auth middleware redirects non-admins to /.
// The Laravel API still returns 403 on /admin/* if the token role is not admin,
// so a stale client-side role cannot bypass the server check.
// Each tab has its own page, page size, total, and last_page from Laravel pagination.
definePageMeta({ middleware: 'auth' })
const api = useApi()
const tabs = ['users', 'transactions', 'kyc', 'audit', 'reconciliation']
const tab = ref('users')
const error = ref('')
const loading = ref(true)
const busy = ref(false)

const users = ref<any[]>([])
const userPage = ref(1)
const userSize = ref(15)
const userTotal = ref(0)
const userLast = ref(1)
const userFilters = reactive({ q: '', role: '', kyc_status: '' })

const transactions = ref<any[]>([])
const txPage = ref(1)
const txSize = ref(15)
const txTotal = ref(0)
const txLast = ref(1)
const txFilters = reactive({ q: '', type: '', status: '', from: '', to: '' })

const kyc = ref<any[]>([])
const kycPage = ref(1)
const kycSize = ref(15)
const kycTotal = ref(0)
const kycLast = ref(1)
const kycFilters = reactive({ status: '', type: '' })

const audit = ref<any[]>([])
const auditPage = ref(1)
const auditSize = ref(15)
const auditTotal = ref(0)
const auditLast = ref(1)
const auditFilters = reactive({ q: '', from: '' })

const runs = ref<any[]>([])
const runPage = ref(1)
const runSize = ref(15)
const runTotal = ref(0)
const runLast = ref(1)

// Builds page, per_page, and any non-empty filter keys as a query string.
function params(page: number, size: number, filters: Record<string, string>) {
  const query = new URLSearchParams({ page: String(page), per_page: String(size) })
  Object.entries(filters).forEach(([key, value]) => { if (value) query.set(key, value) })
  return query
}

// Shared busy/error wrapper for list loads and mutations. A 403 from /admin/*
// surfaces as "You do not have permission to do that." via useApi.
async function withBusy(action: () => Promise<void>) {
  error.value = ''
  busy.value = true
  try {
    await action()
  } catch (e) {
    error.value = apiErrorMessage(e)
  } finally {
    busy.value = false
    loading.value = false
  }
}

// GET /admin/users. Passing next (usually 1) resets the page after a filter submit.
async function loadUsers(next?: number) {
  if (next) userPage.value = next
  await withBusy(async () => {
    const result = await api.request<Page<any>>(`/admin/users?${params(userPage.value, userSize.value, userFilters)}`)
    users.value = result.data || []
    userTotal.value = result.total || 0
    userLast.value = result.last_page || 1
  })
}

// GET /admin/transactions with the current filters and pagination.
async function loadTx(next?: number) {
  if (next) txPage.value = next
  await withBusy(async () => {
    const result = await api.request<Page<any>>(`/admin/transactions?${params(txPage.value, txSize.value, txFilters)}`)
    transactions.value = result.data || []
    txTotal.value = result.total || 0
    txLast.value = result.last_page || 1
  })
}

// GET /admin/kyc. The queue is what admins approve or reject.
async function loadKyc(next?: number) {
  if (next) kycPage.value = next
  await withBusy(async () => {
    const result = await api.request<Page<any>>(`/admin/kyc?${params(kycPage.value, kycSize.value, kycFilters)}`)
    kyc.value = result.data || []
    kycTotal.value = result.total || 0
    kycLast.value = result.last_page || 1
  })
}

// GET /admin/audit-logs. Search by action and optional from-date.
async function loadAudit(next?: number) {
  if (next) auditPage.value = next
  await withBusy(async () => {
    const result = await api.request<Page<any>>(`/admin/audit-logs?${params(auditPage.value, auditSize.value, auditFilters)}`)
    audit.value = result.data || []
    auditTotal.value = result.total || 0
    auditLast.value = result.last_page || 1
  })
}

// GET /admin/reconciliation. Lists previous match/discrepancy runs.
async function loadRuns() {
  await withBusy(async () => {
    const result = await api.request<Page<any>>(`/admin/reconciliation?page=${runPage.value}&per_page=${runSize.value}`)
    runs.value = result.data || []
    runTotal.value = result.total || 0
    runLast.value = result.last_page || 1
  })
}

// Initial load: fetch every tab in parallel so switching tabs is instant.
// A 403 on any of these requests fails the whole Promise.all.
async function load() {
  loading.value = true
  await withBusy(async () => {
    await Promise.all([
      api.request<Page<any>>(`/admin/users?${params(userPage.value, userSize.value, userFilters)}`).then((result) => {
        users.value = result.data || []
        userTotal.value = result.total || 0
        userLast.value = result.last_page || 1
      }),
      api.request<Page<any>>(`/admin/transactions?${params(txPage.value, txSize.value, txFilters)}`).then((result) => {
        transactions.value = result.data || []
        txTotal.value = result.total || 0
        txLast.value = result.last_page || 1
      }),
      api.request<Page<any>>(`/admin/kyc?${params(kycPage.value, kycSize.value, kycFilters)}`).then((result) => {
        kyc.value = result.data || []
        kycTotal.value = result.total || 0
        kycLast.value = result.last_page || 1
      }),
      api.request<Page<any>>(`/admin/audit-logs?${params(auditPage.value, auditSize.value, auditFilters)}`).then((result) => {
        audit.value = result.data || []
        auditTotal.value = result.total || 0
        auditLast.value = result.last_page || 1
      }),
      api.request<Page<any>>(`/admin/reconciliation?page=${runPage.value}&per_page=${runSize.value}`).then((result) => {
        runs.value = result.data || []
        runTotal.value = result.total || 0
        runLast.value = result.last_page || 1
      }),
    ])
  })
}
onMounted(load)

// POST /admin/transactions/{id}/retry, then refresh the current transaction page.
async function retry(id: string) {
  await withBusy(async () => {
    await api.request(`/admin/transactions/${id}/retry`, { method: 'POST' })
    const result = await api.request<Page<any>>(`/admin/transactions?${params(txPage.value, txSize.value, txFilters)}`)
    transactions.value = result.data || []
  })
}

// POST /admin/transactions/{id}/reverse. A reason is required; cancelling the
// prompt aborts without calling the API.
async function reverse(id: string) {
  const reason = prompt('Reversal reason')
  if (!reason) return
  await withBusy(async () => {
    await api.request(`/admin/transactions/${id}/reverse`, { method: 'POST', body: JSON.stringify({ reason }) })
    const result = await api.request<Page<any>>(`/admin/transactions?${params(txPage.value, txSize.value, txFilters)}`)
    transactions.value = result.data || []
  })
}

// POST /admin/kyc/{id}/review. Approve sends an empty reason; reject uses a
// fixed "Documents unclear" note, then reloads the KYC queue.
async function review(id: string, approve: boolean) {
  await withBusy(async () => {
    await api.request(`/admin/kyc/${id}/review`, { method: 'POST', body: JSON.stringify({ approve, reason: approve ? '' : 'Documents unclear' }) })
    const result = await api.request<Page<any>>(`/admin/kyc?${params(kycPage.value, kycSize.value, kycFilters)}`)
    kyc.value = result.data || []
  })
}

// POST /admin/reconciliation starts a new run, then reloads the run list.
async function reconcile() {
  await withBusy(async () => {
    await api.request('/admin/reconciliation', { method: 'POST', body: JSON.stringify({}) })
    const result = await api.request<Page<any>>(`/admin/reconciliation?page=${runPage.value}&per_page=${runSize.value}`)
    runs.value = result.data || []
    runTotal.value = result.total || 0
    runLast.value = result.last_page || 1
  })
}
</script>
