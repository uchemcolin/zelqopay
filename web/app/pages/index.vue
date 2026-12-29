<!-- Wallet home. Balance, fund, send, and withdraw all go through useApi. -->
<template>
  <div class="space-y-6">
    <LoadingBlock v-if="loading && !wallet" label="Loading wallet…" />
    <ErrorBanner v-else-if="error && !wallet" :message="error" @retry="load" />
    <template v-else>
      <section class="rounded-[32px] p-6 text-white md:p-8" style="background: var(--hero)">
        <div class="flex items-start justify-between gap-4">
          <div>
            <p class="text-sm text-white/70">{{ displayName(api.user.value) }}</p>
            <p class="mt-3 text-sm text-white/70">Available balance</p>
            <p class="mt-2 text-4xl font-semibold tracking-tight md:text-5xl">{{ hidden ? '••••••' : naira(balance) }}</p>
          </div>
          <button class="rounded-full bg-white/10 px-3 py-1 text-sm" type="button" @click="hidden = !hidden">{{ hidden ? 'Show' : 'Hide' }}</button>
        </div>
        <div class="mt-4"><StatusBadge :value="wallet?.kyc_status || 'unverified'" /></div>
        <div class="mt-8 grid grid-cols-3 gap-3">
          <NuxtLink to="/fund" class="rounded-2xl bg-green py-4 text-center font-medium">Fund</NuxtLink>
          <NuxtLink to="/transfer" class="rounded-2xl bg-white/10 py-4 text-center font-medium">Send</NuxtLink>
          <NuxtLink to="/withdraw" class="rounded-2xl bg-white/10 py-4 text-center font-medium">Withdraw</NuxtLink>
        </div>
      </section>

      <section>
        <div class="mb-3 flex items-center justify-between">
          <h2 class="text-lg font-medium">Recent activity</h2>
          <NuxtLink to="/history" class="text-sm text-green">See all</NuxtLink>
        </div>
        <ErrorBanner v-if="error" class="mb-3" :message="error" @retry="load" />
        <LoadingBlock v-if="loading" label="Refreshing activity…" />
        <div v-else class="space-y-2">
          <div v-for="tx in recent" :key="tx.id" class="surface flex items-center justify-between rounded-2xl px-4 py-3">
            <div>
              <p class="font-medium capitalize">{{ tx.type }}</p>
              <p class="text-xs" style="color: var(--muted)">{{ tx.reference }}</p>
            </div>
            <div class="text-right">
              <p :class="incoming(tx) ? 'text-green' : ''">{{ incoming(tx) ? '+' : '-' }}{{ naira(tx.amount_kobo) }}</p>
              <StatusBadge :value="tx.status" />
            </div>
          </div>
          <EmptyState v-if="!recent.length" title="No transactions yet" body="Fund your wallet to see activity here." />
        </div>
      </section>
    </template>
  </div>
</template>

<script setup lang="ts">
// Wallet home. Requires the auth middleware (token cookie + /me). Loads the
// wallet balance and the five most recent ledger rows. Amounts arrive in kobo.
definePageMeta({ middleware: 'auth' })
const api = useApi()
const hidden = ref(false)
const wallet = ref<any>(null)
const recent = ref<any[]>([])
const loading = ref(true)
const error = ref('')
const balance = computed(() => wallet.value?.balance_kobo || 0)

// Funding is always incoming. A transfer is incoming when this user is the
// counterparty (the recipient), not the sender.
function incoming(tx: any) {
  return tx.type === 'funding' || tx.counterparty_user_id === api.user.value?.id
}

// GET /wallet for the balance, then GET /transactions?per_page=5 for the preview.
// A 401 here clears the zelqo_token cookie inside useApi.
async function load() {
  loading.value = true
  error.value = ''
  try {
    wallet.value = await api.request('/wallet')
    const history = await api.request<Page<any>>('/transactions?per_page=5')
    recent.value = history.data || []
  } catch (e) {
    error.value = apiErrorMessage(e)
  } finally {
    loading.value = false
  }
}

onMounted(load)
</script>
