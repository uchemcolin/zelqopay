<!-- Starts funding and opens the Paystack or mock checkout URL. -->
<template>
  <div class="surface mx-auto max-w-md rounded-[28px] p-6 sm:p-8">
    <h1 class="text-2xl font-semibold">Fund wallet</h1>
    <p class="mt-2 text-sm" style="color: var(--muted)">Amount in naira. Checkout opens Paystack or the local mock page.</p>
    <form class="mt-6 space-y-4" @submit.prevent="submit">
      <input v-model.number="nairaAmount" type="number" min="1" class="field" placeholder="Amount (NGN)">
      <BusyButton :busy="busy" busy-label="Opening checkout…">Continue to checkout</BusyButton>
    </form>
    <ErrorBanner v-if="error" class="mt-4" :message="error" @retry="submit" />
  </div>
</template>

<script setup lang="ts">
// Fund wallet. Auth required. The form takes naira; the API expects kobo.
// POST /funding is idempotent so a double-click cannot create two checkouts.
definePageMeta({ middleware: 'auth' })
const api = useApi()
const nairaAmount = ref(1000)
const error = ref('')
const busy = ref(false)

// POST /funding with amount_kobo and an Idempotency-Key. On success the
// browser leaves the SPA and opens authorization_url (Paystack or local mock).
// busy stays true on success because the page is navigating away; it is
// cleared only when the request fails so the user can retry.
async function submit() {
  error.value = ''
  busy.value = true
  try {
    const result = await api.request<{ authorization_url: string }>('/funding', {
      method: 'POST',
      idempotent: true,
      body: JSON.stringify({ amount_kobo: Math.round(nairaAmount.value * 100) }),
    })
    window.location.href = result.authorization_url
  } catch (e) {
    error.value = apiErrorMessage(e)
    busy.value = false
  }
}
</script>
