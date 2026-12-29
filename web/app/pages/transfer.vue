<!-- Sends money to another ZelqoPay login. useApi attaches an Idempotency-Key. -->
<template>
  <div class="surface mx-auto max-w-md rounded-[28px] p-6 sm:p-8">
    <h1 class="text-2xl font-semibold">Send money</h1>
    <!-- First submit only reviews; the second submit posts the transfer. -->
    <form class="mt-6 space-y-4" @submit.prevent="confirming ? submit() : confirming = true">
      <input v-model="recipient" class="field" placeholder="Recipient email or phone">
      <input v-model.number="nairaAmount" type="number" min="1" class="field" placeholder="Amount (NGN)">
      <div v-if="confirming" class="rounded-2xl p-4 text-sm" style="background: var(--elevated)">
        Send {{ naira(Math.round(nairaAmount * 100)) }} to {{ recipient }}?
      </div>
      <BusyButton :busy="busy" :busy-label="confirming ? 'Sending…' : 'Please wait…'">{{ confirming ? 'Confirm transfer' : 'Review transfer' }}</BusyButton>
    </form>
    <ErrorBanner v-if="error" class="mt-4" :message="error" @retry="submit" />
    <p v-if="success" class="mt-4 text-sm text-green">{{ success }}</p>
  </div>
</template>

<script setup lang="ts">
// Send money to another ZelqoPay user by email or phone. Auth required.
// The first form submit only shows a confirmation; the second POSTs /transfers
// with an Idempotency-Key so a retry cannot debit twice.
definePageMeta({ middleware: 'auth' })
const api = useApi()
const recipient = ref('')
const nairaAmount = ref(100)
const confirming = ref(false)
const error = ref('')
const success = ref('')
const busy = ref(false)

// POST /transfers with recipient, amount_kobo, and Idempotency-Key.
// Amount is entered in naira and converted to kobo before the request.
async function submit() {
  error.value = ''
  success.value = ''
  busy.value = true
  try {
    await api.request('/transfers', {
      method: 'POST',
      idempotent: true,
      body: JSON.stringify({ recipient: recipient.value, amount_kobo: Math.round(nairaAmount.value * 100) }),
    })
    success.value = 'Transfer completed.'
    confirming.value = false
  } catch (e) {
    error.value = apiErrorMessage(e)
  } finally {
    busy.value = false
  }
}
</script>
