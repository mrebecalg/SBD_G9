<script setup>
import { computed, inject, onMounted, reactive, ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import {
  cancelarCredencial,
  canjearCredencial,
  createCredencial,
  getCatalogos,
  getCredenciales,
  verificarCredencial,
} from '../services/api.js'

defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
})

const emit = defineEmits(['navegar', 'cerrar_sesion'])

const sesion = inject('sesion_usuario', ref(null))
const rol = computed(() => sesion?.value?.rol || '')
const es_visitante = computed(() => rol.value === 'visitante')
const es_validador = computed(() => rol.value === 'guia' || rol.value === 'comercio')
const es_institucion = computed(() => rol.value === 'institucion')

const titulo_pagina = computed(() => {
  if (es_visitante.value) return 'Mis Credenciales'
  if (es_validador.value) return 'Validación y Canje de Credenciales'
  return 'Consulta de Credenciales'
})

const ceja_pagina = computed(() => {
  if (es_visitante.value) return 'CREDENCIALES DIGITALES'
  if (es_validador.value) return 'CONTROL DE ACCESO'
  return 'AUDITORÍA DE CREDENCIALES'
})

// Catálogo de hitos (solo para visitante al emitir)
const hitos = ref([])

// Formulario emitir credencial (solo visitante)
const hoy = new Date().toISOString().slice(0, 10)
const form_emitir = reactive({
  id_hito: '',
  fecha_visita: hoy,
  hora_visita: '10:00',
  numero_beneficiarios: 1,
  monto: 10,
  codigo: '',
})
const emitiendo = ref(false)

const hito_seleccionado = computed(() =>
  hitos.value.find((h) => Number(h.id_hito) === Number(form_emitir.id_hito)) || null
)

// Panel de verificación y canje (solo guía y comercio)
const codigo_verificar = ref('')
const fecha_hora_verificar = ref('')
const verificando = ref(false)
const canjeando = ref(false)
const resultado_verificacion = ref(null)

// Tabla paginada y ordenable
const filtros = reactive({
  estado: '',
  search: '',
})
const sort_by = ref('fecha_visita')
const sort_dir = ref('desc')
const page = ref(1)
const page_size = ref(8)
const items = ref([])
const total = ref(0)
const cargando = ref(false)

const ok_msg = ref('')
const err_msg = ref('')

const total_paginas = computed(() => Math.max(1, Math.ceil(total.value / page_size.value)))

async function cargarCredenciales() {
  cargando.value = true
  err_msg.value = ''
  try {
    const resp = await getCredenciales({
      estado: filtros.estado,
      search: filtros.search,
      page: page.value,
      page_size: page_size.value,
      sort_by: sort_by.value,
      sort_dir: sort_dir.value,
    })
    items.value = resp.items || []
    total.value = resp.total ?? 0
  } catch (err) {
    err_msg.value = err.message || 'No se pudieron cargar las credenciales.'
  } finally {
    cargando.value = false
  }
}

async function cargarHitos() {
  if (!es_visitante.value) return
  try {
    const cat = await getCatalogos()
    hitos.value = cat.hitos || []
    if (hitos.value.length > 0 && !form_emitir.id_hito) {
      form_emitir.id_hito = hitos.value[0].id_hito
    }
  } catch {
    // Sin bloqueo
  }
}

function ordenarPor(campo) {
  if (sort_by.value === campo) {
    sort_dir.value = sort_dir.value === 'asc' ? 'desc' : 'asc'
  } else {
    sort_by.value = campo
    sort_dir.value = 'asc'
  }
  page.value = 1
  cargarCredenciales()
}

function iconoOrden(campo) {
  if (sort_by.value !== campo) return '⇅'
  return sort_dir.value === 'asc' ? '↑' : '↓'
}

// Acciones de visitante
async function emitirNuevaCredencial() {
  ok_msg.value = ''
  err_msg.value = ''
  emitiendo.value = true
  try {
    const payload = {
      id_hito: Number(form_emitir.id_hito),
      fecha_visita: form_emitir.fecha_visita,
      hora_visita: form_emitir.hora_visita,
      numero_beneficiarios: Number(form_emitir.numero_beneficiarios),
      monto: Number(form_emitir.monto),
    }
    if (form_emitir.codigo.trim() !== '') {
      payload.codigo = form_emitir.codigo.trim()
    }
    const resp = await createCredencial(payload)
    ok_msg.value = `${resp.mensaje} Código asignado: ${resp.credencial.codigo}`
    form_emitir.codigo = ''
    page.value = 1
    await cargarCredenciales()
  } catch (err) {
    err_msg.value = err.message || 'No se pudo emitir la credencial.'
  } finally {
    emitiendo.value = false
  }
}

async function cancelar(codigo) {
  if (!window.confirm(`¿Deseas cancelar la credencial ${codigo}?`)) return
  ok_msg.value = ''
  err_msg.value = ''
  try {
    const resp = await cancelarCredencial(codigo)
    ok_msg.value = resp.mensaje
    await cargarCredenciales()
  } catch (err) {
    err_msg.value = err.message || 'No se pudo cancelar la credencial.'
  }
}

// Acciones de validador (guía / comercio)
async function ejecutarVerificacion() {
  ok_msg.value = ''
  err_msg.value = ''
  resultado_verificacion.value = null
  const cod = codigo_verificar.value.trim()
  if (!cod) {
    err_msg.value = 'Ingresa un código de credencial para verificar.'
    return
  }

  verificando.value = true
  try {
    const fh = fecha_hora_verificar.value ? `${fecha_hora_verificar.value}:00` : null
    resultado_verificacion.value = await verificarCredencial(cod, fh)
  } catch (err) {
    err_msg.value = err.message || 'Error al verificar la credencial.'
  } finally {
    verificando.value = false
  }
}

async function ejecutarCanje() {
  if (!resultado_verificacion.value?.es_valida) return
  ok_msg.value = ''
  err_msg.value = ''
  canjeando.value = true
  try {
    const cod = resultado_verificacion.value.codigo
    const fh = fecha_hora_verificar.value ? `${fecha_hora_verificar.value}:00` : null
    const resp = await canjearCredencial(cod, fh)
    ok_msg.value = resp.mensaje
    resultado_verificacion.value = await verificarCredencial(cod, fh)
    await cargarCredenciales()
  } catch (err) {
    err_msg.value = err.message || 'No se pudo canjear la credencial.'
  } finally {
    canjeando.value = false
  }
}

function claseEstado(estado) {
  if (estado === 'emitido') return 'badge-emitido'
  if (estado === 'canjeado') return 'badge-canjeado'
  if (estado === 'cancelado') return 'badge-cancelado'
  return 'badge-vencido'
}

onMounted(async () => {
  await Promise.all([cargarHitos(), cargarCredenciales()])
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="credenciales"
    :ceja_texto="ceja_pagina"
    :titulo_vista="titulo_pagina"
    @navegar="(destino) => emit('navegar', destino)"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div v-if="ok_msg" class="ban" style="margin-bottom: 14px;">{{ ok_msg }}</div>
    <div v-if="err_msg" class="alerta_error">{{ err_msg }}</div>

    <!-- PANEL EXCLUSIVO VISITANTE: EMITIR CREDENCIAL -->
    <form v-if="es_visitante" class="c" style="padding: 22px; margin-bottom: 20px;" @submit.prevent="emitirNuevaCredencial">
      <h3 style="margin: 0 0 14px;">Emitir nueva credencial</h3>
      <div class="f">
        <div class="s2">
          <label>Hito turístico *</label>
          <select v-model="form_emitir.id_hito" required>
            <option v-for="h in hitos" :key="h.id_hito" :value="h.id_hito">
              {{ h.nombre }}
              {{ h.libre_acceso ? '(Libre acceso)' : `(${String(h.hora_apertura || '').slice(0, 5)} - ${String(h.hora_cierre || '').slice(0, 5)})` }}
            </option>
          </select>
          <p v-if="hito_seleccionado && !hito_seleccionado.libre_acceso" class="subtexto">
            Horario operativo del hito: {{ String(hito_seleccionado.hora_apertura).slice(0, 5) }} a {{ String(hito_seleccionado.hora_cierre).slice(0, 5) }}.
          </p>
        </div>
        <div>
          <label>Fecha de visita *</label>
          <input v-model="form_emitir.fecha_visita" type="date" :min="hoy" required />
        </div>
        <div>
          <label>Hora de visita *</label>
          <input v-model="form_emitir.hora_visita" type="time" required />
        </div>
        <div>
          <label>Número de beneficiarios *</label>
          <input v-model="form_emitir.numero_beneficiarios" type="number" min="1" required />
        </div>
        <div>
          <label>Monto ($) *</label>
          <input v-model="form_emitir.monto" type="number" min="0" step="0.01" required />
        </div>
        <div class="s2">
          <label>Código alfanumérico (opcional, se genera automáticamente si lo dejas vacío)</label>
          <input v-model="form_emitir.codigo" type="text" placeholder="Solo letras y números, sin espacios ni guiones" />
        </div>
      </div>
      <div class="row end" style="margin-top: 16px;">
        <button type="submit" class="btn r" :disabled="emitiendo">
          {{ emitiendo ? 'Emitiendo...' : 'Emitir credencial' }}
        </button>
      </div>
    </form>

    <!-- PANEL EXCLUSIVO VALIDADOR (GUÍA / COMERCIO): VERIFICAR Y CANJEAR -->
    <div v-if="es_validador" class="c" style="padding: 22px; margin-bottom: 20px;">
      <h3 style="margin: 0 0 14px;">Verificar y canjear credencial digital</h3>
      <form class="filtros-grid" @submit.prevent="ejecutarVerificacion">
        <div>
          <label>Código de credencial *</label>
          <input v-model="codigo_verificar" type="text" placeholder="Ej. CRED20260001" required />
        </div>
        <div>
          <label>Fecha y hora de verificación (opcional)</label>
          <input v-model="fecha_hora_verificar" type="datetime-local" />
        </div>
        <div style="display: flex; align-items: flex-end;">
          <button type="submit" class="btn r" style="width: 100%;" :disabled="verificando">
            {{ verificando ? 'Verificando...' : 'Verificar credencial' }}
          </button>
        </div>
      </form>

      <!-- Resultado de verificación -->
      <div v-if="resultado_verificacion" class="panel-resultado">
        <div class="row" style="justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 10px;">
          <div class="row" style="gap: 10px; align-items: center;">
            <span class="badge-estado" :class="resultado_verificacion.es_valida ? 'badge-canjeado' : 'badge-cancelado'">
              {{ resultado_verificacion.es_valida ? 'VÁLIDA' : 'NO VÁLIDA' }}
            </span>
            <strong>{{ resultado_verificacion.motivo }}</strong>
          </div>

          <button
            type="button"
            class="btn r"
            :disabled="!resultado_verificacion.es_valida || canjeando"
            @click="ejecutarCanje"
          >
            {{ canjeando ? 'Canjeando...' : 'Canjear Credencial' }}
          </button>
        </div>

        <div v-if="resultado_verificacion.id_hito" class="resumen-grid">
          <div><span class="subtexto">Hito:</span> <strong>{{ resultado_verificacion.nombre_hito }}</strong></div>
          <div><span class="subtexto">Visitante:</span> <strong>{{ resultado_verificacion.id_usuario_visitante }}</strong></div>
          <div><span class="subtexto">Beneficiarios:</span> <strong>{{ resultado_verificacion.numero_beneficiarios }}</strong></div>
          <div><span class="subtexto">Programada:</span> <strong>{{ resultado_verificacion.fecha_visita }} · {{ String(resultado_verificacion.hora_visita || '').slice(0, 5) }}</strong></div>
        </div>

        <div v-if="resultado_verificacion.promociones_vigentes && resultado_verificacion.promociones_vigentes.length" style="margin-top: 14px;">
          <div class="eb">PROMOCIONES VIGENTES APLICABLES AL RECORRIDO</div>
          <div class="promos-lista">
            <div v-for="p in resultado_verificacion.promociones_vigentes" :key="p.id_expprom" class="promo-card">
              <strong>{{ p.titulo }}</strong>
              <span class="subtexto"> · {{ p.razon_social_comercio }} ({{ p.nombre_ruta }})</span>
              <div class="subtexto">
                Precio neto: <strong>$ {{ Number(p.precio_neto).toFixed(2) }}</strong> ({{ Number(p.porcentaje_descuento).toFixed(0) }}% desc.)
                <span v-if="p.codigo_promocional"> · Código: <strong>{{ p.codigo_promocional }}</strong></span>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- FILTROS DE TABLA -->
    <form class="c" style="padding: 16px; margin-bottom: 16px;" @submit.prevent="page = 1; cargarCredenciales()">
      <div class="filtros-grid">
        <div>
          <label>Buscar por código{{ es_validador ? '' : ' o hito' }}</label>
          <input v-model="filtros.search" type="text" placeholder="Ej. CRED20260001" />
        </div>
        <div>
          <label>Estado</label>
          <select v-model="filtros.estado" @change="page = 1; cargarCredenciales()">
            <option value="">Todos</option>
            <option value="emitido">Emitido</option>
            <option value="canjeado">Canjeado</option>
            <option value="cancelado">Cancelado</option>
            <option value="vencido">Vencido</option>
          </select>
        </div>
        <div style="display: flex; align-items: flex-end; gap: 8px;">
          <button type="submit" class="btn r" :disabled="cargando">Filtrar</button>
          <button
            type="button"
            class="act"
            @click="filtros.estado = ''; filtros.search = ''; page = 1; cargarCredenciales()"
          >
            Limpiar
          </button>
        </div>
      </div>
    </form>

    <!-- TABLA DE CREDENCIALES -->
    <div class="c" style="padding: 0; overflow-x: auto;">
      <table class="tabla-datos">
        <thead>
          <tr>
            <th class="ordenable" @click="ordenarPor('codigo')">Código {{ iconoOrden('codigo') }}</th>
            <th>Hito</th>
            <th v-if="!es_visitante">Visitante</th>
            <th class="ordenable" @click="ordenarPor('fecha_visita')">Fecha / Hora {{ iconoOrden('fecha_visita') }}</th>
            <th class="ordenable" @click="ordenarPor('numero_beneficiarios')">Beneficiarios {{ iconoOrden('numero_beneficiarios') }}</th>
            <th class="ordenable" @click="ordenarPor('monto')">Monto {{ iconoOrden('monto') }}</th>
            <th class="ordenable" @click="ordenarPor('estado')">Estado {{ iconoOrden('estado') }}</th>
            <th v-if="es_institucion">Validador / Canje</th>
            <th v-if="es_visitante">Acción</th>
          </tr>
        </thead>
        <tbody>
          <tr v-if="cargando">
            <td :colspan="es_institucion ? 8 : 7" class="celda-centro">Cargando credenciales...</td>
          </tr>
          <tr v-else-if="items.length === 0">
            <td :colspan="es_institucion ? 8 : 7" class="celda-centro">No hay credenciales para mostrar.</td>
          </tr>
          <tr v-for="cr in items" :key="cr.codigo">
            <td><code class="codigo-badge">{{ cr.codigo }}</code></td>
            <td>{{ cr.nombre_hito }}</td>
            <td v-if="!es_visitante">
              <strong>{{ cr.nombre_visitante }}</strong>
              <div class="subtexto">{{ cr.id_usuario_visitante }}</div>
            </td>
            <td>
              {{ cr.fecha_visita }}
              <div class="subtexto">{{ String(cr.hora_visita || '').slice(0, 5) }}</div>
            </td>
            <td>{{ cr.numero_beneficiarios }}</td>
            <td>$ {{ Number(cr.monto).toFixed(2) }}</td>
            <td>
              <span class="badge-estado" :class="claseEstado(cr.estado)">{{ cr.estado }}</span>
            </td>
            <td v-if="es_institucion">
              <div v-if="cr.id_usuario_validador">{{ cr.id_usuario_validador }}</div>
              <div v-if="cr.fecha_hora_canje" class="subtexto">{{ String(cr.fecha_hora_canje).replace('T', ' ').slice(0, 16) }}</div>
              <span v-else class="subtexto">—</span>
            </td>
            <td v-if="es_visitante">
              <button
                v-if="cr.estado === 'emitido'"
                type="button"
                class="btn-danger-mini"
                @click="cancelar(cr.codigo)"
              >
                Cancelar
              </button>
              <span v-else class="subtexto">—</span>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Paginación -->
    <div class="row" style="justify-content: space-between; align-items: center; margin-top: 14px;">
      <span class="subtexto">Mostrando {{ items.length }} de {{ total }} · Página {{ page }} de {{ total_paginas }}</span>
      <div class="row" style="gap: 8px;">
        <button type="button" class="act" :disabled="page <= 1 || cargando" @click="page--; cargarCredenciales()">← Anterior</button>
        <button type="button" class="act" :disabled="page >= total_paginas || cargando" @click="page++; cargarCredenciales()">Siguiente →</button>
      </div>
    </div>
  </FrameShell>
</template>

<style scoped>
.filtros-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 14px;
}
@media (max-width: 760px) {
  .filtros-grid {
    grid-template-columns: 1fr;
  }
}
.panel-resultado {
  margin-top: 18px;
  padding: 16px;
  border-radius: 10px;
  background: #faf6f0;
  border: 1px solid #e7dac8;
}
.resumen-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 10px;
  margin-top: 12px;
  font-size: 13px;
}
@media (max-width: 760px) {
  .resumen-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
.promos-lista {
  display: flex;
  flex-direction: column;
  gap: 8px;
  margin-top: 8px;
}
.promo-card {
  background: #fff;
  border: 1px solid #e7dac8;
  border-radius: 8px;
  padding: 10px 12px;
  font-size: 13px;
}
.tabla-datos {
  width: 100%;
  border-collapse: collapse;
  font-size: 13px;
}
.tabla-datos th,
.tabla-datos td {
  padding: 12px 14px;
  border-bottom: 1px solid #efe7dc;
  text-align: left;
  vertical-align: middle;
}
.tabla-datos th {
  background: #faf6f0;
  color: #4A240A;
  font-weight: 700;
  white-space: nowrap;
}
.tabla-datos th.ordenable {
  cursor: pointer;
  user-select: none;
}
.celda-centro {
  text-align: center !important;
  padding: 26px !important;
  color: #8a6a52;
}
.subtexto {
  font-size: 12px;
  color: #8a6a52;
}
.codigo-badge {
  background: #eef4ff;
  color: #0B54B8;
  padding: 4px 10px;
  border-radius: 6px;
  font-weight: 700;
  font-size: 13px;
  letter-spacing: 0.4px;
}
.badge-estado {
  display: inline-block;
  padding: 3px 10px;
  border-radius: 999px;
  font-size: 11px;
  font-weight: 700;
  text-transform: uppercase;
}
.badge-emitido {
  background: #eef4ff;
  color: #0B54B8;
}
.badge-canjeado {
  background: #e6f6ec;
  color: #166534;
}
.badge-cancelado {
  background: #fdecec;
  color: #9e1c1c;
}
.badge-vencido {
  background: #f3f0ec;
  color: #6b4e3d;
}
.btn-danger-mini {
  background: #fff;
  border: 1px solid #C70D0E;
  color: #C70D0E;
  border-radius: 6px;
  padding: 4px 10px;
  font-size: 12px;
  font-weight: 600;
  cursor: pointer;
}
.btn-danger-mini:hover {
  background: #C70D0E;
  color: #fff;
}
.alerta_error {
  background: #fdecec;
  border: 1px solid #f5b5b5;
  color: #9e1c1c;
  padding: 10px 14px;
  border-radius: 8px;
  font-size: 13px;
  font-weight: 600;
  margin-bottom: 14px;
}
</style>
