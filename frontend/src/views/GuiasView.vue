<script setup>
import { computed, inject, onMounted, reactive, ref, watch } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import TablePagination from '../components/TablePagination.vue'
import { useDataTable } from '../composables/useDataTable.js'
import { getCatalogos, getGuias } from '../services/api.js'

defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
})

const emit = defineEmits(['navegar', 'cerrar_sesion', 'ir_a_experiencias'])

const sesion = inject('sesion_usuario', ref(null))
const rol = computed(() => sesion?.value?.rol || 'visitante')
const es_comercio = computed(() => rol.value === 'comercio')
const es_institucion = computed(() => rol.value === 'institucion')

const ceja_vista = computed(() => {
  if (es_comercio.value) return 'RED DE ALIADOS'
  if (es_institucion.value) return 'REGISTRO Y SUPERVISIÓN'
  return 'DIRECTORIO DE GUÍAS LOCALES'
})

const titulo_pagina = computed(() => {
  if (es_comercio.value) return 'Guías Aliados Certificados'
  if (es_institucion.value) return 'Padrón de Guías Certificados'
  return 'Directorio de Guías Locales'
})

const subtitulo_pagina = computed(() => {
  if (es_comercio.value) {
    return 'Consulta guías certificados disponibles por zona, especialidad y tarifa para estructurar experiencias promocionales.'
  }
  return ''
})

function parsearZona(zona) {
  const texto = String(zona || '').trim()
  const idx = texto.lastIndexOf(',')
  if (idx === -1) {
    return { municipio: texto, estado: '' }
  }
  return {
    municipio: texto.slice(0, idx).trim(),
    estado: texto.slice(idx + 1).trim(),
  }
}

function municipiosDeGuia(g) {
  const set = new Set()
  const { municipio } = parsearZona(g.zona_asignada)
  if (municipio) set.add(municipio)
  for (const m of g.municipios_rutas || []) {
    if (m && String(m).trim()) set.add(String(m).trim())
  }
  return Array.from(set)
}

const todos_guias = ref([])
const catalogo_estados = ref([])
const catalogo_municipios = ref([])
const catalogo_rutas = ref([])
const cargando = ref(false)
const error_msg = ref('')

const filtros = reactive({
  estado: '',
  municipio: '',
  ruta: '',
  idioma: '',
  especialidad: '',
  horas: '',
})

const mostrando_costo = computed(
  () => !es_institucion.value && filtros.horas !== '' && Number(filtros.horas) > 0
)

// Catálogos completos de BD ordenados alfabéticamente (en cascada Estado -> Municipio -> Ruta)
const estados_opts = computed(() =>
  [...catalogo_estados.value].sort((a, b) => a.localeCompare(b, 'es'))
)

const municipios_opts = computed(() => {
  const base = filtros.estado
    ? catalogo_municipios.value.filter((m) => m.nombre_estado === filtros.estado)
    : catalogo_municipios.value
  const set = new Set(base.map((m) => m.nombre_municipio).filter(Boolean))
  return Array.from(set).sort((a, b) => a.localeCompare(b, 'es'))
})

const rutas_opts = computed(() => {
  const base = catalogo_rutas.value.filter((r) => {
    if (filtros.estado && r.estado !== filtros.estado) return false
    if (filtros.municipio && r.municipio !== filtros.municipio) return false
    return true
  })
  const set = new Set(base.map((r) => r.nombre_ruta).filter(Boolean))
  return Array.from(set).sort((a, b) => a.localeCompare(b, 'es'))
})

const idiomas_opts = computed(() => {
  const set = new Set()
  for (const g of todos_guias.value) {
    for (const i of g.idiomas || []) {
      if (i && String(i).trim()) set.add(String(i).trim())
    }
  }
  return Array.from(set).sort((a, b) => a.localeCompare(b, 'es'))
})

const especialidades_opts = computed(() => {
  const set = new Set()
  for (const g of todos_guias.value) {
    for (const e of g.especialidades || []) {
      if (e && String(e).trim()) set.add(String(e).trim())
    }
  }
  return Array.from(set).sort((a, b) => a.localeCompare(b, 'es'))
})

// Reset en cascada si cambia Estado o Municipio
watch(
  () => filtros.estado,
  () => {
    if (filtros.municipio && !municipios_opts.value.includes(filtros.municipio)) {
      filtros.municipio = ''
    }
    if (filtros.ruta && !rutas_opts.value.includes(filtros.ruta)) {
      filtros.ruta = ''
    }
  }
)

watch(
  () => filtros.municipio,
  () => {
    if (filtros.ruta && !rutas_opts.value.includes(filtros.ruta)) {
      filtros.ruta = ''
    }
  }
)

const guias_filtrados = computed(() =>
  todos_guias.value.filter((g) => {
    if (filtros.estado && parsearZona(g.zona_asignada).estado !== filtros.estado) {
      return false
    }
    if (filtros.municipio && !municipiosDeGuia(g).includes(filtros.municipio)) {
      return false
    }
    if (filtros.ruta && !(g.rutas_asignadas || []).includes(filtros.ruta)) {
      return false
    }
    if (filtros.idioma && !(g.idiomas || []).includes(filtros.idioma)) {
      return false
    }
    if (filtros.especialidad && !(g.especialidades || []).includes(filtros.especialidad)) {
      return false
    }
    return true
  })
)

const tabla_guias = useDataTable(guias_filtrados, {
  searchFields: [
    (g) => `${g.nombre || ''} ${g.apellido || ''}`,
    'acreditacion_oficial',
    'zona_asignada',
    'rtn',
    'licencia',
    'idiomas',
    'especialidades',
    'rutas_asignadas',
    'municipios_rutas',
  ],
  sortAccessors: {
    nombre: (g) => `${g.nombre || ''} ${g.apellido || ''}`,
    zona_asignada: (g) => g.zona_asignada,
    anios_trayectoria: (g) => Number(g.anios_trayectoria ?? 0),
    tarifa_horaria: (g) => Number(g.tarifa_horaria ?? 0),
  },
  initialSortKey: 'nombre',
  initialSortDir: 'asc',
  initialPageSize: 10,
})

watch(
  () => [filtros.estado, filtros.municipio, filtros.ruta, filtros.idioma, filtros.especialidad],
  () => {
    tabla_guias.page.value = 1
  }
)

// Resumen administrativo para Institución calculado con los resultados actuales
const zonas_cubiertas = computed(() => {
  const set = new Set(tabla_guias.sortedRows.value.map((g) => g.zona_asignada).filter(Boolean))
  return set.size
})

const promedio_trayectoria = computed(() => {
  const lista = tabla_guias.sortedRows.value
  if (lista.length === 0) return '0.0'
  const suma = lista.reduce((acc, g) => acc + Number(g.anios_trayectoria || 0), 0)
  return (suma / lista.length).toFixed(1)
})

function costoEstimadoDe(g) {
  if (!mostrando_costo.value) return null
  return Number(g.tarifa_horaria || 0) * Number(filtros.horas)
}

async function cargarGuias() {
  cargando.value = true
  error_msg.value = ''
  try {
    const [respGuias, respCat] = await Promise.all([
      getGuias({ page: 1, page_size: 50 }),
      getCatalogos().catch(() => null),
    ])
    todos_guias.value = respGuias.items || []
    if (respCat) {
      catalogo_estados.value = respCat.estados || []
      catalogo_municipios.value = respCat.municipios || []
      catalogo_rutas.value = respCat.rutas || []
    }
  } catch (err) {
    error_msg.value = err.message || 'Error al cargar los guías.'
    todos_guias.value = []
  } finally {
    cargando.value = false
  }
}

function limpiarFiltros() {
  tabla_guias.searchQuery.value = ''
  filtros.estado = ''
  filtros.municipio = ''
  filtros.ruta = ''
  filtros.idioma = ''
  filtros.especialidad = ''
  filtros.horas = ''
  tabla_guias.page.value = 1
}

onMounted(cargarGuias)
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="guias"
    :ceja_texto="ceja_vista"
    :titulo_vista="titulo_pagina"
    :subtitulo_vista="subtitulo_pagina"
    @navegar="(destino) => emit('navegar', destino)"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <!-- Resumen administrativo exclusivo para Institución -->
    <div v-if="es_institucion" class="kpi-grid-inst">
      <div class="kpi-card">
        <div class="kpi-label">Total de guías certificados</div>
        <div class="kpi-valor">{{ tabla_guias.totalItems.value }}</div>
      </div>
      <div class="kpi-card">
        <div class="kpi-label">Zonas cubiertas (en vista)</div>
        <div class="kpi-valor">{{ zonas_cubiertas }}</div>
      </div>
      <div class="kpi-card">
        <div class="kpi-label">Promedio de trayectoria</div>
        <div class="kpi-valor">{{ promedio_trayectoria }} años</div>
      </div>
    </div>

    <!-- Panel de filtros reactivos en cascada -->
    <div class="c" style="padding: 20px; margin-bottom: 20px;">
      <!-- Fila 1: Búsqueda general a ancho completo (100%) -->
      <div class="busqueda-full">
        <label>Búsqueda general</label>
        <SelectorLista v-model="tabla_guias.searchQuery.value" :opciones="tabla_guias.searchOptions.value" placeholder="Elegir de la lista: nombre, apellido, acreditación, zona asignada, ruta, idioma o especialidad" />
      </div>

      <!-- Filas inferiores: Desplegables en cascada + horas -->
      <div class="filtros-grid" style="margin-top: 14px;">
        <div>
          <label>Estado</label>
          <select v-model="filtros.estado">
            <option value="">Todos los estados</option>
            <option v-for="est in estados_opts" :key="est" :value="est">{{ est }}</option>
          </select>
        </div>

        <div>
          <label>Municipio</label>
          <select v-model="filtros.municipio">
            <option value="">Todos los municipios</option>
            <option v-for="mun in municipios_opts" :key="mun" :value="mun">{{ mun }}</option>
          </select>
        </div>

        <div>
          <label>Ruta</label>
          <select v-model="filtros.ruta">
            <option value="">Todas las rutas</option>
            <option v-for="r in rutas_opts" :key="r" :value="r">{{ r }}</option>
          </select>
        </div>

        <div>
          <label>Idioma</label>
          <select v-model="filtros.idioma">
            <option value="">Todos los idiomas</option>
            <option v-for="idi in idiomas_opts" :key="idi" :value="idi">{{ idi }}</option>
          </select>
        </div>

        <div>
          <label>Especialidad</label>
          <select v-model="filtros.especialidad">
            <option value="">Todas las especialidades</option>
            <option v-for="esp in especialidades_opts" :key="esp" :value="esp">{{ esp }}</option>
          </select>
        </div>

        <div v-if="!es_institucion">
          <label>Horas a contratar</label>
          <input v-model="filtros.horas" type="number" min="0.5" step="0.5" placeholder="Ej. 3" />
        </div>
      </div>

      <div class="row end" style="margin-top: 14px; gap: 10px;">
        <button type="button" class="act" @click="limpiarFiltros">
          Limpiar filtros
        </button>
      </div>
    </div>

    <div v-if="error_msg" class="alerta_error">
      {{ error_msg }}
    </div>

    <!-- TABLA ADMINISTRATIVA PARA INSTITUCIÓN -->
    <div v-if="es_institucion" class="c" style="padding: 0; overflow-x: auto;">
      <table class="tabla-guias">
        <thead>
          <tr>
            <th>RTN / Licencia</th>
            <th class="ordenable" @click="tabla_guias.toggleSort('nombre')">
              Nombre completo <span class="sort-ind">{{ tabla_guias.sortIndicator('nombre') }}</span>
            </th>
            <th>Acreditación oficial</th>
            <th class="ordenable" @click="tabla_guias.toggleSort('zona_asignada')">
              Zona asignada <span class="sort-ind">{{ tabla_guias.sortIndicator('zona_asignada') }}</span>
            </th>
            <th class="ordenable" @click="tabla_guias.toggleSort('anios_trayectoria')">
              Trayectoria (años) <span class="sort-ind">{{ tabla_guias.sortIndicator('anios_trayectoria') }}</span>
            </th>
            <th>Especialidades</th>
            <th>Idiomas</th>
            <th class="ordenable" @click="tabla_guias.toggleSort('tarifa_horaria')">
              Tarifa horaria <span class="sort-ind">{{ tabla_guias.sortIndicator('tarifa_horaria') }}</span>
            </th>
            <th>Rutas adscritas</th>
          </tr>
        </thead>
        <tbody>
          <tr v-if="cargando">
            <td colspan="9" class="celda-centro">Cargando padrón de guías...</td>
          </tr>
          <tr v-else-if="tabla_guias.paginatedRows.value.length === 0">
            <td colspan="9" class="celda-centro">
              <div>No hay guías con estos parámetros de búsqueda.</div>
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
          <tr v-for="g in tabla_guias.paginatedRows.value" :key="g.id_usuario">
            <td>
              <code class="codigo-mini">{{ g.id_usuario }}</code>
              <div class="subtexto">{{ g.rtn }} · {{ g.licencia }}</div>
            </td>
            <td><strong>{{ g.nombre }} {{ g.apellido }}</strong></td>
            <td>{{ g.acreditacion_oficial }}</td>
            <td>{{ g.zona_asignada }}</td>
            <td>{{ g.anios_trayectoria }}</td>
            <td>
              <div class="chips-mini">
                <span v-for="esp in g.especialidades" :key="esp" class="chip-mini">{{ esp }}</span>
              </div>
            </td>
            <td>
              <div class="chips-mini">
                <span v-for="idi in g.idiomas" :key="idi" class="chip-mini azul">{{ idi }}</span>
              </div>
            </td>
            <td><strong>$ {{ Number(g.tarifa_horaria).toFixed(2) }}</strong></td>
            <td>
              <div v-if="g.rutas_asignadas && g.rutas_asignadas.length" class="chips-mini">
                <span v-for="r in g.rutas_asignadas" :key="r" class="chip-mini">{{ r }}</span>
              </div>
              <div v-else-if="g.municipios_rutas && g.municipios_rutas.length" class="chips-mini">
                <span v-for="m in g.municipios_rutas" :key="m" class="chip-mini">{{ m }}</span>
              </div>
              <span v-else class="subtexto">—</span>
            </td>
          </tr>
        </tbody>
      </table>
      <TablePagination
        :page="tabla_guias.page.value"
        :page-size="tabla_guias.pageSize.value"
        :total-items="tabla_guias.totalItems.value"
        :total-pages="tabla_guias.totalPages.value"
        :start-item="tabla_guias.startItem.value"
        :end-item="tabla_guias.endItem.value"
        @update:page="(p) => (tabla_guias.page.value = p)"
        @update:page-size="(s) => (tabla_guias.pageSize.value = s)"
      />
    </div>

    <!-- TABLA PARA VISITANTE Y COMERCIO -->
    <div v-else class="c" style="padding: 0; overflow-x: auto;">
      <table class="tabla-guias">
        <thead>
          <tr>
            <th class="ordenable" @click="tabla_guias.toggleSort('nombre')">
              Guía <span class="sort-ind">{{ tabla_guias.sortIndicator('nombre') }}</span>
            </th>
            <th>Acreditación</th>
            <th class="ordenable" @click="tabla_guias.toggleSort('zona_asignada')">
              Zona asignada <span class="sort-ind">{{ tabla_guias.sortIndicator('zona_asignada') }}</span>
            </th>
            <th>Rutas / Municipios</th>
            <th>Idiomas</th>
            <th>Especialidades</th>
            <th class="ordenable" @click="tabla_guias.toggleSort('anios_trayectoria')">
              Trayectoria <span class="sort-ind">{{ tabla_guias.sortIndicator('anios_trayectoria') }}</span>
            </th>
            <th class="ordenable" @click="tabla_guias.toggleSort('tarifa_horaria')">
              Tarifa/h <span class="sort-ind">{{ tabla_guias.sortIndicator('tarifa_horaria') }}</span>
            </th>
            <th v-if="mostrando_costo">Costo estimado ({{ filtros.horas }}h)</th>
            <th v-if="es_comercio">Acción</th>
          </tr>
        </thead>
        <tbody>
          <tr v-if="cargando">
            <td :colspan="(mostrando_costo ? 9 : 8) + (es_comercio ? 1 : 0)" class="celda-centro">
              Cargando guías...
            </td>
          </tr>
          <tr v-else-if="tabla_guias.paginatedRows.value.length === 0">
            <td :colspan="(mostrando_costo ? 9 : 8) + (es_comercio ? 1 : 0)" class="celda-centro">
              <div>No hay guías con estos parámetros de búsqueda.</div>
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
          <tr v-for="g in tabla_guias.paginatedRows.value" :key="g.id_usuario">
            <td>
              <strong>{{ g.nombre }} {{ g.apellido }}</strong>
              <div class="subtexto">{{ g.rtn }} · {{ g.licencia }}</div>
            </td>
            <td>{{ g.acreditacion_oficial }}</td>
            <td>{{ g.zona_asignada }}</td>
            <td>
              <div v-if="g.rutas_asignadas && g.rutas_asignadas.length" class="chips-mini">
                <span v-for="r in g.rutas_asignadas" :key="r" class="chip-mini">{{ r }}</span>
              </div>
              <div v-else-if="g.municipios_rutas && g.municipios_rutas.length" class="chips-mini">
                <span v-for="m in g.municipios_rutas" :key="m" class="chip-mini">{{ m }}</span>
              </div>
              <span v-else class="subtexto">—</span>
            </td>
            <td>
              <div class="chips-mini">
                <span v-for="idi in g.idiomas" :key="idi" class="chip-mini azul">{{ idi }}</span>
              </div>
            </td>
            <td>
              <div class="chips-mini">
                <span v-for="esp in g.especialidades" :key="esp" class="chip-mini">{{ esp }}</span>
              </div>
            </td>
            <td>{{ g.anios_trayectoria }} años</td>
            <td><strong>$ {{ Number(g.tarifa_horaria).toFixed(2) }}</strong></td>
            <td v-if="mostrando_costo">
              <strong style="color: #0B54B8;">
                $ {{ Number(costoEstimadoDe(g)).toFixed(2) }}
              </strong>
            </td>
            <td v-if="es_comercio">
              <button
                type="button"
                class="act"
                style="padding: 4px 10px; font-size: 12px; white-space: nowrap;"
                @click="emit('ir_a_experiencias', g.id_usuario)"
              >
                Ir a Experiencias
              </button>
            </td>
          </tr>
        </tbody>
      </table>
      <TablePagination
        :page="tabla_guias.page.value"
        :page-size="tabla_guias.pageSize.value"
        :total-items="tabla_guias.totalItems.value"
        :total-pages="tabla_guias.totalPages.value"
        :start-item="tabla_guias.startItem.value"
        :end-item="tabla_guias.endItem.value"
        @update:page="(p) => (tabla_guias.page.value = p)"
        @update:page-size="(s) => (tabla_guias.pageSize.value = s)"
      />
    </div>
  </FrameShell>
</template>

<style scoped>
.busqueda-full {
  width: 100%;
}
.busqueda-full input {
  width: 100%;
}
.kpi-grid-inst {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 14px;
  margin-bottom: 18px;
}
@media (max-width: 720px) {
  .kpi-grid-inst {
    grid-template-columns: 1fr;
  }
}
.kpi-card {
  background: #faf6f0;
  border: 1px solid #e7dac8;
  border-radius: 10px;
  padding: 14px 16px;
}
.kpi-label {
  font-size: 12px;
  font-weight: 700;
  color: #8a6a52;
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
@media (max-width: 820px) {
  .filtros-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
@media (max-width: 540px) {
  .filtros-grid {
    grid-template-columns: 1fr;
  }
}
.tabla-guias {
  width: 100%;
  border-collapse: collapse;
  font-size: 13px;
}
.tabla-guias th,
.tabla-guias td {
  padding: 12px 14px;
  border-bottom: 1px solid #efe7dc;
  text-align: left;
  vertical-align: top;
}
.tabla-guias th {
  background: #faf6f0;
  color: #4A240A;
  font-weight: 700;
  white-space: nowrap;
}
.tabla-guias th.ordenable {
  cursor: pointer;
  user-select: none;
}
.tabla-guias th.ordenable:hover {
  background: #f2e8da;
}
.sort-ind {
  font-size: 11px;
  color: #8a6a52;
  margin-left: 3px;
}
.celda-centro {
  text-align: center !important;
  padding: 28px !important;
  color: #8a6a52;
}
.subtexto {
  font-size: 12px;
  color: #8a6a52;
  margin-top: 2px;
}
.codigo-mini {
  background: #eef4ff;
  color: #0B54B8;
  padding: 2px 7px;
  border-radius: 5px;
  font-weight: 700;
  font-size: 12px;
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
