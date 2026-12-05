<script setup>
/**
 * Verificación manual de conductores.
 *
 * Lista las postulaciones pendientes (`driver_applications`) y permite
 * aprobar o rechazar (con motivo). La consulta de identidad y antecedentes
 * la hace el administrador MANUALMENTE en las páginas públicas del Estado
 * colombiano (enlaces rápidos abajo). No hay automatización de consultas.
 *
 * Al aprobar: verificationStatus='verified', rol driver y driver_profile.
 * Al rechazar: verificationStatus='rejected' + verificationNotes (motivo
 * visible para el conductor en su pantalla de estado).
 */
import { computed, onMounted, ref } from 'vue'
import { BadgeCheck, Check, ExternalLink, ShieldCheck, X } from 'lucide-vue-next'
import Modal from '../components/ui/Modal.vue'
import Badge from '../components/ui/Badge.vue'
import { verificacionesService } from '../services/data.js'
import { useAsyncData } from '../composables/useAsyncData.js'
import { useToast } from '../composables/useToast.js'
import { useAuthStore } from '../stores/auth.js'

const toast = useToast()
const authStore = useAuthStore()

const applications = ref([])
const busy = ref(false)
const rejectModal = ref({ open: false, item: null, notes: '' })
const approveModal = ref({ open: false, item: null })

const data = useAsyncData(() => verificacionesService.listPending())

// Enlaces de consulta MANUAL (se abren en pestaña nueva). Las URLs exactas
// de cada trámite están en docs/PROCESO_VERIFICACION_MANUAL.md.
const GOV_LINKS = [
  { label: 'Registraduría', url: 'https://www.registraduria.gov.co' },
  { label: 'Policía Nacional', url: 'https://www.policia.gov.co' },
  { label: 'Procuraduría', url: 'https://www.procuraduria.gov.co' },
  { label: 'Contraloría', url: 'https://www.contraloria.gov.co' },
]

const pendingCount = computed(() => applications.value.length)

async function load() {
  const result = await data.refresh()
  if (result) applications.value = result
}

onMounted(load)

function adminIdentity() {
  const name = authStore.displayName || authStore.user?.email || 'admin'
  const uid = authStore.user?.uid || ''
  return uid ? `${name} (${uid})` : name
}

function openApprove(item) {
  approveModal.value = { open: true, item }
}

async function confirmApprove() {
  const item = approveModal.value.item
  if (!item) return
  busy.value = true
  try {
    await verificacionesService.approve(item.id, adminIdentity())
    toast.success('Conductor verificado y aprobado')
    approveModal.value.open = false
    await load()
  } catch (e) {
    toast.error(e?.message || 'No se pudo aprobar la solicitud')
  } finally {
    busy.value = false
  }
}

function openReject(item) {
  rejectModal.value = { open: true, item, notes: '' }
}

async function confirmReject() {
  const { item, notes } = rejectModal.value
  if (!item) return
  if (!notes.trim()) {
    toast.error('Escribe el motivo del rechazo')
    return
  }
  busy.value = true
  try {
    await verificacionesService.reject(item.id, notes, adminIdentity())
    toast.success('Solicitud rechazada')
    rejectModal.value.open = false
    await load()
  } catch (e) {
    toast.error(e?.message || 'No se pudo rechazar la solicitud')
  } finally {
    busy.value = false
  }
}

function formatDate(value) {
  if (!value) return '—'
  const date = value?.toDate ? value.toDate() : new Date(value)
  if (Number.isNaN(date.getTime())) return '—'
  return new Intl.DateTimeFormat('es-CO', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  }).format(date)
}
</script>

<template>
  <div class="space-y-4">
    <div class="flex flex-wrap items-start justify-between gap-3">
      <div>
        <h2 class="text-lg font-semibold text-neutral-900">Verificación de conductores</h2>
        <p class="text-sm text-neutral-500">
          Consulta identidad y antecedentes manualmente en las páginas del Estado y registra la decisión
        </p>
      </div>
      <span class="rounded-full bg-amber-50 px-3 py-1 text-sm font-medium text-amber-700 ring-1 ring-inset ring-amber-600/20">
        {{ pendingCount }} pendiente{{ pendingCount === 1 ? '' : 's' }}
      </span>
    </div>

    <!-- Enlaces rápidos de consulta manual -->
    <div class="flex flex-wrap gap-2 rounded-xl border border-neutral-200 bg-white p-3">
      <span class="flex items-center gap-1.5 text-xs font-medium text-neutral-500">
        <ShieldCheck :size="14" />
        Consulta manual:
      </span>
      <a
        v-for="link in GOV_LINKS"
        :key="link.url"
        :href="link.url"
        target="_blank"
        rel="noopener noreferrer"
        class="inline-flex items-center gap-1 rounded-lg border border-neutral-300 px-2.5 py-1 text-xs font-medium text-neutral-700 transition hover:bg-neutral-50"
      >
        {{ link.label }}
        <ExternalLink :size="12" class="text-neutral-400" />
      </a>
    </div>

    <div
      v-if="data.loading.value"
      class="rounded-xl border border-neutral-200 bg-white p-10 text-center text-sm text-neutral-500"
    >
      Cargando postulaciones…
    </div>

    <div
      v-else-if="!applications.length"
      class="rounded-xl border border-dashed border-neutral-300 bg-white p-10 text-center"
    >
      <BadgeCheck :size="30" class="mx-auto text-neutral-300" />
      <p class="mt-2 text-sm font-medium text-neutral-700">No hay postulaciones pendientes de verificación</p>
    </div>

    <div v-else class="grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
      <article
        v-for="app in applications"
        :key="app.id"
        class="flex flex-col rounded-xl border border-neutral-200 bg-white p-4 shadow-sm"
      >
        <div class="flex items-start justify-between gap-2">
          <div class="min-w-0">
            <h3 class="truncate text-sm font-semibold text-neutral-800">
              {{ app.full_name || app.name || 'Sin nombre' }}
            </h3>
            <p class="truncate text-xs text-neutral-500">
              Cédula {{ app.id_number || '—' }}
            </p>
          </div>
          <Badge :label="app.verificationStatus || 'pending'" />
        </div>

        <dl class="mt-3 space-y-1 text-xs text-neutral-600">
          <div class="flex justify-between gap-2">
            <dt>Postulación</dt>
            <dd>{{ formatDate(app.created_at) }}</dd>
          </div>
          <div class="flex justify-between gap-2">
            <dt>Nacimiento</dt>
            <dd>{{ app.birth_date || '—' }}</dd>
          </div>
          <div class="flex justify-between gap-2">
            <dt>Expedición cédula</dt>
            <dd>{{ app.id_issue_date || '—' }}</dd>
          </div>
          <div class="flex justify-between gap-2">
            <dt>Dirección</dt>
            <dd class="truncate">{{ app.address || '—' }}</dd>
          </div>
          <div class="flex justify-between gap-2">
            <dt>Licencia</dt>
            <dd>{{ app.license_number || '—' }}</dd>
          </div>
          <div class="flex justify-between gap-2">
            <dt>Vehículo</dt>
            <dd class="truncate">
              {{ app.vehicle_type === 'car' ? 'Carro' : 'Moto' }}
              <template v-if="app.plate"> · {{ app.plate }}</template>
            </dd>
          </div>
          <div class="flex justify-between gap-2">
            <dt>Teléfono</dt>
            <dd>{{ app.phone || '—' }}</dd>
          </div>
        </dl>

        <p
          v-if="app.dataAuthorizationAccepted"
          class="mt-2 rounded-md bg-emerald-50 px-2 py-1 text-[11px] text-emerald-700"
        >
          Autorización de datos aceptada ({{ app.dataAuthorizationVersion || 'v1' }})
        </p>
        <p v-else class="mt-2 rounded-md bg-red-50 px-2 py-1 text-[11px] text-red-700">
          Sin autorización de tratamiento de datos
        </p>

        <div class="mt-4 flex gap-2 border-t border-neutral-100 pt-3">
          <button
            class="flex-1 rounded-lg bg-emerald-600 px-3 py-1.5 text-xs font-semibold text-white transition hover:bg-emerald-700 disabled:opacity-60"
            :disabled="busy"
            @click="openApprove(app)"
          >
            <Check :size="14" class="mr-1 inline" />
            Aprobar
          </button>
          <button
            class="flex-1 rounded-lg bg-red-600 px-3 py-1.5 text-xs font-semibold text-white transition hover:bg-red-700 disabled:opacity-60"
            :disabled="busy"
            @click="openReject(app)"
          >
            <X :size="14" class="mr-1 inline" />
            Rechazar
          </button>
        </div>
      </article>
    </div>

    <!-- Confirmación de aprobación -->
    <Modal
      :model-value="approveModal.open"
      title="Aprobar conductor"
      @update:model-value="approveModal.open = $event"
    >
      <p class="text-sm text-neutral-600">
        ¿Confirmas que verificaste manualmente la identidad y los antecedentes de
        <strong>{{ approveModal.item?.full_name || approveModal.item?.name }}</strong>
        (cédula {{ approveModal.item?.id_number || '—' }})?
      </p>
      <p class="mt-2 text-xs text-neutral-500">
        Al aprobar, el usuario pasa a rol conductor y se activa su perfil.
      </p>
      <template #footer>
        <button
          class="rounded-lg border border-neutral-300 px-3 py-2 text-sm font-medium text-neutral-700 transition hover:bg-neutral-50"
          @click="approveModal.open = false"
        >
          Cancelar
        </button>
        <button
          class="rounded-lg bg-emerald-600 px-3 py-2 text-sm font-semibold text-white transition hover:bg-emerald-700 disabled:opacity-60"
          :disabled="busy"
          @click="confirmApprove"
        >
          Sí, aprobar
        </button>
      </template>
    </Modal>

    <!-- Rechazo con motivo obligatorio -->
    <Modal
      :model-value="rejectModal.open"
      title="Rechazar solicitud"
      @update:model-value="rejectModal.open = $event"
    >
      <p class="text-sm text-neutral-600">
        El motivo se mostrará al conductor en su pantalla de estado de verificación.
      </p>
      <textarea
        v-model="rejectModal.notes"
        rows="4"
        placeholder="Ej: El nombre no coincide con el registrado en la Registraduría…"
        class="mt-3 w-full rounded-lg border border-neutral-300 p-3 text-sm text-neutral-800 focus:border-carsigo-500 focus:outline-none focus:ring-1 focus:ring-carsigo-500"
      ></textarea>
      <template #footer>
        <button
          class="rounded-lg border border-neutral-300 px-3 py-2 text-sm font-medium text-neutral-700 transition hover:bg-neutral-50"
          @click="rejectModal.open = false"
        >
          Cancelar
        </button>
        <button
          class="rounded-lg bg-red-600 px-3 py-2 text-sm font-semibold text-white transition hover:bg-red-700 disabled:opacity-60"
          :disabled="busy || !rejectModal.notes.trim()"
          @click="confirmReject"
        >
          Rechazar
        </button>
      </template>
    </Modal>
  </div>
</template>
