<!-- Password or email OTP login. The bearer token is stored in the zelqo_token cookie. -->
<template>
  <div class="mx-auto grid max-w-5xl gap-8 lg:grid-cols-[1.1fr_0.9fr] lg:items-center">
    <section class="hidden rounded-[32px] p-10 text-white lg:block" style="background: var(--hero)">
      <p class="text-sm uppercase tracking-[0.2em] text-white/70">ZelqoPay wallet</p>
      <h1 class="mt-4 text-4xl font-semibold tracking-tight">Move money with a ledger you can trust.</h1>
      <p class="mt-4 max-w-md text-white/75">Fund, send, and withdraw in naira. Sign in with a password or a one-time email code.</p>
    </section>
    <section class="surface mx-auto w-full max-w-md rounded-[28px] p-6 sm:p-8">
      <h1 class="text-2xl font-semibold">Welcome back</h1>
      <p class="mt-2 text-sm" style="color: var(--muted)">Log in with your password or a one-time email code.</p>
      <div class="mt-6 grid grid-cols-2 gap-2 rounded-2xl p-1" style="background: var(--elevated)">
        <button class="rounded-xl py-2 text-sm" :class="mode === 'password' ? 'bg-green text-white' : ''" type="button" @click="mode = 'password'">Password</button>
        <button class="rounded-xl py-2 text-sm" :class="mode === 'otp' ? 'bg-green text-white' : ''" type="button" @click="mode = 'otp'">Email OTP</button>
      </div>
      <form v-if="mode === 'password'" class="mt-6 space-y-4" @submit.prevent="submitPassword">
        <input v-model="login" class="field" placeholder="Email or phone">
        <input v-model="password" type="password" class="field" placeholder="Password">
        <BusyButton :busy="busy" busy-label="Signing in…">Log in</BusyButton>
      </form>
      <!-- OTP form is two-step: first submit sends the code; after otpSent it verifies. -->
      <form v-else class="mt-6 space-y-4" @submit.prevent="otpSent ? submitOtp() : sendOtp()">
        <input v-model="email" type="email" class="field" placeholder="Email">
        <input v-if="otpSent" v-model="code" class="field" placeholder="6-digit code">
        <!-- Shown only when the API returns debug_code in local/dev. Production omits it. -->
        <p v-if="debugCode" class="text-sm text-pending">Local debug code: {{ debugCode }}</p>
        <BusyButton :busy="busy" :busy-label="otpSent ? 'Verifying…' : 'Sending code…'">{{ otpSent ? 'Verify code' : 'Send code' }}</BusyButton>
      </form>
      <ErrorBanner v-if="error" class="mt-4" :message="error" @retry="mode === 'password' ? submitPassword() : (otpSent ? submitOtp() : sendOtp())" />
      <p class="mt-6 text-sm" style="color: var(--muted)">New here? <NuxtLink to="/register" class="text-green">Create a wallet</NuxtLink></p>
    </section>
  </div>
</template>

<script setup lang="ts">
// Login page: password form or email OTP. On success useApi writes the bearer
// token into the zelqo_token cookie and we redirect to the wallet home.
const api = useApi()
const mode = ref<'password' | 'otp'>('password')
// Prefill the local seed account so developers can sign in quickly.
const login = ref('ada@zelqopay.test')
const password = ref('password')
const email = ref('ada@zelqopay.test')
const code = ref('')
const otpSent = ref(false)
const debugCode = ref('')
const error = ref('')
const busy = ref(false)

// POST /auth/login with email-or-phone plus password. useApi stores the token
// cookie and user profile; then we send the user to the wallet home.
async function submitPassword() {
  error.value = ''
  busy.value = true
  try {
    await api.loginPassword(login.value, password.value)
    await navigateTo('/')
  } catch (e) {
    error.value = apiErrorMessage(e)
  } finally {
    busy.value = false
  }
}

// POST /auth/otp/request. After a successful send the form switches to the
// verify step. debug_code is only present when the API is running locally.
async function sendOtp() {
  error.value = ''
  busy.value = true
  try {
    const result = await api.requestOtp(email.value)
    otpSent.value = true
    debugCode.value = result.debug_code || ''
  } catch (e) {
    error.value = apiErrorMessage(e)
  } finally {
    busy.value = false
  }
}

// POST /auth/otp/verify with the email and the 6-digit code. Same cookie
// write as password login, then redirect home.
async function submitOtp() {
  error.value = ''
  busy.value = true
  try {
    await api.verifyOtp(email.value, code.value)
    await navigateTo('/')
  } catch (e) {
    error.value = apiErrorMessage(e)
  } finally {
    busy.value = false
  }
}
</script>
