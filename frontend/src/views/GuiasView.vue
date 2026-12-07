<script setup>
import { computed, inject, onMounted, reactive, ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import TablePagination from '../components/TablePagination.vue'
import { getGuias } from '../services/api.js'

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

const filtros = reactive({
  search: '',
  municipio: '',
  zona: '',
  idioma: '',
  especialidad: '',
  horas: '',
})

const sort_by = ref('nombre')
const sort_dir = ref('asc')
const page = ref(1)
const page_size = ref(10)

const items = ref([])
const total = ref(0)
const cargando = ref(false)
const error_msg = ref('')

const total_paginas = computed(() => Math.max(1, Math.ceil(total.value / page_size.value)))
const start_item = computed(() => (total.value === 0 ? 0 : (page.value - 1) * page_size.value + 1))
const end_item = computed(() => (total.value === 0 ? 0 : Math.min(page.value * page_size.value, total.value)))
const mostrando_costo = computed(
  () => !es_institucion.value && filtros.horas !== '' && Number(filtros.horas) > 0
)

// Resumen administrativo para Institución calculado con los datos cargados
const zonas_cubiertas = computed(() => {
  const set = new Set(items.value.map((g) => g.zona_asignada).filter(Boolean))
  return set.size
})

const promedio_trayectoria = computed(() => {
  if (items.value.length === 0) return '0.0'
  const suma = items.value.reduce((acc, g) => acc + Number(g.anios_trayectoria || 0), 0)
  return (suma / items.value.length).toFixed(1)
})

async function cargarGuias() {
  cargando.value = true
  error_msg.value = ''
  try {
    const params = {
      search: filtros.search,
      municipio: filtros.municipio,
      zona: filtros.zona,
      idioma: filtros.idioma,
      especialidad: filtros.especialidad,
      page: page.value,
      page_size: page_size.value,
      sort_by: sort_by.value,
      sort_dir: sort_dir.value,
    }
    if (mostrando_costo.value) {
      params.horas = Number(filtros.horas)
    }
    const resp = await getGuias(params)
    items.value = resp.items || []
    total.value = resp.total ?? 0
  } catch (err) {
    error_msg.value = err.message || 'Error al cargar los guías.'
    items.value = []
    total.value = 0
  } finally {
    cargando.value = false
  }
}

function aplicarFiltros() {
  page.value = 1
  cargarGuias()
}

function limpiarFiltros() {
  filtros.search = ''
  filtros.municipio = ''
  filtros.zona = ''
  filtros.idioma = ''
  filtros.especialidad = ''
  filtros.horas = ''
  sort_by.value = 'nombre'
  sort_dir.value = 'asc'
  page.value = 1
  cargarGuias()
}

function ordenarPor(campo) {
  if (sort_by.value === campo) {
    sort_dir.value = sort_dir.value === 'asc' ? 'desc' : 'asc'
  } else {
    sort_by.value = campo
    sort_dir.value = 'asc'
  }
  page.value = 1
  cargarGuias()
}

function iconoOrden(campo) {
  if (sort_by.value !== campo) return '⇅'
  return sort_dir.value === 'asc' ? '▲' : '▼'
}

function cambiarPagina(nueva) {
  if (nueva < 1 || nueva > total_paginas.value) return
  page.value = nueva
  cargarGuias()
}

function cambiarTamanoPagina(nuevo) {
  page_size.value = nuevo
  page.value = 1
  cargarGuias()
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
        <div class="kpi-valor">{{ total }}</div>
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

    <!-- Panel de filtros -->
    <form class="c" style="padding: 20px; margin-bottom: 20px;" @submit.prevent="aplicarFiltros">
      <div class="filtros-grid">
        <div>
          <label>Búsqueda general</label>
          <input v-model="filtros.search" type="text" placeholder="Nombre, apellido, acreditación o zona" />
        </div>
        <div>
          <label>Municipio</label>
          <input v-model="filtros.municipio" type="text" placeholder="Ej. Libertador, Miranda, Rangel" />
        </div>
        <div>
          <label>Zona geográfica</label>
          <input v-model="filtros.zona" type="text" placeholder="Ej. Libertador, Distrito Capital" />
        </div>
        <div>
          <label>Idioma</label>
          <input v-model="filtros.idioma" type="text" placeholder="Ej. Español, Inglés, Alemán" />
        </div>
        <div>
          <label>Especialidad</label>
          <input v-model="filtros.especialidad" type="text" placeholder="Ej. Ecoturismo, Patrimonio" />
        </div>
        <div v-if="!es_institucion">
          <label>Horas a contratar</label>
          <input v-model="filtros.horas" type="number" min="0.5" step="0.5" placeholder="Ej. 3" />
        </div>
      </div>

      <div class="row end" style="margin-top: 16px; gap: 10px;">
        <button type="button" class="act" @click="limpiarFiltros">
          Limpiar filtros
        </button>
        <button type="submit" class="btn r" :disabled="cargando">
          {{ cargando ? 'Buscando...' : 'Buscar guías' }}
        </button>
      </div>
    </form>

    <div v-if="error_msg" class="alerta_error">
      {{ error_msg }}
    </div>

    <!-- TABLA ADMINISTRATIVA PARA INSTITUCIÓN -->
    <div v-if="es_institucion" class="c" style="padding: 0; overflow-x: auto;">
      <table class="tabla-guias">
        <thead>
          <tr>
            <th>RTN / Licencia</th>
            <th class="ordenable" @click="ordenarPor('nombre')">Nombre completo {{ iconoOrden('nombre') }}</th>
            <th>Acreditación oficial</th>
            <th class="ordenable" @click="ordenarPor('zona_asignada')">Zona asignada {{ iconoOrden('zona_asignada') }}</th>
            <th class="ordenable" @click="ordenarPor('anios_trayectoria')">Trayectoria (años) {{ iconoOrden('anios_trayectoria') }}</th>
            <th>Especialidades</th>
            <th>Idiomas</th>
            <th class="ordenable" @click="ordenarPor('tarifa_horaria')">Tarifa horaria {{ iconoOrden('tarifa_horaria') }}</th>
            <th>Rutas adscritas</th>
          </tr>
        </thead>
        <tbody>
          <tr v-if="cargando">
            <td colspan="9" class="celda-centro">Cargando padrón de guías...</td>
          </tr>
          <tr v-else-if="items.length === 0">
            <td colspan="9" class="celda-centro">No se encontraron guías registrados con los filtros aplicados.</td>
          </tr>
          <tr v-for="g in items" :key="g.id_usuario">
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
              <div v-if="g.municipios_rutas && g.municipios_rutas.length" class="chips-mini">
                <span v-for="m in g.municipios_rutas" :key="m" class="chip-mini">{{ m }}</span>
              </div>
              <span v-else class="subtexto">—</span>
            </td>
          </tr>
        </tbody>
      </table>
      <TablePagination
        :page="page"
        :page-size="page_size"
        :total-items="total"
        :total-pages="total_paginas"
        :start-item="start_item"
        :end-item="end_item"
        @update:page="cambiarPagina"
        @update:page-size="cambiarTamanoPagina"
      />
    </div>

    <!-- TABLA PARA VISITANTE Y COMERCIO -->
    <div v-else class="c" style="padding: 0; overflow-x: auto;">
      <table class="tabla-guias">
        <thead>
          <tr>
            <th class="ordenable" @click="ordenarPor('nombre')">Guía {{ iconoOrden('nombre') }}</th>
            <th>Acreditación</th>
            <th class="ordenable" @click="ordenarPor('zona_asignada')">Zona asignada {{ iconoOrden('zona_asignada') }}</th>
            <th>Rutas / Municipios</th>
            <th>Idiomas</th>
            <th>Especialidades</th>
            <th class="ordenable" @click="ordenarPor('anios_trayectoria')">Trayectoria {{ iconoOrden('anios_trayectoria') }}</th>
            <th class="ordenable" @click="ordenarPor('tarifa_horaria')">Tarifa/h {{ iconoOrden('tarifa_horaria') }}</th>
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
          <tr v-else-if="items.length === 0">
            <td :colspan="(mostrando_costo ? 9 : 8) + (es_comercio ? 1 : 0)" class="celda-centro">
              No se encontraron guías con los filtros seleccionados.
            </td>
          </tr>
          <tr v-for="g in items" :key="g.id_usuario">
            <td>
              <strong>{{ g.nombre }} {{ g.apellido }}</strong>
              <div class="subtexto">{{ g.rtn }} · {{ g.licencia }}</div>
            </td>
            <td>{{ g.acreditacion_oficial }}</td>
            <td>{{ g.zona_asignada }}</td>
            <td>
              <div v-if="g.municipios_rutas && g.municipios_rutas.length" class="chips-mini">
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
                $ {{ g.costo_estimado !== null && g.costo_estimado !== undefined ? Number(g.costo_estimado).toFixed(2) : '—' }}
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
        :page="page"
        :page-size="page_size"
        :total-items="total"
        :total-pages="total_paginas"
        :start-item="start_item"
        :end-item="end_item"
        @update:page="cambiarPagina"
        @update:page-size="cambiarTamanoPagina"
      />
    </div>
  </FrameShell>
</template>

<style scoped>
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
