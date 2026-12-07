<script setup>
import { computed, inject, onMounted, onUnmounted, reactive, ref, watch } from 'vue'
import QRCode from 'qrcode'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import TablePagination from '../components/TablePagination.vue'
import { useDataTable } from '../composables/useDataTable.js'
import {
  cancelarCredencial,
  canjearCredencial,
  cotizarCredencial,
  createCredencial,
  getCredenciales,
  getExperienciasPorHito,
  getHitosReservables,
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

// Catálogos y cotización dinámica (solo para visitante)
const hitos = ref([])
const filtro_estado = ref('')
const filtro_municipio = ref('')
const experiencias_hito = ref([])
const cotizacion = ref(null)
const cotizando = ref(false)
const err_cotizacion = ref('')

function pad2(n) {
  return String(n).padStart(2, '0')
}

function getLocalDateString(d = new Date()) {
  return `${d.getFullYear()}-${pad2(d.getMonth() + 1)}-${pad2(d.getDate())}`
}

function getLocalTimeString(d = new Date()) {
  return `${pad2(d.getHours())}:${pad2(d.getMinutes())}`
}

function getLocalDateTimeString(d = new Date()) {
  return `${getLocalDateString(d)}T${pad2(d.getHours())}:${pad2(d.getMinutes())}:${pad2(d.getSeconds())}`
}

// Formulario adquirir pase (solo visitante)
const hoy = getLocalDateString()
const form_emitir = reactive({
  id_hito: '',
  id_expprom: '',
  fecha_visita: hoy,
  hora_visita: getLocalTimeString(),
  numero_beneficiarios: 1,
})
const emitiendo = ref(false)

const estados_disponibles = computed(() => {
  const set = new Set(hitos.value.map((h) => h.nombre_estado).filter(Boolean))
  return Array.from(set).sort((a, b) => a.localeCompare(b, 'es'))
})

const municipios_disponibles = computed(() => {
  const base = filtro_estado.value
    ? hitos.value.filter((h) => h.nombre_estado === filtro_estado.value)
    : hitos.value
  const set = new Set(base.map((h) => h.nombre_municipio).filter(Boolean))
  return Array.from(set).sort((a, b) => a.localeCompare(b, 'es'))
})

const hitos_filtrados = computed(() =>
  hitos.value.filter((h) => {
    if (filtro_estado.value && h.nombre_estado !== filtro_estado.value) return false
    if (filtro_municipio.value && h.nombre_municipio !== filtro_municipio.value) return false
    return true
  })
)

const hito_seleccionado = computed(() =>
  hitos_filtrados.value.find((h) => Number(h.id_hito) === Number(form_emitir.id_hito)) || null
)

const validadores_autorizados = computed(() => cotizacion.value?.validadores_autorizados || [])

// Panel de verificación y canje (solo guía y comercio)
const codigo_verificar = ref('')
const fecha_hora_verificar = ref('')
const verificando = ref(false)
const canjeando = ref(false)
const resultado_verificacion = ref(null)

// Tabla paginada, buscable y ordenable
const filtros = reactive({
  estado: '',
})
const items = ref([])
const cargando = ref(false)

const credenciales_filtradas = computed(() => {
  if (!filtros.estado) return items.value
  return items.value.filter((cr) => cr.estado === filtros.estado)
})

const tabla_cred = useDataTable(credenciales_filtradas, {
  searchFields: [
    'codigo',
    'nombre_hito',
    'ubicacion_hito',
    'nombre_visitante',
    'id_usuario_visitante',
    'validado_por_nombre',
    'estado',
  ],
  sortAccessors: {
    codigo: (r) => r.codigo,
    nombre_hito: (r) => r.nombre_hito,
    nombre_visitante: (r) => r.nombre_visitante || r.id_usuario_visitante,
    fecha_visita: (r) => `${r.fecha_visita || ''}T${String(r.hora_visita || '00:00').slice(0, 5)}`,
    numero_beneficiarios: (r) => Number(r.numero_beneficiarios ?? 0),
    monto: (r) => Number(r.monto ?? 0),
    estado: (r) => r.estado,
  },
  initialSortKey: 'fecha_visita',
  initialSortDir: 'desc',
  initialPageSize: 5,
})

watch(
  () => filtros.estado,
  () => {
    tabla_cred.page.value = 1
  }
)

const ok_msg = ref('')
const err_msg = ref('')
const ultimo_pase_creado = ref(null)

// Modal de Pase Digital con QR
const modal_qr_abierto = ref(false)
const credencial_qr = ref(null)
const qr_data_url = ref('')
const copiado_ok = ref(false)

async function abrirModalQr(cr) {
  if (!cr) return
  credencial_qr.value = cr
  copiado_ok.value = false
  qr_data_url.value = ''
  modal_qr_abierto.value = true

  const nombreVisitante =
    cr.nombre_visitante ||
    [sesion?.value?.perfil?.nombre, sesion?.value?.perfil?.apellido].filter(Boolean).join(' ') ||
    cr.id_usuario_visitante ||
    sesion?.value?.id_usuario ||
    ''

  const nombreHito =
    cr.nombre_hito ||
    hitos.value.find((h) => Number(h.id_hito) === Number(cr.id_hito))?.nombre ||
    `Hito #${cr.id_hito}`

  const horaCorta = String(cr.hora_visita || '').slice(0, 5)
  const montoFmt = Number(cr.monto || 0).toFixed(2)

  const textoQr = [
    'Plataforma: Rutas Venezuela',
    `Código: ${cr.codigo}`,
    `Visitante: ${nombreVisitante}`,
    `Hito: ${nombreHito}`,
    `Fecha y hora: ${cr.fecha_visita} ${horaCorta}`,
    `Beneficiarios: ${cr.numero_beneficiarios}`,
    `Monto: $${montoFmt}`,
    `Estado: ${cr.estado}`,
  ].join('\n')

  try {
    qr_data_url.value = await QRCode.toDataURL(textoQr, {
      width: 260,
      margin: 2,
      errorCorrectionLevel: 'M',
      color: { dark: '#1a1a1a', light: '#ffffff' },
    })
  } catch {
    qr_data_url.value = ''
  }
}

function cerrarModalQr() {
  modal_qr_abierto.value = false
  copiado_ok.value = false
}

function descargarQrPng() {
  if (!qr_data_url.value || !credencial_qr.value) return
  const enlace = document.createElement('a')
  enlace.href = qr_data_url.value
  enlace.download = `pase-${credencial_qr.value.codigo}.png`
  document.body.appendChild(enlace)
  enlace.click()
  document.body.removeChild(enlace)
}

async function copiarCodigoQr() {
  if (!credencial_qr.value?.codigo) return
  try {
    await navigator.clipboard.writeText(credencial_qr.value.codigo)
    copiado_ok.value = true
    setTimeout(() => {
      copiado_ok.value = false
    }, 2000)
  } catch {
    copiado_ok.value = false
  }
}

function manejarTeclaEscape(ev) {
  if (ev.key === 'Escape' && modal_qr_abierto.value) {
    cerrarModalQr()
  }
}

async function cargarCredenciales() {
  cargando.value = true
  err_msg.value = ''
  try {
    const resp = await getCredenciales({
      page: 1,
      page_size: 50,
    })
    items.value = resp.items || []
  } catch (err) {
    err_msg.value = err.message || 'No se pudieron cargar las credenciales.'
  } finally {
    cargando.value = false
  }
}

async function cargarHitos() {
  if (!es_visitante.value) return
  try {
    const resp = await getHitosReservables()
    hitos.value = resp.items || []

    if (hitos.value.length > 0 && !form_emitir.id_hito) {
      form_emitir.id_hito = hitos.value[0].id_hito
      await actualizarExperienciasDeHito()
    }
  } catch {
    // Sin bloqueo
  }
}

async function alCambiarEstado() {
  filtro_municipio.value = ''
  await sincronizarHitoConFiltros()
}

async function alCambiarMunicipio() {
  await sincronizarHitoConFiltros()
}

async function sincronizarHitoConFiltros() {
  const lista = hitos_filtrados.value
  if (lista.length === 0) {
    form_emitir.id_hito = ''
    experiencias_hito.value = []
    form_emitir.id_expprom = ''
    cotizacion.value = null
    return
  }
  const sigueEnLista = lista.some((h) => Number(h.id_hito) === Number(form_emitir.id_hito))
  if (!sigueEnLista) {
    form_emitir.id_hito = lista[0].id_hito
    await actualizarExperienciasDeHito()
  }
}

const hora_min_hito = computed(() =>
  hito_seleccionado.value?.hora_apertura ? String(hito_seleccionado.value.hora_apertura).slice(0, 5) : ''
)
const hora_max_hito = computed(() =>
  hito_seleccionado.value?.hora_cierre ? String(hito_seleccionado.value.hora_cierre).slice(0, 5) : ''
)

function ajustarHoraAlHito() {
  const ap = hora_min_hito.value
  const ci = hora_max_hito.value
  if (!ap || !ci) return
  const actual = (form_emitir.hora_visita || '').slice(0, 5)
  if (!actual || actual < ap || actual >= ci) {
    const horaPc = getLocalTimeString()
    form_emitir.hora_visita = horaPc >= ap && horaPc < ci ? horaPc : ap
  }
}

async function actualizarExperienciasDeHito() {
  ajustarHoraAlHito()
  if (!es_visitante.value || !form_emitir.id_hito) {
    experiencias_hito.value = []
    form_emitir.id_expprom = ''
    return
  }
  try {
    const resp = await getExperienciasPorHito(Number(form_emitir.id_hito))
    experiencias_hito.value = resp.items || []
    if (hito_seleccionado.value?.solo_con_experiencia && experiencias_hito.value.length > 0) {
      form_emitir.id_expprom = experiencias_hito.value[0].id_expprom
    } else {
      form_emitir.id_expprom = ''
    }
    await actualizarCotizacion()
  } catch {
    experiencias_hito.value = []
    form_emitir.id_expprom = ''
  }
}

async function actualizarCotizacion() {
  if (!es_visitante.value) return
  err_cotizacion.value = ''
  if (
    !form_emitir.id_hito ||
    !form_emitir.numero_beneficiarios ||
    Number(form_emitir.numero_beneficiarios) < 1
  ) {
    cotizacion.value = null
    return
  }

  cotizando.value = true
  try {
    const params = {
      id_hito: Number(form_emitir.id_hito),
      cantidad_beneficiarios: Number(form_emitir.numero_beneficiarios),
    }
    if (form_emitir.id_expprom) {
      params.id_expprom = Number(form_emitir.id_expprom)
    }
    cotizacion.value = await cotizarCredencial(params)
  } catch (err) {
    cotizacion.value = null
    err_cotizacion.value = err.message || 'No se pudo calcular el total.'
  } finally {
    cotizando.value = false
  }
}

watch(
  () => [form_emitir.id_expprom, form_emitir.numero_beneficiarios],
  () => {
    actualizarCotizacion()
  }
)

function limpiarFiltrosTabla() {
  filtros.estado = ''
  tabla_cred.searchQuery.value = ''
  tabla_cred.page.value = 1
}

// Acciones de visitante
async function emitirNuevaCredencial() {
  ok_msg.value = ''
  err_msg.value = ''

  if (hora_min_hito.value && hora_max_hito.value) {
    const hSel = (form_emitir.hora_visita || '').slice(0, 5)
    if (hSel < hora_min_hito.value || hSel >= hora_max_hito.value) {
      err_msg.value = `La hora de visita debe estar dentro del horario operativo del sitio (${hora_min_hito.value} a ${hora_max_hito.value}).`
      return
    }
  }

  emitiendo.value = true
  try {
    const payload = {
      id_hito: Number(form_emitir.id_hito),
      fecha_visita: form_emitir.fecha_visita,
      hora_visita: form_emitir.hora_visita,
      numero_beneficiarios: Number(form_emitir.numero_beneficiarios),
    }
    if (form_emitir.id_expprom) {
      payload.id_expprom = Number(form_emitir.id_expprom)
    }
    const resp = await createCredencial(payload)
    const codigoGenerado = resp.codigo || resp.credencial?.codigo || ''
    ultimo_pase_creado.value = {
      ...(resp.credencial || {}),
      codigo: codigoGenerado,
      nombre_hito: hito_seleccionado.value?.nombre || '',
    }
    ok_msg.value = `Pase adquirido con éxito. Tu código de acceso es: ${codigoGenerado}`
    tabla_cred.page.value = 1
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
async function verificarDesdeTabla(codigo) {
  codigo_verificar.value = codigo
  fecha_hora_verificar.value = ''
  window.scrollTo({ top: 0, behavior: 'smooth' })
  await ejecutarVerificacion()
}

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
    const fh = fecha_hora_verificar.value
      ? `${fecha_hora_verificar.value}:00`
      : getLocalDateTimeString()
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
    const fh = fecha_hora_verificar.value
      ? `${fecha_hora_verificar.value}:00`
      : getLocalDateTimeString()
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
  window.addEventListener('keydown', manejarTeclaEscape)
  await Promise.all([cargarHitos(), cargarCredenciales()])
})

onUnmounted(() => {
  window.removeEventListener('keydown', manejarTeclaEscape)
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
    <div v-if="ok_msg" class="ban" style="margin-bottom: 14px; display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap;">
      <span>{{ ok_msg }}</span>
      <button
        v-if="es_visitante && ultimo_pase_creado"
        type="button"
        class="btn r"
        style="padding: 6px 14px; font-size: 12px;"
        @click="abrirModalQr(ultimo_pase_creado)"
      >
        Ver código QR
      </button>
    </div>
    <div v-if="err_msg" class="alerta_error">{{ err_msg }}</div>

    <!-- PANEL EXCLUSIVO VISITANTE: ADQUIRIR PASE DIGITAL -->
    <form v-if="es_visitante" class="c" style="padding: 22px; margin-bottom: 20px;" @submit.prevent="emitirNuevaCredencial">
      <h3 style="margin: 0 0 14px;">Adquirir Pase Digital</h3>
      <div class="f">
        <div>
          <label>Estado</label>
          <select v-model="filtro_estado" @change="alCambiarEstado">
            <option value="">Todos los estados</option>
            <option v-for="est in estados_disponibles" :key="est" :value="est">{{ est }}</option>
          </select>
        </div>
        <div>
          <label>Municipio</label>
          <select v-model="filtro_municipio" @change="alCambiarMunicipio">
            <option value="">Todos los municipios</option>
            <option v-for="mun in municipios_disponibles" :key="mun" :value="mun">{{ mun }}</option>
          </select>
        </div>

        <div class="s2">
          <label>Hito turístico * ({{ hitos_filtrados.length }} disponibles)</label>
          <select v-if="hitos_filtrados.length > 0" v-model="form_emitir.id_hito" required @change="actualizarExperienciasDeHito">
            <option v-for="h in hitos_filtrados" :key="h.id_hito" :value="h.id_hito">
              {{ h.nombre }} ·
              {{
                h.solo_con_experiencia
                  ? 'Experiencia promocional'
                  : `Recinto pagado (${String(h.hora_apertura || '').slice(0, 5)} - ${String(h.hora_cierre || '').slice(0, 5)})`
              }}
            </option>
          </select>
          <p v-else class="subtexto" style="color: #9e1c1c; margin-top: 6px;">
            No hay hitos reservables disponibles para la zona seleccionada.
          </p>
          <p v-if="hito_seleccionado && !hito_seleccionado.libre_acceso" class="subtexto">
            {{ hito_seleccionado.nombre_municipio }}, {{ hito_seleccionado.nombre_estado }} · Horario operativo: {{ String(hito_seleccionado.hora_apertura).slice(0, 5) }} a {{ String(hito_seleccionado.hora_cierre).slice(0, 5) }}.
          </p>
        </div>

        <div v-if="experiencias_hito.length > 0" class="s2">
          <label>{{ hito_seleccionado?.solo_con_experiencia ? 'Experiencia promocional *' : 'Experiencia promocional disponible' }}</label>
          <select v-model="form_emitir.id_expprom" :required="Boolean(hito_seleccionado?.solo_con_experiencia)">
            <option v-if="!hito_seleccionado?.solo_con_experiencia" value="">Entrada estándar / Sin promoción</option>
            <option v-for="exp in experiencias_hito" :key="exp.id_expprom" :value="exp.id_expprom">
              {{ exp.titulo }} — $ {{ Number(exp.precio_neto).toFixed(2) }} ({{ Number(exp.porcentaje_descuento).toFixed(0) }}% desc. · {{ exp.cupos_disponibles_hoy }} cupos hoy)
            </option>
          </select>
        </div>

        <div v-if="hito_seleccionado" class="s2 caja-validadores">
          <div class="eb">
            VALIDADORES AUTORIZADOS PARA ESTE PASE · {{ hito_seleccionado.nombre_municipio }}, {{ hito_seleccionado.nombre_estado }}
          </div>
          <div v-if="validadores_autorizados.length > 0" class="chips-validadores">
            <span
              v-for="v in validadores_autorizados"
              :key="v.id_usuario"
              class="chip-validador"
              :class="v.tipo === 'guia' ? 'chip-guia' : 'chip-comercio'"
            >
              <strong>{{ v.tipo === 'guia' ? 'Guía' : 'Comercio' }}:</strong> {{ v.nombre_visible }}
            </span>
          </div>
          <p v-else class="subtexto" style="margin: 6px 0 0; color: #8a6a52;">
            No hay guías ni comercios autorizados registrados en esta localidad para este hito.
          </p>
        </div>

        <div>
          <label>Fecha de visita *</label>
          <input v-model="form_emitir.fecha_visita" type="date" :min="hoy" required />
        </div>
        <div>
          <label>Hora de visita *</label>
          <input
            v-model="form_emitir.hora_visita"
            type="time"
            :min="hora_min_hito || undefined"
            :max="hora_max_hito || undefined"
            required
          />
          <p v-if="hora_min_hito && hora_max_hito" class="subtexto" style="margin: 4px 0 0;">
            Horario permitido para este sitio: {{ hora_min_hito }} - {{ hora_max_hito }}
          </p>
        </div>
        <div>
          <label>Número de beneficiarios *</label>
          <input v-model="form_emitir.numero_beneficiarios" type="number" min="1" required />
        </div>

        <!-- Resumen de cotización de solo lectura -->
        <div class="caja-cotizacion">
          <div class="eb">RESUMEN DE PAGO</div>
          <div v-if="cotizando" class="subtexto">Calculando total...</div>
          <div v-else-if="err_cotizacion" class="subtexto" style="color: #9e1c1c;">{{ err_cotizacion }}</div>
          <template v-else-if="cotizacion">
            <div class="total-pagar">Total a pagar: $ {{ Number(cotizacion.monto_total).toFixed(2) }}</div>
            <div class="subtexto">{{ cotizacion.concepto }}</div>
          </template>
        </div>
      </div>
      <div class="row end" style="margin-top: 16px;">
        <button type="submit" class="btn r" :disabled="emitiendo">
          {{ emitiendo ? 'Reservando...' : 'Reservar Entrada' }}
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
        <div
          v-if="resultado_verificacion.estado_actual === 'canjeado' && resultado_verificacion.validado_por_nombre"
          class="aviso-ya-validado"
        >
          Este pase ya fue validado por
          <strong>
            {{ resultado_verificacion.validado_por_rol === 'guia' ? 'Guía' : 'Comercio' }}:
            {{ resultado_verificacion.validado_por_nombre }}
          </strong>
          <span v-if="resultado_verificacion.fecha_hora_canje">
            ({{ String(resultado_verificacion.fecha_hora_canje).replace('T', ' ').slice(0, 16) }})
          </span>
        </div>

        <div class="row" style="justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 10px;">
          <div class="row" style="gap: 10px; align-items: center;">
            <span class="badge-estado" :class="resultado_verificacion.es_valida ? 'badge-canjeado' : 'badge-cancelado'">
              {{ resultado_verificacion.es_valida ? 'VÁLIDA' : 'NO VÁLIDA' }}
            </span>
            <strong>{{ resultado_verificacion.motivo }}</strong>
          </div>

          <button
            v-if="resultado_verificacion.estado_actual !== 'canjeado'"
            type="button"
            class="btn r"
            :disabled="!resultado_verificacion.es_valida || canjeando"
            @click="ejecutarCanje"
          >
            {{ canjeando ? 'Canjeando...' : 'Canjear Credencial' }}
          </button>
        </div>

        <div v-if="resultado_verificacion.fecha_hora_evaluada" class="subtexto" style="margin-top: 8px;">
          Evaluado con hora del sistema: <strong>{{ String(resultado_verificacion.fecha_hora_evaluada).slice(0, 16) }}</strong>
          <span v-if="resultado_verificacion.libre_acceso_hito === false && resultado_verificacion.hora_apertura_hito">
            · Horario operativo del hito: <strong>{{ String(resultado_verificacion.hora_apertura_hito).slice(0, 5) }} - {{ String(resultado_verificacion.hora_cierre_hito).slice(0, 5) }}</strong>
          </span>
          <span v-else-if="resultado_verificacion.libre_acceso_hito === true">
            · Hito de libre acceso
          </span>
        </div>

        <div v-if="resultado_verificacion.id_hito" class="resumen-grid">
          <div class="resumen-item">
            <span class="subtexto">Código del pase</span>
            <strong>{{ resultado_verificacion.codigo }}</strong>
          </div>
          <div class="resumen-item">
            <span class="subtexto">Estado</span>
            <strong style="text-transform: capitalize;">{{ resultado_verificacion.estado || resultado_verificacion.estado_actual }}</strong>
          </div>
          <div class="resumen-item">
            <span class="subtexto">Hito y ubicación</span>
            <strong>{{ resultado_verificacion.nombre_hito }}</strong>
            <span v-if="resultado_verificacion.ubicacion_hito" class="subtexto">{{ resultado_verificacion.ubicacion_hito }}</span>
          </div>
          <div class="resumen-item">
            <span class="subtexto">Visitante</span>
            <strong>{{ resultado_verificacion.nombre_visitante || resultado_verificacion.id_visitante }}</strong>
            <span class="subtexto">{{ resultado_verificacion.id_visitante || resultado_verificacion.id_usuario_visitante }}</span>
          </div>
          <div class="resumen-item">
            <span class="subtexto">Fecha y hora programada</span>
            <strong>{{ resultado_verificacion.fecha_visita }} · {{ String(resultado_verificacion.hora_visita || '').slice(0, 5) }}</strong>
          </div>
          <div class="resumen-item">
            <span class="subtexto">Beneficiarios</span>
            <strong>{{ resultado_verificacion.cantidad_beneficiarios ?? resultado_verificacion.numero_beneficiarios }}</strong>
          </div>
          <div class="resumen-item">
            <span class="subtexto">Monto abonado</span>
            <strong>$ {{ Number(resultado_verificacion.monto || 0).toFixed(2) }}</strong>
          </div>
        </div>

        <div v-if="resultado_verificacion.id_hito" style="margin-top: 14px;">
          <div class="eb">EXPERIENCIA CONTRATADA</div>
          <div v-if="resultado_verificacion.experiencia_contratada" class="promo-card" style="margin-top: 8px;">
            <strong>{{ resultado_verificacion.experiencia_contratada.titulo }}</strong>
            <div class="subtexto" style="margin-top: 4px;">
              Comercio: <strong>{{ resultado_verificacion.experiencia_contratada.comercio }}</strong> ·
              Guía: <strong>{{ resultado_verificacion.experiencia_contratada.guia }}</strong>
            </div>
            <div class="subtexto" style="margin-top: 4px;">
              Precio neto: <strong>$ {{ Number(resultado_verificacion.experiencia_contratada.precio_neto).toFixed(2) }}</strong>
              ({{ Number(resultado_verificacion.experiencia_contratada.porcentaje_descuento).toFixed(0) }}% desc.)
              <span v-if="resultado_verificacion.experiencia_contratada.codigo_promocional">
                · Código: <strong>{{ resultado_verificacion.experiencia_contratada.codigo_promocional }}</strong>
              </span>
            </div>
          </div>
          <div v-else class="promo-card" style="margin-top: 8px; color: #6b4e3d;">
            Entrada estándar · Sin experiencia promocional
          </div>
        </div>
      </div>
    </div>

    <!-- FILTROS DE TABLA -->
    <div class="c" style="padding: 16px; margin-bottom: 16px;">
      <div class="filtros-grid">
        <div>
          <label>Búsqueda rápida</label>
          <SelectorLista v-model="tabla_cred.searchQuery.value" :opciones="tabla_cred.searchOptions.value" placeholder="Elegir de la lista: código, hito, ubicación, visitante o validador" />
        </div>
        <div>
          <label>Estado</label>
          <select v-model="filtros.estado">
            <option value="">Todos</option>
            <option value="emitido">Emitido</option>
            <option value="canjeado">Canjeado</option>
            <option value="cancelado">Cancelado</option>
            <option value="vencido">Vencido</option>
          </select>
        </div>
        <div style="display: flex; align-items: flex-end; gap: 8px;">
          <button type="button" class="act" @click="limpiarFiltrosTabla">Limpiar</button>
          <button type="button" class="act" :disabled="cargando" @click="cargarCredenciales">
            {{ cargando ? 'Actualizando...' : 'Actualizar' }}
          </button>
        </div>
      </div>
    </div>

    <!-- TABLA DE CREDENCIALES -->
    <div class="c" style="padding: 0; overflow-x: auto;">
      <table class="tabla-datos">
        <thead>
          <tr>
            <th class="ordenable" @click="tabla_cred.toggleSort('codigo')">
              Código <span class="sort-ind">{{ tabla_cred.sortIndicator('codigo') }}</span>
            </th>
            <th class="ordenable" @click="tabla_cred.toggleSort('nombre_hito')">
              Hito <span class="sort-ind">{{ tabla_cred.sortIndicator('nombre_hito') }}</span>
            </th>
            <th v-if="!es_visitante" class="ordenable" @click="tabla_cred.toggleSort('nombre_visitante')">
              Visitante <span class="sort-ind">{{ tabla_cred.sortIndicator('nombre_visitante') }}</span>
            </th>
            <th class="ordenable" @click="tabla_cred.toggleSort('fecha_visita')">
              Fecha / Hora <span class="sort-ind">{{ tabla_cred.sortIndicator('fecha_visita') }}</span>
            </th>
            <th class="ordenable" @click="tabla_cred.toggleSort('numero_beneficiarios')">
              Beneficiarios <span class="sort-ind">{{ tabla_cred.sortIndicator('numero_beneficiarios') }}</span>
            </th>
            <th class="ordenable" @click="tabla_cred.toggleSort('monto')">
              Monto <span class="sort-ind">{{ tabla_cred.sortIndicator('monto') }}</span>
            </th>
            <th class="ordenable" @click="tabla_cred.toggleSort('estado')">
              Estado <span class="sort-ind">{{ tabla_cred.sortIndicator('estado') }}</span>
            </th>
            <th v-if="es_validador || es_institucion">Validado por</th>
            <th v-if="es_visitante || es_validador">Acción</th>
          </tr>
        </thead>
        <tbody>
          <tr v-if="cargando">
            <td :colspan="es_validador ? 9 : 8" class="celda-centro">Cargando credenciales...</td>
          </tr>
          <tr v-else-if="tabla_cred.paginatedRows.value.length === 0">
            <td :colspan="es_validador ? 9 : 8" class="celda-centro">No hay credenciales para mostrar.</td>
          </tr>
          <tr v-for="cr in tabla_cred.paginatedRows.value" :key="cr.codigo">
            <td>
              <button
                v-if="es_visitante"
                type="button"
                class="codigo-badge codigo-clickeable"
                title="Ver pase QR"
                @click="abrirModalQr(cr)"
              >
                <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                  <rect x="3" y="3" width="7" height="7" />
                  <rect x="14" y="3" width="7" height="7" />
                  <rect x="3" y="14" width="7" height="7" />
                  <path d="M14 14h3v3h-3zM20 14v3h-1M14 20h3M20 20h1" />
                </svg>
                <span>{{ cr.codigo }}</span>
              </button>
              <code v-else class="codigo-badge">{{ cr.codigo }}</code>
            </td>
            <td>
              <strong>{{ cr.nombre_hito }}</strong>
              <div v-if="cr.ubicacion_hito" class="subtexto">{{ cr.ubicacion_hito }}</div>
            </td>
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
            <td v-if="es_validador || es_institucion">
              <template v-if="cr.estado === 'canjeado' && cr.validado_por_nombre">
                <span
                  class="chip-validador"
                  :class="cr.validado_por_rol === 'guia' ? 'chip-guia' : 'chip-comercio'"
                  style="display: inline-block; padding: 3px 9px; font-size: 11px;"
                >
                  {{ cr.validado_por_rol === 'guia' ? 'Guía' : 'Comercio' }} · {{ cr.validado_por_nombre }}
                </span>
                <div v-if="cr.fecha_hora_canje" class="subtexto" style="margin-top: 3px;">
                  {{ String(cr.fecha_hora_canje).replace('T', ' ').slice(0, 16) }}
                </div>
              </template>
              <span v-else-if="cr.estado === 'emitido'" class="subtexto">Pendiente</span>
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
            <td v-if="es_validador">
              <button
                v-if="cr.estado === 'emitido'"
                type="button"
                class="act"
                style="padding: 4px 10px; font-size: 12px;"
                @click="verificarDesdeTabla(cr.codigo)"
              >
                Verificar
              </button>
              <span v-else class="subtexto">—</span>
            </td>
          </tr>
        </tbody>
      </table>
      <TablePagination
        :page="tabla_cred.page.value"
        :page-size="tabla_cred.pageSize.value"
        :total-items="tabla_cred.totalItems.value"
        :total-pages="tabla_cred.totalPages.value"
        :start-item="tabla_cred.startItem.value"
        :end-item="tabla_cred.endItem.value"
        @update:page="(p) => (tabla_cred.page.value = p)"
        @update:page-size="(s) => (tabla_cred.pageSize.value = s)"
      />
    </div>

    <!-- Modal de Pase Digital con Código QR -->
    <div v-if="modal_qr_abierto && credencial_qr" class="qr-overlay" @click.self="cerrarModalQr">
      <div class="qr-modal" role="dialog" aria-modal="true" aria-label="Pase Digital Rutas Venezuela">
        <div class="qr-header">
          <div>
            <div class="eb" style="color: #fff; opacity: 0.9;">PASE DIGITAL · RUTAS VENEZUELA</div>
            <div class="qr-codigo-titulo">{{ credencial_qr.codigo }}</div>
          </div>
          <span class="badge-estado" :class="claseEstado(credencial_qr.estado)">
            {{ credencial_qr.estado }}
          </span>
        </div>

        <div class="qr-body">
          <div
            v-if="credencial_qr.estado === 'cancelado' || credencial_qr.estado === 'vencido'"
            class="qr-aviso-inactivo"
          >
            Este pase se encuentra en estado <strong>{{ credencial_qr.estado }}</strong> y no es válido para canje.
          </div>

          <div class="qr-img-wrap">
            <img
              v-if="qr_data_url"
              :src="qr_data_url"
              :alt="`Código QR del pase ${credencial_qr.codigo}`"
              class="qr-img"
            />
            <div v-else class="subtexto">Generando código QR...</div>
          </div>

          <div class="qr-ficha">
            <div class="qr-fila">
              <span class="subtexto">Hito</span>
              <strong>{{ credencial_qr.nombre_hito || hitos.find((h) => Number(h.id_hito) === Number(credencial_qr.id_hito))?.nombre || `Hito #${credencial_qr.id_hito}` }}</strong>
            </div>
            <div class="qr-fila">
              <span class="subtexto">Fecha y hora</span>
              <strong>{{ credencial_qr.fecha_visita }} · {{ String(credencial_qr.hora_visita || '').slice(0, 5) }}</strong>
            </div>
            <div class="qr-fila">
              <span class="subtexto">Beneficiarios</span>
              <strong>{{ credencial_qr.numero_beneficiarios }}</strong>
            </div>
            <div class="qr-fila">
              <span class="subtexto">Monto</span>
              <strong>$ {{ Number(credencial_qr.monto || 0).toFixed(2) }}</strong>
            </div>
            <div class="qr-fila">
              <span class="subtexto">Estado</span>
              <strong style="text-transform: capitalize;">{{ credencial_qr.estado }}</strong>
            </div>
          </div>
        </div>

        <div class="qr-footer">
          <button type="button" class="btn r" :disabled="!qr_data_url" @click="descargarQrPng">
            Descargar QR (PNG)
          </button>
          <button type="button" class="act" @click="copiarCodigoQr">
            {{ copiado_ok ? '¡Código copiado!' : 'Copiar código' }}
          </button>
          <button type="button" class="act" @click="cerrarModalQr">
            Cerrar
          </button>
        </div>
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
  grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
  gap: 10px;
  margin-top: 12px;
  font-size: 13px;
}
.resumen-item {
  background: #fff;
  border: 1px solid #efe7dc;
  border-radius: 8px;
  padding: 8px 10px;
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
  overflow-wrap: anywhere;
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
.caja-cotizacion {
  background: #faf6f0;
  border: 1px solid #e7dac8;
  border-radius: 10px;
  padding: 12px 14px;
  display: flex;
  flex-direction: column;
  justify-content: center;
}
.total-pagar {
  font-size: 20px;
  font-weight: 800;
  color: #0B54B8;
  margin: 4px 0 2px;
}
.caja-validadores {
  background: #faf6f0;
  border: 1px solid #e7dac8;
  border-radius: 10px;
  padding: 12px 14px;
}
.chips-validadores {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-top: 8px;
}
.chip-validador {
  padding: 5px 12px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 600;
}
.chip-comercio {
  background: #fff3d6;
  color: #7A4A00;
  border: 1px solid #f0d08a;
}
.chip-guia {
  background: #fdecec;
  color: #9e1c1c;
  border: 1px solid #f5b5b5;
}
.codigo-clickeable {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  border: 1px solid #c9ddff;
  cursor: pointer;
  font-family: monospace;
  text-decoration: underline;
  text-underline-offset: 2px;
  transition: background-color 0.15s ease, transform 0.1s ease;
}
.codigo-clickeable:hover {
  background: #dce9ff;
}
.qr-overlay {
  position: fixed;
  inset: 0;
  background: rgba(26, 18, 12, 0.58);
  display: grid;
  place-items: center;
  padding: 16px;
  z-index: 1000;
}
.qr-modal {
  width: 100%;
  max-width: 420px;
  background: #fff;
  border-radius: 16px;
  overflow: hidden;
  box-shadow: 0 20px 50px rgba(0, 0, 0, 0.28);
}
.qr-header {
  background: #0B54B8;
  color: #fff;
  padding: 18px 20px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 12px;
}
.qr-codigo-titulo {
  font-family: monospace;
  font-size: 22px;
  font-weight: 800;
  letter-spacing: 0.6px;
  margin-top: 2px;
}
.qr-body {
  padding: 20px;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 14px;
}
.qr-aviso-inactivo {
  width: 100%;
  background: #fdecec;
  border: 1px solid #f5b5b5;
  color: #9e1c1c;
  padding: 8px 12px;
  border-radius: 8px;
  font-size: 12px;
  text-align: center;
}
.qr-img-wrap {
  background: #fff;
  border: 2px dashed #e2d4c2;
  border-radius: 12px;
  padding: 12px;
  display: grid;
  place-items: center;
}
.qr-img {
  width: 220px;
  height: 220px;
  display: block;
}
.qr-ficha {
  width: 100%;
  background: #faf6f0;
  border: 1px solid #efe7dc;
  border-radius: 10px;
  padding: 12px 14px;
  display: flex;
  flex-direction: column;
  gap: 8px;
  font-size: 13px;
}
.qr-fila {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 12px;
}
.qr-footer {
  padding: 14px 20px 18px;
  border-top: 1px solid #efe7dc;
  display: flex;
  justify-content: flex-end;
  flex-wrap: wrap;
  gap: 8px;
}
.aviso-ya-validado {
  background: #e6f6ec;
  border: 1px solid #b6e3c6;
  color: #166534;
  padding: 9px 12px;
  border-radius: 8px;
  font-size: 13px;
  margin-bottom: 12px;
}
</style>
