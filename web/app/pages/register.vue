<!-- Registration collects split names and a Nigerian or international phone. -->
<template>
  <div class="surface mx-auto max-w-lg rounded-[28px] p-6 sm:p-8">
    <h1 class="text-2xl font-semibold">Open your ZelqoPay wallet</h1>
    <p class="mt-2 text-sm" style="color: var(--muted)">Use an international number with + or a Nigerian number without +.</p>
    <form class="mt-6 space-y-4" @submit.prevent="submit">
      <div class="grid gap-4 sm:grid-cols-2">
        <input v-model="firstname" class="field" placeholder="First name" required>
        <input v-model="lastname" class="field" placeholder="Last name" required>
      </div>
      <input v-model="middlename" class="field" placeholder="Middle name (optional)">
      <input v-model="email" class="field" placeholder="Email">
      <input v-model="phone" class="field" placeholder="Phone, e.g. 0803... or +234...">
      <input v-model="password" type="password" class="field" placeholder="Password">
      <BusyButton :busy="busy" busy-label="Creating wallet…">Create wallet</BusyButton>
    </form>
    <ErrorBanner v-if="error" class="mt-4" :message="error" @retry="submit" />
    <p class="mt-6 text-sm" style="color: var(--muted)">Already have a wallet? <NuxtLink to="/login" class="text-green">Log in</NuxtLink></p>
  </div>
</template>

<script setup lang="ts">
// Registration page. Collects split names, email, phone, and password, then
// POSTs /auth/register. Success writes the zelqo_token cookie and opens the wallet.
const api = useApi()
const firstname = ref('')
const middlename = ref('')
const lastname = ref('')
const email = ref('')
const phone = ref('')
const password = ref('')
const error = ref('')
const busy = ref(false)

// POST /auth/register. The API validates phone format (Nigerian without + or
// international with +) and returns a token so the user is logged in immediately.
async function submit() {
  error.value = ''
  busy.value = true
  try {
    await api.register({
      firstname: firstname.value,
      middlename: middlename.value,
      lastname: lastname.value,
      email: email.value,
      phone: phone.value,
      password: password.value,
    })
    await navigateTo('/')
  } catch (e) {
    error.value = apiErrorMessage(e)
  } finally {
    busy.value = false
  }
}
</script>
