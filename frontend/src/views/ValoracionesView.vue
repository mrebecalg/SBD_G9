<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import {
  getCatalogos,
  getEvaluaciones,
  getResumenHito,
  getResumenRuta,
} from '../services/api.js'

defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
})

const emit = defineEmits(['navegar', 'cerrar_sesion'])

// Catálogos para consulta de resumen KPI
const rutas = ref([])
const hitos = ref([])
const tipo_resumen = ref('ruta') // 'ruta' | 'hito'
const ruta_key = ref('')
const hito_id = ref('')
const resumen = ref(null)
const cargando_resumen = ref(false)

// Listado paginado y ordenable
const filtros = reactive({
  tipo: '',
  search: '',
  solo_verificadas: true,
})
const sort_by = ref('fecha_emision')
const sort_dir = ref('desc')
const page = ref(1)
const page_size = ref(8)
const items = ref([])
const total = ref(0)
const cargando = ref(false)
const err_msg = ref('')

const total_paginas = computed(() => Math.max(1, Math.ceil(total.value / page_size.value)))

// Opciones del buscador: rutas e hitos que se pueden valorar
const opciones_busqueda = computed(() => [
  ...rutas.value.map((r) => ({ valor: r.nombre_ruta, etiqueta: r.nombre_ruta, detalle: `Ruta · ${r.estado} / ${r.municipio}` })),
  ...hitos.value.map((h) => ({ valor: h.nombre, etiqueta: h.nombre, detalle: 'Hito' })),
])

async function cargarResumen() {
  cargando_resumen.value = true
  try {
    if (tipo_resumen.value === 'ruta' && ruta_key.value) {
      const [nombre_ruta, estado, municipio] = ruta_key.value.split('||')
      resumen.value = await getResumenRuta({ nombre_ruta, estado, municipio })
    } else if (tipo_resumen.value === 'hito' && hito_id.value) {
      resumen.value = await getResumenHito(Number(hito_id.value))
    } else {
      resumen.value = null
    }
  } catch {
    resumen.value = null
  } finally {
    cargando_resumen.value = false
  }
}

async function cargarCatalogos() {
  try {
    const cat = await getCatalogos()
    rutas.value = cat.rutas || []
    hitos.value = cat.hitos || []
    if (rutas.value.length > 0 && !ruta_key.value) {
      const r0 = rutas.value[0]
      ruta_key.value = `${r0.nombre_ruta}||${r0.estado}||${r0.municipio}`
    }
    if (hitos.value.length > 0 && !hito_id.value) {
      hito_id.value = hitos.value[0].id_hito
    }
    await cargarResumen()
  } catch {
    // Sin bloqueo
  }
}

async function cargarEvaluaciones() {
  cargando.value = true
  err_msg.value = ''
  try {
    const resp = await getEvaluaciones({
      tipo: filtros.tipo,
      search: filtros.search,
      solo_verificadas: filtros.solo_verificadas,
      page: page.value,
      page_size: page_size.value,
      sort_by: sort_by.value,
      sort_dir: sort_dir.value,
    })
    items.value = resp.items || []
    total.value = resp.total ?? 0
  } catch (err) {
    err_msg.value = err.message || 'No se pudieron cargar las valoraciones.'
  } finally {
    cargando.value = false
  }
}

function ordenarPor(campo) {
  if (sort_by.value === campo) {
    sort_dir.value = sort_dir.value === 'asc' ? 'desc' : 'asc'
  } else {
    sort_by.value = campo
    sort_dir.value = 'desc'
  }
  page.value = 1
  cargarEvaluaciones()
}

function iconoOrden(campo) {
  if (sort_by.value !== campo) return '⇅'
  return sort_dir.value === 'asc' ? '↑' : '↓'
}

onMounted(async () => {
  await Promise.all([cargarCatalogos(), cargarEvaluaciones()])
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="comunidad"
    ceja_texto="COMUNIDAD Y RESEÑAS"
    titulo_vista="Valoraciones y Seguridad"
    @navegar="(destino) => emit('navegar', destino)"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <!-- Panel de resumen KPI por Ruta o Hito -->
    <div class="c" style="padding: 20px; margin-bottom: 20px;">
      <div class="row" style="justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px; margin-bottom: 14px;">
        <div class="row" style="gap: 8px;">
          <button
            type="button"
            class="act"
            :class="{ tab_activa_btn: tipo_resumen === 'ruta' }"
            @click="tipo_resumen = 'ruta'; cargarResumen()"
          >
            Resumen por Ruta
          </button>
          <button
            type="button"
            class="act"
            :class="{ tab_activa_btn: tipo_resumen === 'hito' }"
            @click="tipo_resumen = 'hito'; cargarResumen()"
          >
            Resumen por Hito
          </button>
        </div>

        <div style="min-width: 280px; flex: 1; max-width: 440px;">
          <select v-if="tipo_resumen === 'ruta'" v-model="ruta_key" @change="cargarResumen">
            <option
              v-for="r in rutas"
              :key="`${r.nombre_ruta}||${r.estado}||${r.municipio}`"
              :value="`${r.nombre_ruta}||${r.estado}||${r.municipio}`"
            >
              {{ r.nombre_ruta }} ({{ r.estado }} / {{ r.municipio }})
            </option>
          </select>
          <select v-else v-model="hito_id" @change="cargarResumen">
            <option v-for="h in hitos" :key="h.id_hito" :value="h.id_hito">
              {{ h.nombre }}
            </option>
          </select>
        </div>
      </div>

      <div v-if="cargando_resumen" class="subtexto">Consultando resumen...</div>
      <div v-else-if="resumen" class="kpi-grid">
        <div class="kpi-card">
          <div class="kpi-label">Reseñas verificadas</div>
          <div class="kpi-valor">{{ resumen.total_evaluaciones ?? 0 }}</div>
        </div>
        <div class="kpi-card">
          <div class="kpi-label">Promedio calificación</div>
          <div class="kpi-valor">
            {{ resumen.promedio_calificacion !== null && resumen.promedio_calificacion !== undefined ? `${Number(resumen.promedio_calificacion).toFixed(2)} ★` : '—' }}
          </div>
        </div>
        <div class="kpi-card">
          <div class="kpi-label">Seguridad percibida</div>
          <div class="kpi-valor">
            {{ resumen.promedio_seguridad !== null && resumen.promedio_seguridad !== undefined ? `${Number(resumen.promedio_seguridad).toFixed(2)} / 5` : '—' }}
          </div>
        </div>
        <div class="kpi-card">
          <div class="kpi-label">Última evaluación</div>
          <div class="kpi-valor" style="font-size: 18px;">
            {{ resumen.ultima_evaluacion || 'Sin registros' }}
          </div>
        </div>
      </div>
    </div>

    <!-- Filtros de tabla -->
    <form class="c" style="padding: 16px; margin-bottom: 16px;" @submit.prevent="page = 1; cargarEvaluaciones()">
      <div class="filtros-grid">
        <div>
          <label>Búsqueda</label>
          <SelectorLista v-model="filtros.search" :opciones="opciones_busqueda" placeholder="Elegir ruta o hito…" @cambio="page = 1; cargarEvaluaciones()" />
        </div>
        <div>
          <label>Tipo</label>
          <select v-model="filtros.tipo" @change="page = 1; cargarEvaluaciones()">
            <option value="">Todos (rutas e hitos)</option>
            <option value="ruta">Solo rutas</option>
            <option value="hito">Solo hitos</option>
          </select>
        </div>
        <div style="display: flex; align-items: flex-end; justify-content: space-between; gap: 8px; flex-wrap: wrap;">
          <label class="check-inline">
            <input v-model="filtros.solo_verificadas" type="checkbox" @change="page = 1; cargarEvaluaciones()" />
            <span>Solo verificadas</span>
          </label>
          <button type="submit" class="btn r" :disabled="cargando">Buscar</button>
        </div>
      </div>
    </form>

    <div v-if="err_msg" class="alerta_error">{{ err_msg }}</div>

    <!-- Tabla de valoraciones -->
    <div class="c" style="padding: 0; overflow-x: auto;">
      <table class="tabla-datos">
        <thead>
          <tr>
            <th class="ordenable" @click="ordenarPor('fecha_emision')">Fecha {{ iconoOrden('fecha_emision') }}</th>
            <th>Visitante</th>
            <th>Objetivo</th>
            <th class="ordenable" @click="ordenarPor('calificacion')">Calificación {{ iconoOrden('calificacion') }}</th>
            <th class="ordenable" @click="ordenarPor('seguridad_percibida')">Seguridad {{ iconoOrden('seguridad_percibida') }}</th>
            <th>Comentario</th>
          </tr>
        </thead>
        <tbody>
          <tr v-if="cargando">
            <td colspan="6" class="celda-centro">Cargando valoraciones...</td>
          </tr>
          <tr v-else-if="items.length === 0">
            <td colspan="6" class="celda-centro">No se encontraron valoraciones con los filtros aplicados.</td>
          </tr>
          <tr v-for="ev in items" :key="ev.codigo_resena">
            <td style="white-space: nowrap;">{{ ev.fecha_emision }}</td>
            <td><strong>{{ ev.nombre_visitante }}</strong></td>
            <td>
              <span class="chip-mini azul">{{ ev.tipo === 'ruta' ? 'Ruta' : 'Hito' }}</span>
              <div style="margin-top: 4px;"><strong>{{ ev.objetivo }}</strong></div>
            </td>
            <td style="white-space: nowrap;"><strong>{{ ev.calificacion }} / 5 ★</strong></td>
            <td style="white-space: nowrap;"><strong>{{ ev.seguridad_percibida }} / 5</strong></td>
            <td>{{ ev.comentario }}</td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Paginación -->
    <div class="row" style="justify-content: space-between; align-items: center; margin-top: 14px;">
      <span class="subtexto">Mostrando {{ items.length }} de {{ total }} · Página {{ page }} de {{ total_paginas }}</span>
      <div class="row" style="gap: 8px;">
        <button type="button" class="act" :disabled="page <= 1 || cargando" @click="page--; cargarEvaluaciones()">← Anterior</button>
        <button type="button" class="act" :disabled="page >= total_paginas || cargando" @click="page++; cargarEvaluaciones()">Siguiente →</button>
      </div>
    </div>
  </FrameShell>
</template>

<style scoped>
.tab_activa_btn {
  border-color: #0B54B8 !important;
  color: #0B54B8 !important;
  font-weight: 700 !important;
}
.kpi-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
}
@media (max-width: 760px) {
  .kpi-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
.kpi-card {
  background: #faf6f0;
  border: 1px solid #e7dac8;
  border-radius: 10px;
  padding: 14px;
}
.kpi-label {
  font-size: 12px;
  color: #8a6a52;
  font-weight: 600;
}
.kpi-valor {
  font-size: 24px;
  font-weight: 800;
  color: #4A240A;
  margin-top: 4px;
}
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
.check-inline {
  display: inline-flex;
  align-items: center;
  gap: 6px;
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
.subtexto {
  font-size: 12px;
  color: #8a6a52;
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
