<script setup>
import { computed, inject, onMounted, reactive, ref, watch } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import TablePagination from '../components/TablePagination.vue'
import { useDataTable } from '../composables/useDataTable.js'
import {
  createExperiencia,
  deleteExperiencia,
  getCatalogos,
  getComerciosRuta,
  getExperiencias,
  getOpcionesExperiencia,
  updateExperiencia,
} from '../services/api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
  guia_preseleccionado: { type: String, default: '' },
})

const emit = defineEmits(['navegar', 'cerrar_sesion', 'limpiar_guia_preseleccionado'])

const sesion = inject('sesion_usuario', ref(null))
const rol = computed(() => sesion?.value?.rol || '')
const id_usuario = computed(() => sesion?.value?.id_usuario || '')
const puede_gestionar = computed(() => rol.value === 'guia' || rol.value === 'comercio')

const tab_activa = ref('experiencias') // 'experiencias' | 'comercios'

// Opciones territoriales del formulario (solo guia y comercio)
const catalogos = reactive({
  zona_usuario: '',
  rutas: [],
  hitos: [],
  comercios: [],
  guias: [],
})

function opcionesUnicas(lista, getter) {
  const set = new Set()
  for (const item of lista) {
    const val = getter(item)
    if (val !== null && val !== undefined && String(val).trim() !== '') {
      set.add(String(val).trim())
    }
  }
  return Array.from(set).sort((a, b) => a.localeCompare(b, 'es'))
}

// Estado listado de experiencias
const filtros = reactive({
  estado: '',
  municipio: '',
  nombre_ruta: '',
  comercio: '',
  estado_vigencia: 'todas', // 'todas' | 'vigentes' | 'proximas' | 'vencidas'
})
const items = ref([])
const catalogo_estados = ref([])
const catalogo_municipios = ref([])
const catalogo_rutas = ref([])
const cargando = ref(false)
const error_msg = ref('')
const ok_msg = ref('')

function fechaHoyLocal() {
  const ahora = new Date()
  const y = ahora.getFullYear()
  const m = String(ahora.getMonth() + 1).padStart(2, '0')
  const d = String(ahora.getDate()).padStart(2, '0')
  return `${y}-${m}-${d}`
}

function estadoVigenciaDe(exp) {
  const hoy = fechaHoyLocal()
  const ini = String(exp.fecha_activacion || '').slice(0, 10)
  const fin = String(exp.fecha_vencimiento || '').slice(0, 10)
  if (fin && fin < hoy) return 'vencidas'
  if (ini && ini > hoy) return 'proximas'
  return 'vigentes'
}

// Catálogo completo en cascada para Experiencias (Estado -> Municipio -> Ruta -> Comercio)
const exp_estados_opts = computed(() =>
  [...catalogo_estados.value].sort((a, b) => a.localeCompare(b, 'es'))
)

const exp_municipios_opts = computed(() => {
  const base = filtros.estado
    ? catalogo_municipios.value.filter((m) => m.nombre_estado === filtros.estado)
    : catalogo_municipios.value
  return opcionesUnicas(base, (m) => m.nombre_municipio)
})

const exp_rutas_opts = computed(() => {
  const base = catalogo_rutas.value.filter((r) => {
    if (filtros.estado && r.estado !== filtros.estado) return false
    if (filtros.municipio && r.municipio !== filtros.municipio) return false
    return true
  })
  return opcionesUnicas(base, (r) => r.nombre_ruta)
})

const exp_comercios_opts = computed(() => {
  const base = items.value.filter((e) => {
    if (filtros.estado && e.nombre_estado_origen !== filtros.estado) return false
    if (filtros.municipio && e.nombre_municipio_origen !== filtros.municipio) return false
    if (filtros.nombre_ruta && e.nombre_ruta !== filtros.nombre_ruta) return false
    return true
  })
  return opcionesUnicas(base, (e) => e.razon_social_comercio)
})

watch(
  () => filtros.estado,
  () => {
    if (filtros.municipio && !exp_municipios_opts.value.includes(filtros.municipio)) {
      filtros.municipio = ''
    }
    if (filtros.nombre_ruta && !exp_rutas_opts.value.includes(filtros.nombre_ruta)) {
      filtros.nombre_ruta = ''
    }
    if (filtros.comercio && !exp_comercios_opts.value.includes(filtros.comercio)) {
      filtros.comercio = ''
    }
  }
)

watch(
  () => filtros.municipio,
  () => {
    if (filtros.nombre_ruta && !exp_rutas_opts.value.includes(filtros.nombre_ruta)) {
      filtros.nombre_ruta = ''
    }
    if (filtros.comercio && !exp_comercios_opts.value.includes(filtros.comercio)) {
      filtros.comercio = ''
    }
  }
)

watch(
  () => filtros.nombre_ruta,
  () => {
    if (filtros.comercio && !exp_comercios_opts.value.includes(filtros.comercio)) {
      filtros.comercio = ''
    }
  }
)

const experiencias_filtradas = computed(() =>
  items.value.filter((exp) => {
    if (filtros.estado && exp.nombre_estado_origen !== filtros.estado) return false
    if (filtros.municipio && exp.nombre_municipio_origen !== filtros.municipio) return false
    if (filtros.nombre_ruta && exp.nombre_ruta !== filtros.nombre_ruta) return false
    if (filtros.comercio && exp.razon_social_comercio !== filtros.comercio) return false
    if (filtros.estado_vigencia !== 'todas' && estadoVigenciaDe(exp) !== filtros.estado_vigencia) {
      return false
    }
    return true
  })
)

const tabla_exp = useDataTable(experiencias_filtradas, {
  searchFields: [
    'titulo',
    'descripcion',
    'razon_social_comercio',
    'categoria_comercial',
    'nombre_guia',
    'nombre_ruta',
    'nombre_estado_origen',
    'nombre_municipio_origen',
    'codigo_promocional',
  ],
  sortAccessors: {
    titulo: (r) => r.titulo,
    precio_total: (r) => Number(r.precio_total ?? 0),
    porcentaje_descuento: (r) => Number(r.porcentaje_descuento ?? 0),
    precio_neto: (r) => Number(r.precio_neto ?? 0),
    cupo_maximo: (r) => Number(r.cupo_maximo ?? 0),
    fecha_vencimiento: (r) => r.fecha_vencimiento,
  },
  initialSortKey: 'fecha_vencimiento',
  initialSortDir: 'asc',
  initialPageSize: 5,
})

watch(
  () => [filtros.estado, filtros.municipio, filtros.nombre_ruta, filtros.comercio, filtros.estado_vigencia],
  () => {
    tabla_exp.page.value = 1
  }
)

// Estado Comercios Aliados por Ruta
const filtros_com = reactive({
  estado: '',
  municipio: '',
  categoria_comercial: '',
  nombre_ruta: '',
})
const comercios_ruta = ref([])
const cargando_com = ref(false)
const error_com = ref('')

// Catálogo completo en cascada para Comercios Aliados (Estado -> Municipio -> Ruta)
const com_estados_opts = computed(() =>
  [...catalogo_estados.value].sort((a, b) => a.localeCompare(b, 'es'))
)

const com_municipios_opts = computed(() => {
  const base = filtros_com.estado
    ? catalogo_municipios.value.filter((m) => m.nombre_estado === filtros_com.estado)
    : catalogo_municipios.value
  return opcionesUnicas(base, (m) => m.nombre_municipio)
})

const com_categorias_opts = computed(() => {
  const base = comercios_ruta.value.filter((c) => {
    if (filtros_com.estado && c.nombre_estado_origen !== filtros_com.estado) return false
    if (filtros_com.municipio && c.nombre_municipio_origen !== filtros_com.municipio) return false
    return true
  })
  return opcionesUnicas(base, (c) => c.categoria_comercial)
})

const com_rutas_opts = computed(() => {
  const base = catalogo_rutas.value.filter((r) => {
    if (filtros_com.estado && r.estado !== filtros_com.estado) return false
    if (filtros_com.municipio && r.municipio !== filtros_com.municipio) return false
    return true
  })
  return opcionesUnicas(base, (r) => r.nombre_ruta)
})

watch(
  () => filtros_com.estado,
  () => {
    if (filtros_com.municipio && !com_municipios_opts.value.includes(filtros_com.municipio)) {
      filtros_com.municipio = ''
    }
    if (filtros_com.categoria_comercial && !com_categorias_opts.value.includes(filtros_com.categoria_comercial)) {
      filtros_com.categoria_comercial = ''
    }
    if (filtros_com.nombre_ruta && !com_rutas_opts.value.includes(filtros_com.nombre_ruta)) {
      filtros_com.nombre_ruta = ''
    }
  }
)

watch(
  () => filtros_com.municipio,
  () => {
    if (filtros_com.categoria_comercial && !com_categorias_opts.value.includes(filtros_com.categoria_comercial)) {
      filtros_com.categoria_comercial = ''
    }
    if (filtros_com.nombre_ruta && !com_rutas_opts.value.includes(filtros_com.nombre_ruta)) {
      filtros_com.nombre_ruta = ''
    }
  }
)

watch(
  () => filtros_com.categoria_comercial,
  () => {
    if (filtros_com.nombre_ruta && !com_rutas_opts.value.includes(filtros_com.nombre_ruta)) {
      filtros_com.nombre_ruta = ''
    }
  }
)

const comercios_filtrados = computed(() =>
  comercios_ruta.value.filter((c) => {
    if (filtros_com.estado && c.nombre_estado_origen !== filtros_com.estado) return false
    if (filtros_com.municipio && c.nombre_municipio_origen !== filtros_com.municipio) return false
    if (filtros_com.categoria_comercial && c.categoria_comercial !== filtros_com.categoria_comercial) {
      return false
    }
    if (filtros_com.nombre_ruta && c.nombre_ruta !== filtros_com.nombre_ruta) return false
    return true
  })
)

const tabla_com = useDataTable(comercios_filtrados, {
  searchFields: [
    'razon_social',
    'categoria_comercial',
    'nombre_ruta',
    'nombre_estado_origen',
    'nombre_municipio_origen',
    'titulo_experiencia',
  ],
  sortAccessors: {
    razon_social: (r) => r.razon_social,
    categoria_comercial: (r) => r.categoria_comercial,
    hora_apertura: (r) => String(r.hora_apertura || ''),
    nombre_ruta: (r) => r.nombre_ruta,
    precio_neto: (r) => Number(r.precio_neto ?? 0),
  },
  initialSortKey: 'razon_social',
  initialSortDir: 'asc',
  initialPageSize: 5,
})

watch(
  () => [filtros_com.estado, filtros_com.municipio, filtros_com.categoria_comercial, filtros_com.nombre_ruta],
  () => {
    tabla_com.page.value = 1
  }
)

// Formulario Crear / Editar experiencia (solo guia y comercio)
const mostrar_form = ref(false)
const editando_id = ref(null)
const guardando = ref(false)
const form_exp = reactive({
  titulo: '',
  descripcion: '',
  precio_total: 25,
  porcentaje_descuento: 10,
  cupo_maximo: 15,
  fecha_activacion: '',
  fecha_vencimiento: '',
  codigo_promocional: '',
  id_usuario_comercio: '',
  id_usuario_guia: '',
  ruta_key: '',
  hitos: [],
})

const ruta_seleccionada_obj = computed(() => {
  if (!form_exp.ruta_key) return null
  return (
    catalogos.rutas.find(
      (r) => `${r.nombre_ruta}||${r.estado}||${r.municipio}` === form_exp.ruta_key
    ) || null
  )
})

const hitos_de_ruta = computed(() => {
  if (!ruta_seleccionada_obj.value) return []
  const ids = new Set(ruta_seleccionada_obj.value.hitos_ids || [])
  return catalogos.hitos.filter((h) => ids.has(h.id_hito))
})

const guias_de_ruta = computed(() => {
  if (rol.value !== 'comercio') return catalogos.guias
  if (!ruta_seleccionada_obj.value) return catalogos.guias
  const zonaRuta = ruta_seleccionada_obj.value.zona || `${ruta_seleccionada_obj.value.municipio}, ${ruta_seleccionada_obj.value.estado}`
  return catalogos.guias.filter((g) => g.zona_asignada === zonaRuta)
})

function esDueno(exp) {
  if (!puede_gestionar.value) return false
  return exp.id_usuario_comercio === id_usuario.value || exp.id_usuario_guia === id_usuario.value
}

async function cargarCatalogosFiltros() {
  try {
    const resp = await getCatalogos()
    catalogo_estados.value = resp.estados || []
    catalogo_municipios.value = resp.municipios || []
    catalogo_rutas.value = resp.rutas || []
  } catch {
    // Sin bloqueo
  }
}

async function cargarCatalogos() {
  if (!puede_gestionar.value) return
  try {
    const data = await getOpcionesExperiencia()
    catalogos.zona_usuario = data.zona_usuario || ''
    catalogos.rutas = data.rutas || []
    catalogos.hitos = data.hitos || []
    catalogos.comercios = data.comercios || []
    catalogos.guias = data.guias || []
  } catch {
    // Se ignora si falla inicialmente; los listados siguen funcionando
  }
}

async function cargarExperiencias() {
  cargando.value = true
  error_msg.value = ''
  try {
    const resp = await getExperiencias({
      page: 1,
      page_size: 50,
    })
    items.value = resp.items || []
  } catch (err) {
    error_msg.value = err.message || 'No se pudieron cargar las experiencias.'
  } finally {
    cargando.value = false
  }
}

async function cargarComerciosRuta() {
  cargando_com.value = true
  error_com.value = ''
  try {
    const resp = await getComerciosRuta()
    comercios_ruta.value = resp.items || []
    tabla_com.page.value = 1
  } catch (err) {
    error_com.value = err.message || 'No se pudieron cargar los comercios aliados.'
  } finally {
    cargando_com.value = false
  }
}

function limpiarFiltros() {
  tabla_exp.searchQuery.value = ''
  filtros.estado = ''
  filtros.municipio = ''
  filtros.nombre_ruta = ''
  filtros.comercio = ''
  filtros.estado_vigencia = 'todas'
  tabla_exp.page.value = 1
}

function limpiarFiltrosComercios() {
  tabla_com.searchQuery.value = ''
  filtros_com.estado = ''
  filtros_com.municipio = ''
  filtros_com.categoria_comercial = ''
  filtros_com.nombre_ruta = ''
  tabla_com.page.value = 1
}

function abrirNueva() {
  ok_msg.value = ''
  error_msg.value = ''
  editando_id.value = null
  const hoy = new Date().toISOString().slice(0, 10)
  form_exp.titulo = ''
  form_exp.descripcion = ''
  form_exp.precio_total = 30
  form_exp.porcentaje_descuento = 10
  form_exp.cupo_maximo = 15
  form_exp.fecha_activacion = hoy
  form_exp.fecha_vencimiento = ''
  form_exp.codigo_promocional = ''
  form_exp.id_usuario_comercio = rol.value === 'comercio' ? id_usuario.value : (catalogos.comercios[0]?.id_usuario || '')
  form_exp.id_usuario_guia = rol.value === 'guia' ? id_usuario.value : (catalogos.guias[0]?.id_usuario || '')

  const rutaConHitos = catalogos.rutas.find((r) => (r.hitos_ids || []).length > 0) || catalogos.rutas[0]
  form_exp.ruta_key = rutaConHitos
    ? `${rutaConHitos.nombre_ruta}||${rutaConHitos.estado}||${rutaConHitos.municipio}`
    : ''
  form_exp.hitos = rutaConHitos?.hitos_ids?.length ? [rutaConHitos.hitos_ids[0]] : []
  if (rol.value === 'comercio') {
    form_exp.id_usuario_guia = guias_de_ruta.value[0]?.id_usuario || ''
  }
  mostrar_form.value = true
}

function abrirEditar(exp) {
  ok_msg.value = ''
  error_msg.value = ''
  editando_id.value = exp.id_expprom
  form_exp.titulo = exp.titulo
  form_exp.descripcion = exp.descripcion
  form_exp.precio_total = Number(exp.precio_total)
  form_exp.porcentaje_descuento = Number(exp.porcentaje_descuento)
  form_exp.cupo_maximo = Number(exp.cupo_maximo)
  form_exp.fecha_activacion = exp.fecha_activacion
  form_exp.fecha_vencimiento = exp.fecha_vencimiento
  form_exp.codigo_promocional = exp.codigo_promocional || ''
  form_exp.id_usuario_comercio = exp.id_usuario_comercio
  form_exp.id_usuario_guia = exp.id_usuario_guia
  form_exp.ruta_key = `${exp.nombre_ruta}||${exp.nombre_estado_origen}||${exp.nombre_municipio_origen}`
  form_exp.hitos = (exp.hitos || []).map((h) => h.id_hito)
  mostrar_form.value = true
}

function alCambiarRuta() {
  const disponibles = new Set(hitos_de_ruta.value.map((h) => h.id_hito))
  form_exp.hitos = form_exp.hitos.filter((id) => disponibles.has(id))
  if (rol.value === 'comercio') {
    const guiasValidos = guias_de_ruta.value
    if (!guiasValidos.some((g) => g.id_usuario === form_exp.id_usuario_guia)) {
      form_exp.id_usuario_guia = guiasValidos[0]?.id_usuario || ''
    }
  }
}

function toggleHito(idHito) {
  const idx = form_exp.hitos.indexOf(idHito)
  if (idx >= 0) {
    form_exp.hitos.splice(idx, 1)
  } else {
    form_exp.hitos.push(idHito)
  }
}

async function guardarExperiencia() {
  error_msg.value = ''
  ok_msg.value = ''
  if (!ruta_seleccionada_obj.value) {
    error_msg.value = 'Debes seleccionar una ruta.'
    return
  }
  if (form_exp.hitos.length === 0) {
    error_msg.value = 'Debes seleccionar al menos un hito de la ruta.'
    return
  }

  guardando.value = true
  try {
    const payload = {
      titulo: form_exp.titulo.trim(),
      descripcion: form_exp.descripcion.trim(),
      precio_total: Number(form_exp.precio_total),
      porcentaje_descuento: Number(form_exp.porcentaje_descuento),
      cupo_maximo: Number(form_exp.cupo_maximo),
      fecha_activacion: form_exp.fecha_activacion,
      fecha_vencimiento: form_exp.fecha_vencimiento,
      codigo_promocional: form_exp.codigo_promocional.trim() || null,
      nombre_ruta: ruta_seleccionada_obj.value.nombre_ruta,
      nombre_estado_origen: ruta_seleccionada_obj.value.estado,
      nombre_municipio_origen: ruta_seleccionada_obj.value.municipio,
      hitos: [...form_exp.hitos],
    }

    if (editando_id.value) {
      await updateExperiencia(editando_id.value, payload)
      ok_msg.value = 'Experiencia promocional actualizada correctamente.'
    } else {
      payload.id_usuario_comercio = form_exp.id_usuario_comercio
      payload.id_usuario_guia = form_exp.id_usuario_guia
      await createExperiencia(payload)
      ok_msg.value = 'Experiencia promocional creada correctamente.'
    }
    mostrar_form.value = false
    await cargarExperiencias()
    if (tab_activa.value === 'comercios') {
      await cargarComerciosRuta()
    }
  } catch (err) {
    error_msg.value = err.message || 'No se pudo guardar la experiencia.'
  } finally {
    guardando.value = false
  }
}

async function eliminarExp(exp) {
  if (!window.confirm(`¿Eliminar la experiencia "${exp.titulo}"?`)) return
  error_msg.value = ''
  ok_msg.value = ''
  try {
    await deleteExperiencia(exp.id_expprom)
    ok_msg.value = 'Experiencia promocional eliminada.'
    await cargarExperiencias()
  } catch (err) {
    error_msg.value = err.message || 'No se pudo eliminar la experiencia.'
  }
}

function cambiarTab(nueva) {
  tab_activa.value = nueva
  if (nueva === 'comercios') {
    cargarComerciosRuta()
  }
}

onMounted(async () => {
  await Promise.all([cargarCatalogosFiltros(), cargarCatalogos(), cargarExperiencias()])
  if (props.guia_preseleccionado && rol.value === 'comercio') {
    abrirNueva()
    form_exp.id_usuario_guia = props.guia_preseleccionado
    emit('limpiar_guia_preseleccionado')
  }
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="experiencias"
    ceja_texto="OFERTAS Y ALIADOS"
    titulo_vista="Experiencias Promocionales"
    @navegar="(destino) => emit('navegar', destino)"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <!-- Pestañas -->
    <div class="row" style="justify-content: space-between; align-items: center; margin-bottom: 18px; flex-wrap: wrap; gap: 10px;">
      <div class="row" style="gap: 8px;">
        <button
          type="button"
          class="act"
          :class="{ tab_activa_btn: tab_activa === 'experiencias' }"
          @click="cambiarTab('experiencias')"
        >
          Experiencias Promocionales
        </button>
        <button
          type="button"
          class="act"
          :class="{ tab_activa_btn: tab_activa === 'comercios' }"
          @click="cambiarTab('comercios')"
        >
          Comercios Aliados por Ruta
        </button>
      </div>

      <button
        v-if="puede_gestionar && tab_activa === 'experiencias'"
        type="button"
        class="btn r"
        @click="abrirNueva"
      >
        + Nueva Experiencia
      </button>
    </div>

    <div v-if="ok_msg" class="ban" style="margin-bottom: 14px;">{{ ok_msg }}</div>
    <div v-if="error_msg" class="alerta_error">{{ error_msg }}</div>

    <!-- TAB 1: EXPERIENCIAS PROMOCIONALES -->
    <template v-if="tab_activa === 'experiencias'">
      <!-- Formulario Crear / Editar (solo guia y comercio) -->
      <form v-if="mostrar_form && puede_gestionar" class="c" style="padding: 22px; margin-bottom: 20px;" @submit.prevent="guardarExperiencia">
        <div class="row" style="justify-content: space-between; align-items: center; margin-bottom: 14px; flex-wrap: wrap; gap: 8px;">
          <div>
            <h3 style="margin: 0;">{{ editando_id ? 'Editar experiencia promocional' : 'Nueva experiencia promocional' }}</h3>
            <p v-if="catalogos.zona_usuario" class="subtexto" style="margin: 4px 0 0;">
              Zona operativa: <strong>{{ catalogos.zona_usuario }}</strong>
            </p>
          </div>
          <button type="button" class="act" @click="mostrar_form = false">Cerrar</button>
        </div>

        <div class="f">
          <div class="s2">
            <label>Título *</label>
            <input v-model="form_exp.titulo" type="text" required />
          </div>
          <div class="s2">
            <label>Descripción *</label>
            <textarea v-model="form_exp.descripcion" rows="2" required />
          </div>
          <div>
            <label>Precio total ($) *</label>
            <input v-model="form_exp.precio_total" type="number" min="0" step="0.01" required />
          </div>
          <div>
            <label>Descuento (%) *</label>
            <input v-model="form_exp.porcentaje_descuento" type="number" min="0" max="100" step="0.01" required />
          </div>
          <div>
            <label>Cupo máximo *</label>
            <input v-model="form_exp.cupo_maximo" type="number" min="1" required />
          </div>
          <div>
            <label>Código promocional (opcional)</label>
            <input v-model="form_exp.codigo_promocional" type="text" placeholder="Ej. CARACAS20" />
          </div>
          <div>
            <label>Fecha de activación *</label>
            <input v-model="form_exp.fecha_activacion" type="date" required />
          </div>
          <div>
            <label>Fecha de vencimiento *</label>
            <input v-model="form_exp.fecha_vencimiento" type="date" required />
          </div>

          <div v-if="!editando_id && rol === 'comercio'">
            <label>Guía asignado *</label>
            <select v-if="guias_de_ruta.length > 0" v-model="form_exp.id_usuario_guia" required>
              <option v-for="g in guias_de_ruta" :key="g.id_usuario" :value="g.id_usuario">
                {{ g.nombre }} {{ g.apellido }} ({{ g.zona_asignada }})
              </option>
            </select>
            <p v-else class="subtexto" style="color: #9e1c1c; margin-top: 6px;">
              No hay guías certificados registrados en la zona de esta ruta.
            </p>
          </div>
          <div v-if="!editando_id && rol === 'guia'">
            <label>Comercio aliado *</label>
            <select v-if="catalogos.comercios.length > 0" v-model="form_exp.id_usuario_comercio" required>
              <option v-for="c in catalogos.comercios" :key="c.id_usuario" :value="c.id_usuario">
                {{ c.razon_social }} ({{ c.categoria_comercial }})
              </option>
            </select>
            <p v-else class="subtexto" style="color: #9e1c1c; margin-top: 6px;">
              No hay comercios aliados registrados en tu zona operativa ({{ catalogos.zona_usuario }}).
            </p>
          </div>

          <div class="s2">
            <label>Ruta turística *</label>
            <select v-if="catalogos.rutas.length > 0" v-model="form_exp.ruta_key" required @change="alCambiarRuta">
              <option value="" disabled>Selecciona una ruta</option>
              <option
                v-for="r in catalogos.rutas"
                :key="`${r.nombre_ruta}||${r.estado}||${r.municipio}`"
                :value="`${r.nombre_ruta}||${r.estado}||${r.municipio}`"
              >
                {{ r.nombre_ruta }} — {{ r.estado }} / {{ r.municipio }} ({{ (r.hitos_ids || []).length }} hitos)
              </option>
            </select>
            <p v-else class="subtexto" style="color: #9e1c1c; margin-top: 6px;">
              No hay rutas registradas en tu zona operativa ({{ catalogos.zona_usuario }}).
            </p>
          </div>

          <div class="s2">
            <label>Hitos incluidos en esta ruta *</label>
            <div v-if="hitos_de_ruta.length" class="chips-selector">
              <button
                v-for="h in hitos_de_ruta"
                :key="h.id_hito"
                type="button"
                class="chip-btn"
                :class="{ activo: form_exp.hitos.includes(h.id_hito) }"
                @click="toggleHito(h.id_hito)"
              >
                {{ h.nombre }} {{ form_exp.hitos.includes(h.id_hito) ? '✓' : '+' }}
              </button>
            </div>
            <p v-else class="subtexto">Esta ruta no tiene hitos registrados en su recorrido.</p>
          </div>
        </div>

        <div class="row end" style="margin-top: 16px; gap: 10px;">
          <button type="button" class="act" @click="mostrar_form = false">Cancelar</button>
          <button type="submit" class="btn r" :disabled="guardando">
            {{ guardando ? 'Guardando...' : editando_id ? 'Guardar cambios' : 'Crear experiencia' }}
          </button>
        </div>
      </form>

      <!-- Filtros -->
      <div class="c" style="padding: 18px; margin-bottom: 18px;">
        <div class="filtros-grid-3">
          <div class="span-2-search">
            <label>Búsqueda rápida</label>
            <SelectorLista v-model="tabla_exp.searchQuery.value" :opciones="tabla_exp.searchOptions.value" placeholder="Elegir de la lista: título, código promocional, descripción, comercio, guía o ruta" />
          </div>
          <div>
            <label>Vigencia</label>
            <select v-model="filtros.estado_vigencia">
              <option value="todas">Todas</option>
              <option value="vigentes">Vigentes hoy</option>
              <option value="proximas">Próximas</option>
              <option value="vencidas">Vencidas</option>
            </select>
          </div>
        </div>
        <div class="filtros-grid-4" style="margin-top: 12px;">
          <div>
            <label>Estado</label>
            <select v-model="filtros.estado">
              <option value="">Todos los estados</option>
              <option v-for="est in exp_estados_opts" :key="est" :value="est">{{ est }}</option>
            </select>
          </div>
          <div>
            <label>Municipio</label>
            <select v-model="filtros.municipio">
              <option value="">Todos los municipios</option>
              <option v-for="mun in exp_municipios_opts" :key="mun" :value="mun">{{ mun }}</option>
            </select>
          </div>
          <div>
            <label>Ruta</label>
            <select v-model="filtros.nombre_ruta">
              <option value="">Todas las rutas</option>
              <option v-for="r in exp_rutas_opts" :key="r" :value="r">{{ r }}</option>
            </select>
          </div>
          <div>
            <label>Comercio</label>
            <select v-model="filtros.comercio">
              <option value="">Todos los comercios</option>
              <option v-for="com in exp_comercios_opts" :key="com" :value="com">{{ com }}</option>
            </select>
          </div>
        </div>
        <div class="row end" style="margin-top: 12px; gap: 8px;">
          <button type="button" class="act" @click="limpiarFiltros">Limpiar filtros</button>
          <button type="button" class="act" :disabled="cargando" @click="cargarExperiencias">
            {{ cargando ? 'Actualizando...' : 'Actualizar' }}
          </button>
        </div>
      </div>

      <!-- Tabla de experiencias -->
      <div class="c" style="padding: 0; overflow-x: auto;">
        <table class="tabla-datos">
          <thead>
            <tr>
              <th class="ordenable" @click="tabla_exp.toggleSort('titulo')">
                Experiencia <span class="sort-ind">{{ tabla_exp.sortIndicator('titulo') }}</span>
              </th>
              <th>Comercio / Guía</th>
              <th>Ruta e Hitos</th>
              <th class="ordenable" @click="tabla_exp.toggleSort('precio_total')">
                Precio <span class="sort-ind">{{ tabla_exp.sortIndicator('precio_total') }}</span>
              </th>
              <th class="ordenable" @click="tabla_exp.toggleSort('porcentaje_descuento')">
                Desc. <span class="sort-ind">{{ tabla_exp.sortIndicator('porcentaje_descuento') }}</span>
              </th>
              <th class="ordenable" @click="tabla_exp.toggleSort('precio_neto')">
                Precio neto <span class="sort-ind">{{ tabla_exp.sortIndicator('precio_neto') }}</span>
              </th>
              <th class="ordenable" @click="tabla_exp.toggleSort('cupo_maximo')">
                Cupos hoy <span class="sort-ind">{{ tabla_exp.sortIndicator('cupo_maximo') }}</span>
              </th>
              <th class="ordenable" @click="tabla_exp.toggleSort('fecha_vencimiento')">
                Vigencia <span class="sort-ind">{{ tabla_exp.sortIndicator('fecha_vencimiento') }}</span>
              </th>
              <th v-if="puede_gestionar">Acciones</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="cargando">
              <td :colspan="puede_gestionar ? 9 : 8" class="celda-centro">Cargando experiencias...</td>
            </tr>
            <tr v-else-if="tabla_exp.paginatedRows.value.length === 0">
              <td :colspan="puede_gestionar ? 9 : 8" class="celda-centro">
                <div>No hay experiencias con estos parámetros de búsqueda.</div>
                <button
                  type="button"
                  class="act"
                  style="margin-top: 10px; padding: 5px 12px; font-size: 12px;"
                  @click="limpiarFiltros"
                >
                  Limpiar filtros
                </button>
              </td>
            </tr>
            <tr v-for="exp in tabla_exp.paginatedRows.value" :key="exp.id_expprom">
              <td>
                <strong>{{ exp.titulo }}</strong>
                <div class="subtexto">{{ exp.descripcion }}</div>
                <span v-if="exp.codigo_promocional" class="chip-mini azul" style="margin-top: 4px; display: inline-block;">
                  Código: {{ exp.codigo_promocional }}
                </span>
              </td>
              <td>
                <strong>{{ exp.razon_social_comercio }}</strong>
                <div class="subtexto">{{ exp.categoria_comercial }}</div>
                <div class="subtexto">Guía: {{ exp.nombre_guia }}</div>
              </td>
              <td>
                <strong>{{ exp.nombre_ruta }}</strong>
                <div class="subtexto">{{ exp.duracion_estimada }} min</div>
                <div class="chips-mini" style="margin-top: 4px;">
                  <span v-for="h in exp.hitos || []" :key="h.id_hito" class="chip-mini">{{ h.nombre }}</span>
                </div>
              </td>
              <td>$ {{ Number(exp.precio_total).toFixed(2) }}</td>
              <td>{{ Number(exp.porcentaje_descuento).toFixed(0) }}%</td>
              <td><strong style="color: #0B54B8;">$ {{ Number(exp.precio_neto).toFixed(2) }}</strong></td>
              <td>
                <strong>{{ exp.cupos_disponibles_hoy }}</strong> / {{ exp.cupo_maximo }}
              </td>
              <td>
                <div>{{ exp.fecha_activacion }}</div>
                <div class="subtexto">hasta {{ exp.fecha_vencimiento }}</div>
              </td>
              <td v-if="puede_gestionar">
                <div v-if="esDueno(exp)" class="row" style="gap: 6px;">
                  <button type="button" class="act" style="padding: 4px 10px; font-size: 12px;" @click="abrirEditar(exp)">
                    Editar
                  </button>
                  <button type="button" class="btn-danger-mini" @click="eliminarExp(exp)">
                    Eliminar
                  </button>
                </div>
                <span v-else class="subtexto">Solo lectura</span>
              </td>
            </tr>
          </tbody>
        </table>
        <TablePagination
          :page="tabla_exp.page.value"
          :page-size="tabla_exp.pageSize.value"
          :total-items="tabla_exp.totalItems.value"
          :total-pages="tabla_exp.totalPages.value"
          :start-item="tabla_exp.startItem.value"
          :end-item="tabla_exp.endItem.value"
          @update:page="(p) => (tabla_exp.page.value = p)"
          @update:page-size="(s) => (tabla_exp.pageSize.value = s)"
        />
      </div>
    </template>

    <!-- TAB 2: COMERCIOS ALIADOS POR RUTA -->
    <template v-else>
      <div class="c" style="padding: 18px; margin-bottom: 18px;">
        <div>
          <label>Búsqueda rápida</label>
          <SelectorLista v-model="tabla_com.searchQuery.value" :opciones="tabla_com.searchOptions.value" placeholder="Elegir de la lista: comercio, categoría, ruta, ubicación o experiencia" />
        </div>
        <div class="filtros-grid-4" style="margin-top: 12px;">
          <div>
            <label>Estado</label>
            <select v-model="filtros_com.estado">
              <option value="">Todos los estados</option>
              <option v-for="est in com_estados_opts" :key="est" :value="est">{{ est }}</option>
            </select>
          </div>
          <div>
            <label>Municipio</label>
            <select v-model="filtros_com.municipio">
              <option value="">Todos los municipios</option>
              <option v-for="mun in com_municipios_opts" :key="mun" :value="mun">{{ mun }}</option>
            </select>
          </div>
          <div>
            <label>Categoría comercial</label>
            <select v-model="filtros_com.categoria_comercial">
              <option value="">Todas las categorías</option>
              <option v-for="cat in com_categorias_opts" :key="cat" :value="cat">{{ cat }}</option>
            </select>
          </div>
          <div>
            <label>Ruta asociada</label>
            <select v-model="filtros_com.nombre_ruta">
              <option value="">Todas las rutas</option>
              <option v-for="r in com_rutas_opts" :key="r" :value="r">{{ r }}</option>
            </select>
          </div>
        </div>
        <div class="row end" style="margin-top: 12px; gap: 8px;">
          <button type="button" class="act" @click="limpiarFiltrosComercios">Limpiar filtros</button>
          <button type="button" class="act" :disabled="cargando_com" @click="cargarComerciosRuta">
            {{ cargando_com ? 'Actualizando...' : 'Actualizar' }}
          </button>
        </div>
      </div>

      <div v-if="error_com" class="alerta_error">{{ error_com }}</div>

      <div class="c" style="padding: 0; overflow-x: auto;">
        <table class="tabla-datos">
          <thead>
            <tr>
              <th class="ordenable" @click="tabla_com.toggleSort('razon_social')">
                Comercio Aliado <span class="sort-ind">{{ tabla_com.sortIndicator('razon_social') }}</span>
              </th>
              <th class="ordenable" @click="tabla_com.toggleSort('categoria_comercial')">
                Categoría <span class="sort-ind">{{ tabla_com.sortIndicator('categoria_comercial') }}</span>
              </th>
              <th class="ordenable" @click="tabla_com.toggleSort('hora_apertura')">
                Horario <span class="sort-ind">{{ tabla_com.sortIndicator('hora_apertura') }}</span>
              </th>
              <th class="ordenable" @click="tabla_com.toggleSort('nombre_ruta')">
                Ruta y Tiempo Estimado <span class="sort-ind">{{ tabla_com.sortIndicator('nombre_ruta') }}</span>
              </th>
              <th class="ordenable" @click="tabla_com.toggleSort('precio_neto')">
                Experiencia / Hitos <span class="sort-ind">{{ tabla_com.sortIndicator('precio_neto') }}</span>
              </th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="cargando_com">
              <td colspan="5" class="celda-centro">Cargando comercios aliados...</td>
            </tr>
            <tr v-else-if="tabla_com.paginatedRows.value.length === 0">
              <td colspan="5" class="celda-centro">
                <div>No hay comercios con estos parámetros de búsqueda.</div>
                <button
                  type="button"
                  class="act"
                  style="margin-top: 10px; padding: 5px 12px; font-size: 12px;"
                  @click="limpiarFiltrosComercios"
                >
                  Limpiar filtros
                </button>
              </td>
            </tr>
            <tr v-for="c in tabla_com.paginatedRows.value" :key="`${c.id_usuario_comercio}-${c.id_expprom}`">
              <td>
                <strong>{{ c.razon_social }}</strong>
                <div class="subtexto">Aforo: {{ c.aforo }} personas</div>
              </td>
              <td><span class="chip-mini azul">{{ c.categoria_comercial }}</span></td>
              <td>{{ String(c.hora_apertura).slice(0, 5) }} - {{ String(c.hora_cierre).slice(0, 5) }}</td>
              <td>
                <strong>{{ c.nombre_ruta }}</strong>
                <div class="subtexto">{{ c.nombre_estado_origen }} / {{ c.nombre_municipio_origen }}</div>
                <div class="subtexto">Tiempo estimado: {{ c.tiempo_estimado_minutos }} min</div>
              </td>
              <td>
                <strong>{{ c.titulo_experiencia }}</strong> ($ {{ Number(c.precio_neto).toFixed(2) }})
                <div class="chips-mini" style="margin-top: 4px;">
                  <span v-for="h in c.hitos_asociados || []" :key="h.id_hito" class="chip-mini">{{ h.nombre }}</span>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
        <TablePagination
          :page="tabla_com.page.value"
          :page-size="tabla_com.pageSize.value"
          :total-items="tabla_com.totalItems.value"
          :total-pages="tabla_com.totalPages.value"
          :start-item="tabla_com.startItem.value"
          :end-item="tabla_com.endItem.value"
          @update:page="(p) => (tabla_com.page.value = p)"
          @update:page-size="(s) => (tabla_com.pageSize.value = s)"
        />
      </div>
    </template>
  </FrameShell>
</template>

<style scoped>
.tab_activa_btn {
  border-color: #0B54B8 !important;
  color: #0B54B8 !important;
  font-weight: 700 !important;
}
.filtros-grid-3 {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 14px;
}
.span-2-search {
  grid-column: span 2;
}
@media (max-width: 760px) {
  .filtros-grid-3 {
    grid-template-columns: 1fr;
  }
  .span-2-search {
    grid-column: span 1;
  }
}
.filtros-grid-4 {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 14px;
}
@media (max-width: 960px) {
  .filtros-grid-3 {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 14px;
}
.span-2-search {
  grid-column: span 2;
}
@media (max-width: 760px) {
  .filtros-grid-3 {
    grid-template-columns: 1fr;
  }
  .span-2-search {
    grid-column: span 1;
  }
}
.filtros-grid-4 {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
@media (max-width: 580px) {
  .filtros-grid-3 {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 14px;
}
.span-2-search {
  grid-column: span 2;
}
@media (max-width: 760px) {
  .filtros-grid-3 {
    grid-template-columns: 1fr;
  }
  .span-2-search {
    grid-column: span 1;
  }
}
.filtros-grid-4 {
    grid-template-columns: 1fr;
  }
}
.sort-ind {
  font-size: 11px;
  color: #8a6a52;
  margin-left: 3px;
}
.tabla-datos th.ordenable:hover {
  background: #f2e8da;
}
.check-inline {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  font-size: 13px;
  cursor: pointer;
}
.check-inline input {
  width: auto;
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
  vertical-align: top;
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
  margin-top: 2px;
}
.chips-mini {
  display: flex;
  flex-wrap: wrap;
  gap: 4px;
}
.chip-mini {
  background: #f5efe6;
  color: #4A240A;
  border-radius: 999px;
  padding: 2px 8px;
  font-size: 11px;
  font-weight: 600;
}
.chip-mini.azul {
  background: #eef4ff;
  color: #0B54B8;
}
.chips-selector {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-top: 6px;
}
.chip-btn {
  border: 1px solid #d9cbb8;
  background: #fff;
  color: #4A240A;
  border-radius: 999px;
  padding: 5px 12px;
  font-size: 12px;
  font-weight: 600;
  cursor: pointer;
}
.chip-btn.activo {
  background: #0B54B8;
  color: #fff;
  border-color: #0B54B8;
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
