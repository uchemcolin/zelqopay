<!-- Uploads a private identity document for admin review. -->
<template>
  <div class="surface mx-auto max-w-lg rounded-[28px] p-6 sm:p-8">
    <h1 class="text-2xl font-semibold">Identity verification</h1>
    <LoadingBlock v-if="loading" label="Loading KYC status…" />
    <ErrorBanner v-else-if="loadError" class="mt-4" :message="loadError" @retry="load" />
    <template v-else>
      <div class="mt-3"><StatusBadge :value="status" /></div>
      <form class="mt-6 space-y-4" @submit.prevent="submit">
        <select v-model="documentType" class="field">
          <option value="nin">NIN</option>
          <option value="passport">Passport</option>
          <option value="drivers_license">Driver's license</option>
        </select>
        <label class="block text-sm" style="color: var(--muted)">Front of document<input type="file" accept="image/*" class="mt-2 block w-full" @change="front = ($event.target as HTMLInputElement).files?.[0] || null"></label>
        <label class="block text-sm" style="color: var(--muted)">Back of document<input type="file" accept="image/*" class="mt-2 block w-full" @change="back = ($event.target as HTMLInputElement).files?.[0] || null"></label>
        <label class="block text-sm" style="color: var(--muted)">Selfie<input type="file" accept="image/*" class="mt-2 block w-full" @change="selfie = ($event.target as HTMLInputElement).files?.[0] || null"></label>
        <BusyButton :busy="busy" busy-label="Uploading documents…">Submit documents</BusyButton>
      </form>
      <ErrorBanner v-if="error" class="mt-4" :message="error" @retry="submit" />
      <p v-if="success" class="mt-4 text-sm text-green">{{ success }}</p>
    </template>
  </div>
</template>

<script setup lang="ts">
definePageMeta({ middleware: 'auth' })
const api = useApi()
const status = ref('unverified')
const documentType = ref('nin')
const front = ref<File | null>(null)
const back = ref<File | null>(null)
const selfie = ref<File | null>(null)
const error = ref('')
const loadError = ref('')
const success = ref('')
const loading = ref(true)
const busy = ref(false)

async function load() {
  loading.value = true
  loadError.value = ''
  try {
    const result = await api.request<{ kyc_status: string }>('/kyc')
    status.value = result.kyc_status
  } catch (e) {
    loadError.value = apiErrorMessage(e)
  } finally {
    loading.value = false
  }
}

onMounted(load)

async function submit() {
  error.value = ''
  success.value = ''
  if (!front.value) {
    error.value = 'Front of document is required'
    return
  }
  const body = new FormData()
  body.set('document_type', documentType.value)
  body.set('front', front.value)
  if (back.value) body.set('back', back.value)
  if (selfie.value) body.set('selfie', selfie.value)
  busy.value = true
  try {
    await api.request('/kyc', { method: 'POST', body })
    success.value = 'Submitted for review.'
    status.value = 'pending'
  } catch (e) {
    error.value = apiErrorMessage(e)
  } finally {
    busy.value = false
  }
}
</script>
