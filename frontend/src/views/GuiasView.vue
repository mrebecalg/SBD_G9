<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import { getGuias } from '../services/api.js'

defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
})

const emit = defineEmits(['navegar', 'cerrar_sesion'])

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
const page_size = ref(6)

const items = ref([])
const total = ref(0)
const cargando = ref(false)
const error_msg = ref('')

const total_paginas = computed(() => Math.max(1, Math.ceil(total.value / page_size.value)))
const mostrando_costo = computed(() => filtros.horas !== '' && Number(filtros.horas) > 0)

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
    error_msg.value = err.message || 'Error al cargar el directorio de guías.'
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
  return sort_dir.value === 'asc' ? '↑' : '↓'
}

function cambiarPagina(nueva) {
  if (nueva < 1 || nueva > total_paginas.value) return
  page.value = nueva
  cargarGuias()
}

onMounted(cargarGuias)
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="guias"
    ceja_texto="DIRECTORIO DE GUÍAS CERTIFICADOS"
    titulo_vista="Guías Turísticos Acreditados"
    subtitulo_vista=""
    @navegar="(destino) => emit('navegar', destino)"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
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
          <input v-model="filtros.zona" type="text" placeholder="Ej. Caracas, Mérida, Coro" />
        </div>
        <div>
          <label>Idioma</label>
          <input v-model="filtros.idioma" type="text" placeholder="Ej. Español, Inglés, Alemán" />
        </div>
        <div>
          <label>Especialidad</label>
          <input v-model="filtros.especialidad" type="text" placeholder="Ej. Ecoturismo, Patrimonio" />
        </div>
        <div>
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

    <!-- Tabla de resultados -->
    <div class="c" style="padding: 0; overflow-x: auto;">
      <table class="tabla-guias">
        <thead>
          <tr>
            <th class="ordenable" @click="ordenarPor('nombre')">
              Guía {{ iconoOrden('nombre') }}
            </th>
            <th>Acreditación</th>
            <th class="ordenable" @click="ordenarPor('zona_asignada')">
              Zona {{ iconoOrden('zona_asignada') }}
            </th>
            <th>Municipios en rutas</th>
            <th>Idiomas</th>
            <th>Especialidades</th>
            <th class="ordenable" @click="ordenarPor('anios_trayectoria')">
              Trayectoria {{ iconoOrden('anios_trayectoria') }}
            </th>
            <th class="ordenable" @click="ordenarPor('tarifa_horaria')">
              Tarifa/h {{ iconoOrden('tarifa_horaria') }}
            </th>
            <th v-if="mostrando_costo">
              Costo estimado ({{ filtros.horas }}h)
            </th>
          </tr>
        </thead>
        <tbody>
          <tr v-if="cargando">
            <td :colspan="mostrando_costo ? 9 : 8" class="celda-centro">
              Cargando guías...
            </td>
          </tr>
          <tr v-else-if="items.length === 0">
            <td :colspan="mostrando_costo ? 9 : 8" class="celda-centro">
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
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Paginación -->
    <div class="row" style="justify-content: space-between; align-items: center; margin-top: 16px;">
      <span class="subtexto">
        Mostrando {{ items.length }} de {{ total }} guía(s) · Página {{ page }} de {{ total_paginas }}
      </span>
      <div class="row" style="gap: 8px;">
        <button type="button" class="act" :disabled="page <= 1 || cargando" @click="cambiarPagina(page - 1)">
          ← Anterior
        </button>
        <button type="button" class="act" :disabled="page >= total_paginas || cargando" @click="cambiarPagina(page + 1)">
          Siguiente →
        </button>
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
