<script setup>
import { ref, computed, onMounted } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import {
  obtener_rutas_fijas,
  obtener_rutas_dinamicas,
  obtener_paradas,
  buscar_rutas_por_elemento
} from '../services/modulo2_api.js'
import { obtener_todos_los_hitos } from '../services/modulo1_api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const categoria_ruta_filtro = ref('Todas')
const estado_ruta_filtro = ref('Todos')
const municipio_ruta_filtro = ref('Todos')
const elemento_busqueda = ref('')
const resultado_busqueda_elemento = ref(null)
// Hitos y paradas existentes, para elegir de la lista en vez de escribir
const opciones_elemento = ref([])

async function cargar_opciones_elemento() {
  const [hitos, paradas] = await Promise.all([
    obtener_todos_los_hitos().catch(() => []),
    obtener_paradas().catch(() => [])
  ])
  opciones_elemento.value = [
    ...hitos.map((h) => ({ valor: h.nombre, etiqueta: h.nombre, detalle: `Hito · ${h.nombre_estado || ''}` })),
    ...paradas.map((p) => ({ valor: p.nombre, etiqueta: p.nombre, detalle: `Parada · ${p.nombre_via || p.modalidad || ''}` }))
  ].sort((a, b) => a.etiqueta.localeCompare(b.etiqueta, 'es'))
}

const catalogo_rutas_fijas = ref([])
const catalogo_rutas_dinamicas = ref([])
const cargando = ref(false)

async function cargar_datos_rutas() {
  cargando.value = true
  try {
    const [fijas, dinamicas] = await Promise.all([
      obtener_rutas_fijas(),
      obtener_rutas_dinamicas()
    ])
    catalogo_rutas_fijas.value = fijas
    catalogo_rutas_dinamicas.value = dinamicas
  } catch (e) {
    // Fallback visual si el backend aún no está encendido
    catalogo_rutas_fijas.value = [
      { id: 1, nombre: 'Ruta del Cacao', municipio_origen: 'Sucre', estado_origen: 'Sucre', categoria: 'Gastronómica', duracion: '5 h', secuencia_hitos: ['Puerto de Cumaná', 'Casa del Cacao', 'Plaza Bolívar de Cumaná'], guias_adscritos: ['M. Rojas'] },
      { id: 3, nombre: 'Ruta Colonial Caraqueña', municipio_origen: 'Libertador', estado_origen: 'Distrito Capital', categoria: 'Histórica', duracion: '3 h', secuencia_hitos: ['Plaza Bolívar', 'Casa Natal del Libertador', 'Panteón Nacional'], guias_adscritos: ['A. Díaz'] }
    ]
  } finally {
    cargando.value = false
  }
}

async function ejecutar_busqueda_elemento() {
  const q = elemento_busqueda.value.trim()
  if (!q) {
    resultado_busqueda_elemento.value = null
    return
  }
  try {
    resultado_busqueda_elemento.value = await buscar_rutas_por_elemento(q)
  } catch (e) {
    resultado_busqueda_elemento.value = null
  }
}

const rutas_combinadas_filtradas = computed(() => {
  const fijas = catalogo_rutas_fijas.value.map(r => ({
    ...r,
    tipo_etiqueta: 'Fija',
    ubicacion: `${r.municipio_origen}, ${r.estado_origen}`,
    cat: r.categoria || 'Histórica',
    total_hitos: (r.secuencia_hitos || []).length
  }))
  const dinamicas = catalogo_rutas_dinamicas.value.map(r => ({
    ...r,
    tipo_etiqueta: 'Dinámica',
    ubicacion: 'Personalizada',
    cat: 'Dinámica',
    duracion: r.duracion_estimada || '2.5 h',
    total_hitos: (r.hitos || []).length
  }))

  let todas = [...fijas, ...dinamicas]

  if (categoria_ruta_filtro.value !== 'Todas') {
    todas = todas.filter(r => r.cat === categoria_ruta_filtro.value)
  }
  if (estado_ruta_filtro.value !== 'Todos') {
    todas = todas.filter(r => (r.estado_origen || '').includes(estado_ruta_filtro.value))
  }
  if (municipio_ruta_filtro.value !== 'Todos') {
    todas = todas.filter(r => (r.municipio_origen || '').includes(municipio_ruta_filtro.value))
  }
  return todas
})

onMounted(() => {
  cargar_datos_rutas()
  cargar_opciones_elemento()
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="explorar"
    ceja_texto="EXPLORAR RUTAS"
    titulo_vista="Rutas turísticas de Venezuela"
    subtitulo_vista="Filtra por categoría, estado, busca rutas por hito/parada o diseña tu itinerario."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <!-- Tarjeta de Filtros y Búsqueda por Elemento -->
    <div class="c" style="margin-bottom: 20px;">
      <div class="g4">
        <div>
          <label>Categoría</label>
          <select v-model="categoria_ruta_filtro">
            <option>Todas</option>
            <option>Histórica</option>
            <option>Gastronómica</option>
            <option>Ecológica</option>
            <option>Dinámica</option>
          </select>
        </div>
        <div>
          <label>Estado</label>
          <select v-model="estado_ruta_filtro">
            <option>Todos</option>
            <option>Miranda</option>
            <option>Distrito Capital</option>
            <option>Sucre</option>
            <option>Bolívar</option>
          </select>
        </div>
        <div>
          <label>Municipio</label>
          <select v-model="municipio_ruta_filtro">
            <option>Todos</option>
            <option>Sucre</option>
            <option>Acevedo</option>
            <option>Libertador</option>
            <option>Gran Sabana</option>
          </select>
        </div>
        <div style="padding-top: 20px; display: flex; gap: 8px; flex-wrap: wrap;">
          <button v-if="clave_rol_actual === 'v' || clave_rol_actual === 'g'" class="btn y" style="flex: 1;" @click="emit('navegar', 'ruta-builder')">
            + Crear mi ruta
          </button>
          <button class="btn" style="flex: 1;" @click="emit('navegar', 'rutas-fijas')">
            🗂 Rutas fijas
          </button>
          <button class="btn o" style="flex: 1;" @click="emit('navegar', 'recorridos')">
            🚶 Recorridos
          </button>
          <button class="btn o" style="flex: 1;" @click="emit('navegar', 'vias-paradas')">
            🛣 Vías / Paradas
          </button>
        </div>
      </div>

      <!-- Consulta: Ver en qué rutas está incluido un elemento -->
      <div style="margin-top: 16px; padding-top: 14px; border-top: 1px solid #eadfcb;">
        <label style="font-size: 12px; font-weight: 700; color: #5c4632;">🔍 ¿En qué rutas (fijas o dinámicas) está incluido un hito o parada?</label>
        <div class="row" style="gap: 8px; margin-top: 6px;">
          <SelectorLista
            v-model="elemento_busqueda"
            :opciones="opciones_elemento"
            placeholder="Elegir hito o parada…"
            texto_vacio=""
            style="flex: 1;"
            @cambio="ejecutar_busqueda_elemento"
          />
          <button class="btn" style="padding: 8px 16px;" @click="ejecutar_busqueda_elemento">Buscar rutas</button>
          <button v-if="resultado_busqueda_elemento" class="btn o" style="padding: 8px 12px;" @click="elemento_busqueda = ''; resultado_busqueda_elemento = null">Limpiar</button>
        </div>

        <div v-if="resultado_busqueda_elemento" class="ban" style="margin-top: 10px; background: #f0f6ff; border-color: #0B54B8; color: #1c2434;">
          <div>
            <b>Resultados para "{{ resultado_busqueda_elemento.elemento }}":</b>
            {{ resultado_busqueda_elemento.total_coincidencias ?? resultado_busqueda_elemento.total }} ruta(s) encontrada(s).
          </div>
          <div style="display: flex; flex-wrap: wrap; gap: 6px; margin-top: 6px;">
            <span v-for="rf in resultado_busqueda_elemento.rutas_fijas" :key="'rf-' + rf.id" class="chip g">
              Fija: {{ rf.nombre }} ({{ rf.estado_origen }})
            </span>
            <span v-for="rd in resultado_busqueda_elemento.rutas_dinamicas" :key="'rd-' + rd.id" class="chip y">
              Dinámica: {{ rd.nombre }}
            </span>
          </div>
        </div>
      </div>
    </div>

    <!-- Cuadrícula de Tarjetas de Rutas -->
    <div class="g3">
      <div
        v-for="r in rutas_combinadas_filtradas"
        :key="r.tipo_etiqueta + '-' + r.id"
        class="c"
        style="cursor: pointer; transition: transform 0.2s; box-shadow: 0 2px 10px rgba(0,0,0,0.04);"
        @click="emit('navegar', 'servicios-eta')"
      >
        <div class="ph" style="min-height: 110px; margin-bottom: 12px; font-size: 13px;">
          <span>{{ r.nombre }}</span>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center;">
          <b style="font-size: 16px;">{{ r.nombre }}</b>
          <span :class="['chip', r.tipo_etiqueta === 'Fija' ? 'g' : 'y']" style="font-size: 10px;">{{ r.tipo_etiqueta }}</span>
        </div>
        <small style="color: #8a6a52;">{{ r.ubicacion }}</small>
        <div style="margin-top: 10px; display: flex; gap: 4px; flex-wrap: wrap;">
          <span class="chip">{{ r.cat }}</span>
          <span class="chip y">{{ r.duracion }}</span>
          <span class="chip g">{{ r.total_hitos }} hitos</span>
        </div>
        <div v-if="r.guias_adscritos && r.guias_adscritos.length" style="margin-top: 8px; font-size: 11px; color: #5c4632;">
          🧭 Guías: {{ r.guias_adscritos.join(', ') }}
        </div>
        <div style="margin-top: 14px; text-align: right;">
          <span style="font-size: 12px; color: #0B54B8; font-weight: 700;">Ver servicios y recorrido →</span>
        </div>
      </div>
    </div>
  </FrameShell>
</template>
