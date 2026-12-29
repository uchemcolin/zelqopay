<!-- Pays out to a saved Nigerian bank account after KYC. -->
<template>
  <div class="mx-auto max-w-md space-y-6">
    <div class="surface rounded-[28px] p-6 sm:p-8">
      <h1 class="text-2xl font-semibold">Withdraw</h1>
      <p class="mt-2 text-sm" style="color: var(--muted)">Verified wallets can pay out to a saved bank account.</p>
      <form class="mt-6 space-y-4" @submit.prevent="saveBank">
        <input v-model="bankCode" class="field" placeholder="Bank code">
        <input v-model="accountNumber" class="field" placeholder="Account number">
        <input v-model="accountName" class="field" placeholder="Account name">
        <BusyButton kind="ghost" class="w-full !rounded-2xl py-3" :busy="saving" busy-label="Saving bank account…">Save bank account</BusyButton>
      </form>
    </div>
    <div class="surface rounded-[28px] p-6 sm:p-8">
      <LoadingBlock v-if="loading" label="Loading bank accounts…" />
      <ErrorBanner v-else-if="loadError" :message="loadError" @retry="load" />
      <form v-else class="space-y-4" @submit.prevent="withdraw">
        <select v-model="bankId" class="field">
          <option value="">Select bank account</option>
          <option v-for="bank in banks" :key="bank.id" :value="bank.id">{{ bank.account_name }} · {{ bank.account_last4 }}</option>
        </select>
        <input v-model.number="nairaAmount" type="number" min="1" class="field" placeholder="Amount (NGN)">
        <BusyButton :busy="busy" busy-label="Submitting withdrawal…">Withdraw</BusyButton>
      </form>
      <ErrorBanner v-if="error" class="mt-4" :message="error" @retry="withdraw" />
      <p v-if="success" class="mt-4 text-sm text-green">{{ success }}</p>
    </div>
  </div>
</template>

<script setup lang="ts">
// Withdraw page. Auth required. The user first saves a Nigerian bank account,
// then pays out from the wallet. The API rejects unverified KYC with an error.
definePageMeta({ middleware: 'auth' })
const api = useApi()
const banks = ref<any[]>([])
const bankId = ref('')
// Prefill a local seed bank so developers can save an account quickly.
const bankCode = ref('058')
const accountNumber = ref('0123456789')
const accountName = ref('Ada Okafor')
const nairaAmount = ref(100)
const error = ref('')
const loadError = ref('')
const success = ref('')
const loading = ref(true)
const saving = ref(false)
const busy = ref(false)

// GET /bank-accounts. The payout form only lists last4, never the full number.
async function load() {
  loading.value = true
  loadError.value = ''
  try {
    banks.value = await api.request('/bank-accounts')
  } catch (e) {
    loadError.value = apiErrorMessage(e)
  } finally {
    loading.value = false
  }
}
onMounted(load)

// POST /bank-accounts with bank_code, account_number, and account_name.
// Reloads the list so the new account appears in the payout select.
async function saveBank() {
  error.value = ''
  success.value = ''
  saving.value = true
  try {
    await api.request('/bank-accounts', {
      method: 'POST',
      body: JSON.stringify({ bank_code: bankCode.value, account_number: accountNumber.value, account_name: accountName.value }),
    })
    await load()
    success.value = 'Bank account saved.'
  } catch (e) {
    error.value = apiErrorMessage(e)
  } finally {
    saving.value = false
  }
}

// POST /withdrawals with bank_account_id, amount_kobo, and an Idempotency-Key
// so a retry cannot pay out twice. Amount is entered in naira.
async function withdraw() {
  error.value = ''
  success.value = ''
  busy.value = true
  try {
    await api.request('/withdrawals', {
      method: 'POST',
      idempotent: true,
      body: JSON.stringify({ bank_account_id: bankId.value, amount_kobo: Math.round(nairaAmount.value * 100) }),
    })
    success.value = 'Withdrawal submitted.'
  } catch (e) {
    error.value = apiErrorMessage(e)
  } finally {
    busy.value = false
  }
}
</script>
