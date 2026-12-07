<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import TablePagination from '../components/TablePagination.vue'
import ReportesPdfPanel from '../components/ReportesPdfPanel.vue'
import { useDataTable } from '../composables/useDataTable.js'
import { getMisInsignias, getReportesModulo3 } from '../services/api.js'
import {
  obtener_rutas_fijas,
  obtener_incidencias,
  obtener_monitor_transbordo,
} from '../services/modulo2_api.js'

defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
})

const emit = defineEmits(['navegar', 'cerrar_sesion'])

const filtros = reactive({
  fecha_inicio: '',
  fecha_fin: '',
})

const reporte = ref(null)
const insignias = ref(null)
const mov_rutas = ref([])
const mov_incidencias = ref([])
const mov_alertas_transbordo = ref([])
const cargando = ref(false)
const err_msg = ref('')

const tabla_mov_rutas = useDataTable(mov_rutas, {
  searchFields: ['nombre', 'estado_origen', 'municipio_origen', 'dificultad', 'semaforo'],
  initialSortKey: 'nombre',
  initialPageSize: 5,
})

const tabla_mov_inc = useDataTable(mov_incidencias, {
  searchFields: ['id', 'elemento', 'tipo_afectado', 'severidad', 'estado'],
  initialSortKey: 'id',
  initialSortDir: 'desc',
  initialPageSize: 5,
})

const rol = computed(() => reporte.value?.rol || '')
const kpis = computed(() => reporte.value?.kpis || {})
const tablas = computed(() => reporte.value?.tablas || {})

// Tablas interactivas (búsqueda, ordenamiento y paginado) por sección de reporte
const tabla_rep_cred = useDataTable(
  computed(() => tablas.value.historial_credenciales || []),
  {
    searchFields: ['codigo', 'nombre_hito', 'fecha_visita', 'estado'],
    sortAccessors: {
      codigo: (r) => r.codigo,
      nombre_hito: (r) => r.nombre_hito,
      fecha_visita: (r) => `${r.fecha_visita || ''}T${String(r.hora_visita || '00:00').slice(0, 5)}`,
      numero_beneficiarios: (r) => Number(r.numero_beneficiarios ?? 0),
      monto: (r) => Number(r.monto ?? 0),
      estado: (r) => r.estado,
    },
    initialSortKey: 'fecha_visita',
    initialSortDir: 'desc',
    initialPageSize: 5,
  }
)

const tabla_rep_eval = useDataTable(
  computed(() => tablas.value.resumen_evaluaciones || []),
  {
    searchFields: ['codigo_resena', 'tipo', 'objetivo', 'opinion', 'fecha_emision'],
    sortAccessors: {
      fecha_emision: (r) => r.fecha_emision,
      tipo: (r) => r.tipo,
      objetivo: (r) => r.objetivo,
      calificacion: (r) => Number(r.calificacion ?? 0),
      seguridad_percibida: (r) => Number(r.seguridad_percibida ?? 0),
    },
    initialSortKey: 'fecha_emision',
    initialSortDir: 'desc',
    initialPageSize: 5,
  }
)

const tabla_rep_exp = useDataTable(
  computed(() => tablas.value.desempeno_experiencias || []),
  {
    searchFields: ['titulo', 'nombre_ruta', 'fecha_activacion', 'fecha_vencimiento'],
    sortAccessors: {
      titulo: (r) => r.titulo,
      nombre_ruta: (r) => r.nombre_ruta,
      precio_neto: (r) => Number(r.precio_neto ?? 0),
      cupos_disponibles_hoy: (r) => Number(r.cupos_disponibles_hoy ?? 0),
      fecha_vencimiento: (r) => r.fecha_vencimiento,
    },
    initialSortKey: 'fecha_vencimiento',
    initialSortDir: 'asc',
    initialPageSize: 5,
  }
)

const tabla_rep_canjes = useDataTable(
  computed(() => tablas.value.ultimos_canjes || []),
  {
    searchFields: ['codigo', 'nombre_hito', 'nombre_visitante', 'fecha_hora_canje'],
    sortAccessors: {
      codigo: (r) => r.codigo,
      nombre_hito: (r) => r.nombre_hito,
      nombre_visitante: (r) => r.nombre_visitante,
      fecha_hora_canje: (r) => r.fecha_hora_canje,
      numero_beneficiarios: (r) => Number(r.numero_beneficiarios ?? 0),
      monto: (r) => Number(r.monto ?? 0),
    },
    initialSortKey: 'fecha_hora_canje',
    initialSortDir: 'desc',
    initialPageSize: 5,
  }
)

const tabla_rep_zonas = useDataTable(
  computed(() => tablas.value.guias_por_zona || []),
  {
    searchFields: ['zona_asignada'],
    sortAccessors: {
      zona_asignada: (r) => r.zona_asignada,
      total_guias: (r) => Number(r.total_guias ?? 0),
      tarifa_promedio: (r) => Number(r.tarifa_promedio ?? 0),
      trayectoria_promedio: (r) => Number(r.trayectoria_promedio ?? 0),
    },
    initialSortKey: 'total_guias',
    initialSortDir: 'desc',
    initialPageSize: 5,
  }
)

const tabla_rep_ranking = useDataTable(
  computed(() => tablas.value.ranking_valorados || []),
  {
    searchFields: ['tipo', 'objetivo', 'ultima_evaluacion'],
    sortAccessors: {
      tipo: (r) => r.tipo,
      objetivo: (r) => r.objetivo,
      total_resenas: (r) => Number(r.total_resenas ?? 0),
      promedio_calificacion: (r) => Number(r.promedio_calificacion ?? 0),
      promedio_seguridad: (r) => Number(r.promedio_seguridad ?? 0),
      ultima_evaluacion: (r) => r.ultima_evaluacion,
    },
    initialSortKey: 'promedio_calificacion',
    initialSortDir: 'desc',
    initialPageSize: 5,
  }
)

const tabla_rep_vigentes = useDataTable(
  computed(() => tablas.value.experiencias_vigentes || []),
  {
    searchFields: ['titulo', 'comercio', 'nombre_ruta', 'fecha_vencimiento'],
    sortAccessors: {
      titulo: (r) => r.titulo,
      comercio: (r) => r.comercio,
      nombre_ruta: (r) => r.nombre_ruta,
      precio_neto: (r) => Number(r.precio_neto ?? 0),
      cupos_disponibles_hoy: (r) => Number(r.cupos_disponibles_hoy ?? 0),
      fecha_vencimiento: (r) => r.fecha_vencimiento,
    },
    initialSortKey: 'fecha_vencimiento',
    initialSortDir: 'asc',
    initialPageSize: 5,
  }
)

async function cargarReporte() {
  cargando.value = true
  err_msg.value = ''
  try {
    reporte.value = await getReportesModulo3({
      fecha_inicio: filtros.fecha_inicio,
      fecha_fin: filtros.fecha_fin,
    })
    if (reporte.value?.rol === 'visitante') {
      try {
        insignias.value = await getMisInsignias()
      } catch {
        insignias.value = null
      }
    } else {
      insignias.value = null
    }
  } catch (err) {
    err_msg.value = err.message || 'No se pudieron cargar los reportes.'
  } finally {
    cargando.value = false
  }
}

function limpiarFiltros() {
  filtros.fecha_inicio = ''
  filtros.fecha_fin = ''
  cargarReporte()
}

function escaparCsv(val) {
  if (val === null || val === undefined) return ''
  const texto = String(val).replace(/"/g, '""')
  return /[",\n\r]/.test(texto) ? `"${texto}"` : texto
}

function construirSeccionCsv(titulo, encabezados, filas) {
  const lineas = [escaparCsv(titulo), encabezados.map(escaparCsv).join(',')]
  for (const fila of filas) {
    lineas.push(fila.map(escaparCsv).join(','))
  }
  lineas.push('')
  return lineas.join('\r\n')
}

function exportarCsv() {
  if (!reporte.value) return
  const secciones = []

  if (rol.value === 'visitante') {
    secciones.push(
      construirSeccionCsv(
        'Historial de Credenciales',
        ['Código', 'Hito', 'Fecha', 'Hora', 'Beneficiarios', 'Monto', 'Estado'],
        tabla_rep_cred.sortedRows.value.map((c) => [
          c.codigo,
          c.nombre_hito,
          c.fecha_visita,
          String(c.hora_visita || '').slice(0, 5),
          c.numero_beneficiarios,
          Number(c.monto).toFixed(2),
          c.estado,
        ])
      )
    )
    secciones.push(
      construirSeccionCsv(
        'Resumen de Evaluaciones',
        ['Código', 'Tipo', 'Objetivo', 'Calificación', 'Seguridad', 'Fecha', 'Opinión'],
        tabla_rep_eval.sortedRows.value.map((e) => [
          e.codigo_resena,
          e.tipo,
          e.objetivo,
          e.calificacion,
          e.seguridad_percibida,
          e.fecha_emision,
          e.opinion,
        ])
      )
    )
  } else if (rol.value === 'guia' || rol.value === 'comercio') {
    secciones.push(
      construirSeccionCsv(
        'Desempeño de Experiencias Promocionales',
        ['Título', 'Ruta', 'Precio Neto', 'Cupo Máximo', 'Cupos Disponibles Hoy', 'Vencimiento'],
        tabla_rep_exp.sortedRows.value.map((e) => [
          e.titulo,
          e.nombre_ruta,
          Number(e.precio_neto).toFixed(2),
          e.cupo_maximo,
          e.cupos_disponibles_hoy,
          e.fecha_vencimiento,
        ])
      )
    )
    secciones.push(
      construirSeccionCsv(
        'Últimos Canjes Validados',
        ['Código', 'Hito', 'Visitante', 'Fecha de Canje', 'Beneficiarios', 'Monto'],
        tabla_rep_canjes.sortedRows.value.map((c) => [
          c.codigo,
          c.nombre_hito,
          c.nombre_visitante,
          String(c.fecha_hora_canje || '').replace('T', ' ').slice(0, 16),
          c.numero_beneficiarios,
          Number(c.monto).toFixed(2),
        ])
      )
    )
  } else if (rol.value === 'institucion') {
    secciones.push(
      construirSeccionCsv(
        'Distribución de Guías Certificados por Zona',
        ['Zona Asignada', 'Total Guías', 'Tarifa Promedio ($)', 'Trayectoria Promedio (años)'],
        tabla_rep_zonas.sortedRows.value.map((g) => [
          g.zona_asignada,
          g.total_guias,
          Number(g.tarifa_promedio).toFixed(2),
          g.trayectoria_promedio,
        ])
      )
    )
    secciones.push(
      construirSeccionCsv(
        'Ranking de Rutas e Hitos Mejor Valorados',
        ['Tipo', 'Objetivo', 'Reseñas Verificadas', 'Promedio Estrellas', 'Promedio Seguridad', 'Última Evaluación'],
        tabla_rep_ranking.sortedRows.value.map((r) => [
          r.tipo,
          r.objetivo,
          r.total_resenas,
          Number(r.promedio_calificacion).toFixed(2),
          Number(r.promedio_seguridad).toFixed(2),
          r.ultima_evaluacion,
        ])
      )
    )
    secciones.push(
      construirSeccionCsv(
        'Experiencias Vigentes y Ocupación de Cupos',
        ['Título', 'Comercio', 'Ruta', 'Precio Neto ($)', 'Cupo Máximo', 'Cupos Disponibles Hoy', 'Vencimiento'],
        tabla_rep_vigentes.sortedRows.value.map((e) => [
          e.titulo,
          e.comercio,
          e.nombre_ruta,
          Number(e.precio_neto).toFixed(2),
          e.cupo_maximo,
          e.cupos_disponibles_hoy,
          e.fecha_vencimiento,
        ])
      )
    )
  }

  const contenido = '\uFEFF' + secciones.join('\r\n')
  const blob = new Blob([contenido], { type: 'text/csv;charset=utf-8;' })
  const url = URL.createObjectURL(blob)
  const enlace = document.createElement('a')
  enlace.href = url
  enlace.download = `reporte_${rol.value}_${new Date().toISOString().slice(0, 10)}.csv`
  document.body.appendChild(enlace)
  enlace.click()
  document.body.removeChild(enlace)
  URL.revokeObjectURL(url)
}

function imprimirReporte() {
  window.print()
}

async function cargarMovilidadReportes() {
  const [rRutas, rInc, rMon] = await Promise.allSettled([
    obtener_rutas_fijas(),
    obtener_incidencias(),
    obtener_monitor_transbordo(),
  ])
  if (rRutas.status === 'fulfilled') mov_rutas.value = rRutas.value || []
  if (rInc.status === 'fulfilled') mov_incidencias.value = rInc.value || []
  if (rMon.status === 'fulfilled') mov_alertas_transbordo.value = rMon.value?.alertas || []
}

onMounted(() => {
  cargarReporte()
  cargarMovilidadReportes()
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="reportes"
    ceja_texto="REPORTES Y ESTADÍSTICAS"
    titulo_vista="Resumen de Actividad"
    @navegar="(destino) => emit('navegar', destino)"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <!-- Barra de filtros y acciones -->
    <form class="c no-print" style="padding: 18px; margin-bottom: 20px;" @submit.prevent="cargarReporte">
      <div class="filtros-bar">
        <div>
          <label>Fecha inicio</label>
          <input v-model="filtros.fecha_inicio" type="date" />
        </div>
        <div>
          <label>Fecha fin</label>
          <input v-model="filtros.fecha_fin" type="date" />
        </div>
        <div class="acciones-bar">
          <button type="submit" class="btn r" :disabled="cargando">
            {{ cargando ? 'Actualizando...' : 'Actualizar' }}
          </button>
          <button type="button" class="act" :disabled="cargando" @click="limpiarFiltros">
            Limpiar filtros
          </button>
          <button type="button" class="act" :disabled="!reporte" @click="exportarCsv">
            Exportar CSV
          </button>
          <button type="button" class="act" :disabled="!reporte" @click="imprimirReporte">
            Imprimir / PDF
          </button>
        </div>
      </div>
    </form>

    <!-- Reportes de Jaspersoft en PDF (Módulo 1, Andrés) -->
    <ReportesPdfPanel />

    <div v-if="err_msg" class="alerta_error">{{ err_msg }}</div>
    <div v-else-if="cargando && !reporte" class="c" style="padding: 28px; text-align: center;">
      Cargando indicadores...
    </div>

    <template v-else-if="reporte">
      <!-- ==================== VISITANTE ==================== -->
      <template v-if="rol === 'visitante'">
        <div v-if="insignias" class="c insignia-resumen-card">
          <div class="insignia-resumen-izq">
            <div class="insignia-resumen-medalla" aria-hidden="true">
              <svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <circle cx="12" cy="8" r="6" />
                <path d="M15.477 12.89 17 22l-5-3-5 3 1.523-9.11" />
              </svg>
            </div>
            <div>
              <div class="insignia-resumen-ceja">TÍTULO HONORÍFICO</div>
              <div class="insignia-resumen-titulo">{{ insignias.titulo_honorifico }}</div>
            </div>
          </div>
          <div class="insignia-resumen-der">
            <span class="insignia-resumen-conteo">
              {{ insignias.insignias_desbloqueadas }} de {{ insignias.total_insignias }} insignias obtenidas
            </span>
            <button
              type="button"
              class="act no-print"
              style="padding: 6px 12px; font-size: 12px;"
              @click="emit('navegar', 'perfil')"
            >
              Ver mis insignias →
            </button>
          </div>
        </div>

        <div class="kpi-grid">
          <div class="kpi-card">
            <div class="kpi-label">Credenciales emitidas</div>
            <div class="kpi-valor">{{ kpis.credenciales_emitidas ?? 0 }}</div>
          </div>
          <div class="kpi-card">
            <div class="kpi-label">Credenciales canjeadas</div>
            <div class="kpi-valor">{{ kpis.credenciales_canjeadas ?? 0 }}</div>
          </div>
          <div class="kpi-card">
            <div class="kpi-label">Credenciales canceladas</div>
            <div class="kpi-valor">{{ kpis.credenciales_canceladas ?? 0 }}</div>
          </div>
          <div class="kpi-card">
            <div class="kpi-label">Evaluaciones realizadas</div>
            <div class="kpi-valor">{{ kpis.total_evaluaciones ?? 0 }}</div>
          </div>
        </div>

        <div class="c tabla-bloque">
          <div class="tabla-header-bar">
            <h3 class="titulo-tabla-inline">Historial reciente de credenciales</h3>
            <input
              v-model="tabla_rep_cred.searchQuery.value"
              type="text"
              class="tabla-search no-print"
              placeholder="Buscar por código, hito o estado..."
            />
          </div>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th class="ordenable" @click="tabla_rep_cred.toggleSort('codigo')">Código <span class="sort-ind">{{ tabla_rep_cred.sortIndicator('codigo') }}</span></th>
                <th class="ordenable" @click="tabla_rep_cred.toggleSort('nombre_hito')">Hito <span class="sort-ind">{{ tabla_rep_cred.sortIndicator('nombre_hito') }}</span></th>
                <th class="ordenable" @click="tabla_rep_cred.toggleSort('fecha_visita')">Fecha y hora <span class="sort-ind">{{ tabla_rep_cred.sortIndicator('fecha_visita') }}</span></th>
                <th class="ordenable" @click="tabla_rep_cred.toggleSort('numero_beneficiarios')">Beneficiarios <span class="sort-ind">{{ tabla_rep_cred.sortIndicator('numero_beneficiarios') }}</span></th>
                <th class="ordenable" @click="tabla_rep_cred.toggleSort('monto')">Monto <span class="sort-ind">{{ tabla_rep_cred.sortIndicator('monto') }}</span></th>
                <th class="ordenable" @click="tabla_rep_cred.toggleSort('estado')">Estado <span class="sort-ind">{{ tabla_rep_cred.sortIndicator('estado') }}</span></th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tabla_rep_cred.paginatedRows.value.length">
                <td colspan="6" class="celda-centro">Sin credenciales registradas en el período.</td>
              </tr>
              <tr v-for="c in tabla_rep_cred.paginatedRows.value" :key="c.codigo">
                <td><code class="codigo-badge">{{ c.codigo }}</code></td>
                <td>{{ c.nombre_hito }}</td>
                <td>{{ c.fecha_visita }} · {{ String(c.hora_visita || '').slice(0, 5) }}</td>
                <td>{{ c.numero_beneficiarios }}</td>
                <td>$ {{ Number(c.monto).toFixed(2) }}</td>
                <td><span class="chip-mini">{{ c.estado }}</span></td>
              </tr>
            </tbody>
          </table>
          <TablePagination
            :page="tabla_rep_cred.page.value"
            :page-size="tabla_rep_cred.pageSize.value"
            :total-items="tabla_rep_cred.totalItems.value"
            :total-pages="tabla_rep_cred.totalPages.value"
            :start-item="tabla_rep_cred.startItem.value"
            :end-item="tabla_rep_cred.endItem.value"
            @update:page="(p) => (tabla_rep_cred.page.value = p)"
            @update:page-size="(s) => (tabla_rep_cred.pageSize.value = s)"
          />
        </div>

        <div class="c tabla-bloque">
          <div class="tabla-header-bar">
            <h3 class="titulo-tabla-inline">Resumen de mis evaluaciones</h3>
            <input
              v-model="tabla_rep_eval.searchQuery.value"
              type="text"
              class="tabla-search no-print"
              placeholder="Buscar por ruta, hito u opinión..."
            />
          </div>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th class="ordenable" @click="tabla_rep_eval.toggleSort('fecha_emision')">Fecha <span class="sort-ind">{{ tabla_rep_eval.sortIndicator('fecha_emision') }}</span></th>
                <th class="ordenable" @click="tabla_rep_eval.toggleSort('tipo')">Tipo <span class="sort-ind">{{ tabla_rep_eval.sortIndicator('tipo') }}</span></th>
                <th class="ordenable" @click="tabla_rep_eval.toggleSort('objetivo')">Objetivo <span class="sort-ind">{{ tabla_rep_eval.sortIndicator('objetivo') }}</span></th>
                <th class="ordenable" @click="tabla_rep_eval.toggleSort('calificacion')">Calificación <span class="sort-ind">{{ tabla_rep_eval.sortIndicator('calificacion') }}</span></th>
                <th class="ordenable" @click="tabla_rep_eval.toggleSort('seguridad_percibida')">Seguridad <span class="sort-ind">{{ tabla_rep_eval.sortIndicator('seguridad_percibida') }}</span></th>
                <th>Opinión</th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tabla_rep_eval.paginatedRows.value.length">
                <td colspan="6" class="celda-centro">Sin evaluaciones registradas en el período.</td>
              </tr>
              <tr v-for="e in tabla_rep_eval.paginatedRows.value" :key="e.codigo_resena">
                <td style="white-space: nowrap;">{{ e.fecha_emision }}</td>
                <td><span class="chip-mini azul">{{ e.tipo }}</span></td>
                <td><strong>{{ e.objetivo }}</strong></td>
                <td><strong>{{ e.calificacion }} / 5 ★</strong></td>
                <td>{{ e.seguridad_percibida }} / 5</td>
                <td>{{ e.opinion }}</td>
              </tr>
            </tbody>
          </table>
          <TablePagination
            :page="tabla_rep_eval.page.value"
            :page-size="tabla_rep_eval.pageSize.value"
            :total-items="tabla_rep_eval.totalItems.value"
            :total-pages="tabla_rep_eval.totalPages.value"
            :start-item="tabla_rep_eval.startItem.value"
            :end-item="tabla_rep_eval.endItem.value"
            @update:page="(p) => (tabla_rep_eval.page.value = p)"
            @update:page-size="(s) => (tabla_rep_eval.pageSize.value = s)"
          />
        </div>
      </template>

      <!-- ==================== GUÍA Y COMERCIO ==================== -->
      <template v-else-if="rol === 'guia' || rol === 'comercio'">
        <div class="kpi-grid">
          <div class="kpi-card">
            <div class="kpi-label">Experiencias asignadas</div>
            <div class="kpi-valor">{{ kpis.total_experiencias ?? 0 }}</div>
          </div>
          <div class="kpi-card">
            <div class="kpi-label">Vigentes hoy</div>
            <div class="kpi-valor">{{ kpis.experiencias_vigentes_hoy ?? 0 }}</div>
          </div>
          <div class="kpi-card">
            <div class="kpi-label">Cupos disponibles hoy</div>
            <div class="kpi-valor">{{ kpis.cupos_disponibles_hoy ?? 0 }}</div>
          </div>
          <div class="kpi-card">
            <div class="kpi-label">Credenciales canjeadas</div>
            <div class="kpi-valor">{{ kpis.credenciales_canjeadas ?? 0 }}</div>
          </div>
        </div>

        <div class="c tabla-bloque">
          <div class="tabla-header-bar">
            <h3 class="titulo-tabla-inline">Desempeño de experiencias promocionales</h3>
            <input
              v-model="tabla_rep_exp.searchQuery.value"
              type="text"
              class="tabla-search no-print"
              placeholder="Buscar por título o ruta..."
            />
          </div>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th class="ordenable" @click="tabla_rep_exp.toggleSort('titulo')">Experiencia <span class="sort-ind">{{ tabla_rep_exp.sortIndicator('titulo') }}</span></th>
                <th class="ordenable" @click="tabla_rep_exp.toggleSort('nombre_ruta')">Ruta <span class="sort-ind">{{ tabla_rep_exp.sortIndicator('nombre_ruta') }}</span></th>
                <th class="ordenable" @click="tabla_rep_exp.toggleSort('precio_neto')">Precio neto <span class="sort-ind">{{ tabla_rep_exp.sortIndicator('precio_neto') }}</span></th>
                <th class="ordenable" @click="tabla_rep_exp.toggleSort('cupos_disponibles_hoy')">Cupos hoy / Máx. <span class="sort-ind">{{ tabla_rep_exp.sortIndicator('cupos_disponibles_hoy') }}</span></th>
                <th class="ordenable" @click="tabla_rep_exp.toggleSort('fecha_vencimiento')">Vigencia <span class="sort-ind">{{ tabla_rep_exp.sortIndicator('fecha_vencimiento') }}</span></th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tabla_rep_exp.paginatedRows.value.length">
                <td colspan="5" class="celda-centro">No tienes experiencias registradas en el período.</td>
              </tr>
              <tr v-for="e in tabla_rep_exp.paginatedRows.value" :key="e.id_expprom">
                <td><strong>{{ e.titulo }}</strong></td>
                <td>{{ e.nombre_ruta }}</td>
                <td><strong style="color: #0B54B8;">$ {{ Number(e.precio_neto).toFixed(2) }}</strong></td>
                <td><strong>{{ e.cupos_disponibles_hoy }}</strong> / {{ e.cupo_maximo }}</td>
                <td>{{ e.fecha_activacion }} al {{ e.fecha_vencimiento }}</td>
              </tr>
            </tbody>
          </table>
          <TablePagination
            :page="tabla_rep_exp.page.value"
            :page-size="tabla_rep_exp.pageSize.value"
            :total-items="tabla_rep_exp.totalItems.value"
            :total-pages="tabla_rep_exp.totalPages.value"
            :start-item="tabla_rep_exp.startItem.value"
            :end-item="tabla_rep_exp.endItem.value"
            @update:page="(p) => (tabla_rep_exp.page.value = p)"
            @update:page-size="(s) => (tabla_rep_exp.pageSize.value = s)"
          />
        </div>

        <div class="c tabla-bloque">
          <div class="tabla-header-bar">
            <h3 class="titulo-tabla-inline">Últimos canjes validados</h3>
            <input
              v-model="tabla_rep_canjes.searchQuery.value"
              type="text"
              class="tabla-search no-print"
              placeholder="Buscar por código, hito o visitante..."
            />
          </div>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th class="ordenable" @click="tabla_rep_canjes.toggleSort('codigo')">Código <span class="sort-ind">{{ tabla_rep_canjes.sortIndicator('codigo') }}</span></th>
                <th class="ordenable" @click="tabla_rep_canjes.toggleSort('nombre_hito')">Hito <span class="sort-ind">{{ tabla_rep_canjes.sortIndicator('nombre_hito') }}</span></th>
                <th class="ordenable" @click="tabla_rep_canjes.toggleSort('nombre_visitante')">Visitante <span class="sort-ind">{{ tabla_rep_canjes.sortIndicator('nombre_visitante') }}</span></th>
                <th class="ordenable" @click="tabla_rep_canjes.toggleSort('fecha_hora_canje')">Fecha de canje <span class="sort-ind">{{ tabla_rep_canjes.sortIndicator('fecha_hora_canje') }}</span></th>
                <th class="ordenable" @click="tabla_rep_canjes.toggleSort('numero_beneficiarios')">Beneficiarios <span class="sort-ind">{{ tabla_rep_canjes.sortIndicator('numero_beneficiarios') }}</span></th>
                <th class="ordenable" @click="tabla_rep_canjes.toggleSort('monto')">Monto <span class="sort-ind">{{ tabla_rep_canjes.sortIndicator('monto') }}</span></th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tabla_rep_canjes.paginatedRows.value.length">
                <td colspan="6" class="celda-centro">No hay canjes validados en el período.</td>
              </tr>
              <tr v-for="c in tabla_rep_canjes.paginatedRows.value" :key="c.codigo">
                <td><code class="codigo-badge">{{ c.codigo }}</code></td>
                <td>{{ c.nombre_hito }}</td>
                <td>{{ c.nombre_visitante }}</td>
                <td>{{ String(c.fecha_hora_canje || '').replace('T', ' ').slice(0, 16) }}</td>
                <td>{{ c.numero_beneficiarios }}</td>
                <td>$ {{ Number(c.monto).toFixed(2) }}</td>
              </tr>
            </tbody>
          </table>
          <TablePagination
            :page="tabla_rep_canjes.page.value"
            :page-size="tabla_rep_canjes.pageSize.value"
            :total-items="tabla_rep_canjes.totalItems.value"
            :total-pages="tabla_rep_canjes.totalPages.value"
            :start-item="tabla_rep_canjes.startItem.value"
            :end-item="tabla_rep_canjes.endItem.value"
            @update:page="(p) => (tabla_rep_canjes.page.value = p)"
            @update:page-size="(s) => (tabla_rep_canjes.pageSize.value = s)"
          />
        </div>
      </template>

      <!-- ==================== INSTITUCIÓN ==================== -->
      <template v-else-if="rol === 'institucion'">
        <div class="kpi-grid">
          <div class="kpi-card">
            <div class="kpi-label">Usuarios registrados</div>
            <div class="kpi-valor">{{ kpis.total_usuarios ?? 0 }}</div>
            <div class="kpi-sub">
              {{ kpis.total_visitantes }} visitantes · {{ kpis.total_guias }} guías ·
              {{ kpis.total_comercios }} comercios · {{ kpis.total_instituciones }} instituciones
            </div>
          </div>
          <div class="kpi-card">
            <div class="kpi-label">Experiencias activas hoy</div>
            <div class="kpi-valor">{{ kpis.experiencias_activas ?? 0 }}</div>
          </div>
          <div class="kpi-card">
            <div class="kpi-label">Credenciales ({{ kpis.credenciales?.total ?? 0 }})</div>
            <div class="kpi-valor" style="font-size: 18px;">
              {{ kpis.credenciales?.canjeado ?? 0 }} canjeadas
            </div>
            <div class="kpi-sub">
              {{ kpis.credenciales?.emitido ?? 0 }} emitidas · {{ kpis.credenciales?.cancelado ?? 0 }} canceladas ·
              {{ kpis.credenciales?.vencido ?? 0 }} vencidas
            </div>
          </div>
          <div class="kpi-card">
            <div class="kpi-label">Satisfacción y seguridad</div>
            <div class="kpi-valor">
              {{ kpis.promedio_calificacion !== null && kpis.promedio_calificacion !== undefined ? `${Number(kpis.promedio_calificacion).toFixed(2)} ★` : '—' }}
            </div>
            <div class="kpi-sub">
              Seguridad: {{ kpis.promedio_seguridad !== null && kpis.promedio_seguridad !== undefined ? `${Number(kpis.promedio_seguridad).toFixed(2)} / 5` : '—' }}
              ({{ kpis.total_evaluaciones ?? 0 }} reseñas)
            </div>
          </div>
        </div>

        <div class="c tabla-bloque">
          <div class="tabla-header-bar">
            <h3 class="titulo-tabla-inline">Distribución de guías certificados por zona</h3>
            <input
              v-model="tabla_rep_zonas.searchQuery.value"
              type="text"
              class="tabla-search no-print"
              placeholder="Buscar zona..."
            />
          </div>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th class="ordenable" @click="tabla_rep_zonas.toggleSort('zona_asignada')">Zona asignada <span class="sort-ind">{{ tabla_rep_zonas.sortIndicator('zona_asignada') }}</span></th>
                <th class="ordenable" @click="tabla_rep_zonas.toggleSort('total_guias')">Guías registrados <span class="sort-ind">{{ tabla_rep_zonas.sortIndicator('total_guias') }}</span></th>
                <th class="ordenable" @click="tabla_rep_zonas.toggleSort('tarifa_promedio')">Tarifa horaria promedio <span class="sort-ind">{{ tabla_rep_zonas.sortIndicator('tarifa_promedio') }}</span></th>
                <th class="ordenable" @click="tabla_rep_zonas.toggleSort('trayectoria_promedio')">Trayectoria promedio <span class="sort-ind">{{ tabla_rep_zonas.sortIndicator('trayectoria_promedio') }}</span></th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tabla_rep_zonas.paginatedRows.value.length">
                <td colspan="4" class="celda-centro">Sin zonas registradas.</td>
              </tr>
              <tr v-for="g in tabla_rep_zonas.paginatedRows.value" :key="g.zona_asignada">
                <td><strong>{{ g.zona_asignada }}</strong></td>
                <td>{{ g.total_guias }}</td>
                <td>$ {{ Number(g.tarifa_promedio).toFixed(2) }}</td>
                <td>{{ g.trayectoria_promedio }} años</td>
              </tr>
            </tbody>
          </table>
          <TablePagination
            :page="tabla_rep_zonas.page.value"
            :page-size="tabla_rep_zonas.pageSize.value"
            :total-items="tabla_rep_zonas.totalItems.value"
            :total-pages="tabla_rep_zonas.totalPages.value"
            :start-item="tabla_rep_zonas.startItem.value"
            :end-item="tabla_rep_zonas.endItem.value"
            @update:page="(p) => (tabla_rep_zonas.page.value = p)"
            @update:page-size="(s) => (tabla_rep_zonas.pageSize.value = s)"
          />
        </div>

        <div class="c tabla-bloque">
          <div class="tabla-header-bar">
            <h3 class="titulo-tabla-inline">Ranking de rutas e hitos mejor valorados</h3>
            <input
              v-model="tabla_rep_ranking.searchQuery.value"
              type="text"
              class="tabla-search no-print"
              placeholder="Buscar ruta, hito o tipo..."
            />
          </div>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th class="ordenable" @click="tabla_rep_ranking.toggleSort('tipo')">Tipo <span class="sort-ind">{{ tabla_rep_ranking.sortIndicator('tipo') }}</span></th>
                <th class="ordenable" @click="tabla_rep_ranking.toggleSort('objetivo')">Objetivo <span class="sort-ind">{{ tabla_rep_ranking.sortIndicator('objetivo') }}</span></th>
                <th class="ordenable" @click="tabla_rep_ranking.toggleSort('total_resenas')">Reseñas verificadas <span class="sort-ind">{{ tabla_rep_ranking.sortIndicator('total_resenas') }}</span></th>
                <th class="ordenable" @click="tabla_rep_ranking.toggleSort('promedio_calificacion')">Calificación promedio <span class="sort-ind">{{ tabla_rep_ranking.sortIndicator('promedio_calificacion') }}</span></th>
                <th class="ordenable" @click="tabla_rep_ranking.toggleSort('promedio_seguridad')">Seguridad promedio <span class="sort-ind">{{ tabla_rep_ranking.sortIndicator('promedio_seguridad') }}</span></th>
                <th class="ordenable" @click="tabla_rep_ranking.toggleSort('ultima_evaluacion')">Última evaluación <span class="sort-ind">{{ tabla_rep_ranking.sortIndicator('ultima_evaluacion') }}</span></th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tabla_rep_ranking.paginatedRows.value.length">
                <td colspan="6" class="celda-centro">Sin evaluaciones verificadas en el período.</td>
              </tr>
              <tr v-for="r in tabla_rep_ranking.paginatedRows.value" :key="`${r.tipo}-${r.objetivo}`">
                <td><span class="chip-mini azul">{{ r.tipo }}</span></td>
                <td><strong>{{ r.objetivo }}</strong></td>
                <td>{{ r.total_resenas }}</td>
                <td><strong>{{ Number(r.promedio_calificacion).toFixed(2) }} ★</strong></td>
                <td>{{ Number(r.promedio_seguridad).toFixed(2) }} / 5</td>
                <td>{{ r.ultima_evaluacion }}</td>
              </tr>
            </tbody>
          </table>
          <TablePagination
            :page="tabla_rep_ranking.page.value"
            :page-size="tabla_rep_ranking.pageSize.value"
            :total-items="tabla_rep_ranking.totalItems.value"
            :total-pages="tabla_rep_ranking.totalPages.value"
            :start-item="tabla_rep_ranking.startItem.value"
            :end-item="tabla_rep_ranking.endItem.value"
            @update:page="(p) => (tabla_rep_ranking.page.value = p)"
            @update:page-size="(s) => (tabla_rep_ranking.pageSize.value = s)"
          />
        </div>

        <div class="c tabla-bloque">
          <div class="tabla-header-bar">
            <h3 class="titulo-tabla-inline">Experiencias promocionales vigentes y ocupación de cupos</h3>
            <input
              v-model="tabla_rep_vigentes.searchQuery.value"
              type="text"
              class="tabla-search no-print"
              placeholder="Buscar experiencia, comercio o ruta..."
            />
          </div>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th class="ordenable" @click="tabla_rep_vigentes.toggleSort('titulo')">Experiencia <span class="sort-ind">{{ tabla_rep_vigentes.sortIndicator('titulo') }}</span></th>
                <th class="ordenable" @click="tabla_rep_vigentes.toggleSort('comercio')">Comercio aliado <span class="sort-ind">{{ tabla_rep_vigentes.sortIndicator('comercio') }}</span></th>
                <th class="ordenable" @click="tabla_rep_vigentes.toggleSort('nombre_ruta')">Ruta <span class="sort-ind">{{ tabla_rep_vigentes.sortIndicator('nombre_ruta') }}</span></th>
                <th class="ordenable" @click="tabla_rep_vigentes.toggleSort('precio_neto')">Precio neto <span class="sort-ind">{{ tabla_rep_vigentes.sortIndicator('precio_neto') }}</span></th>
                <th class="ordenable" @click="tabla_rep_vigentes.toggleSort('cupos_disponibles_hoy')">Cupos disponibles hoy <span class="sort-ind">{{ tabla_rep_vigentes.sortIndicator('cupos_disponibles_hoy') }}</span></th>
                <th class="ordenable" @click="tabla_rep_vigentes.toggleSort('fecha_vencimiento')">Vencimiento <span class="sort-ind">{{ tabla_rep_vigentes.sortIndicator('fecha_vencimiento') }}</span></th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tabla_rep_vigentes.paginatedRows.value.length">
                <td colspan="6" class="celda-centro">No hay experiencias vigentes hoy.</td>
              </tr>
              <tr v-for="e in tabla_rep_vigentes.paginatedRows.value" :key="e.id_expprom">
                <td><strong>{{ e.titulo }}</strong></td>
                <td>{{ e.comercio }}</td>
                <td>{{ e.nombre_ruta }}</td>
                <td><strong>$ {{ Number(e.precio_neto).toFixed(2) }}</strong></td>
                <td><strong>{{ e.cupos_disponibles_hoy }}</strong> / {{ e.cupo_maximo }}</td>
                <td>{{ e.fecha_vencimiento }}</td>
              </tr>
            </tbody>
          </table>
          <TablePagination
            :page="tabla_rep_vigentes.page.value"
            :page-size="tabla_rep_vigentes.pageSize.value"
            :total-items="tabla_rep_vigentes.totalItems.value"
            :total-pages="tabla_rep_vigentes.totalPages.value"
            :start-item="tabla_rep_vigentes.startItem.value"
            :end-item="tabla_rep_vigentes.endItem.value"
            @update:page="(p) => (tabla_rep_vigentes.page.value = p)"
            @update:page-size="(s) => (tabla_rep_vigentes.pageSize.value = s)"
          />
        </div>
      </template>
    </template>

    <!-- Reportes de Movilidad (Módulo 2) -->
    <div style="margin-top: 24px;">
      <div class="c" style="padding: 18px; margin-bottom: 18px;">
        <div class="tabla-header">
          <div>
            <h3 style="margin: 0;">Reporte de Rutas Fijas y Semáforo de Seguridad</h3>
            <small style="color: #7c6a58;">
              Paradas bloqueadas por cierre vial: <b>{{ mov_alertas_transbordo.length }}</b>
            </small>
          </div>
          <input
            v-model="tabla_mov_rutas.searchQuery.value"
            type="text"
            class="no-print"
            placeholder="Buscar ruta, estado, semáforo..."
          />
        </div>
        <table class="tabla-datos">
          <thead>
            <tr>
              <th class="ordenable" @click="tabla_mov_rutas.toggleSort('nombre')">Ruta <span class="sort-ind">{{ tabla_mov_rutas.sortIndicator('nombre') }}</span></th>
              <th class="ordenable" @click="tabla_mov_rutas.toggleSort('estado_origen')">Origen <span class="sort-ind">{{ tabla_mov_rutas.sortIndicator('estado_origen') }}</span></th>
              <th class="ordenable" @click="tabla_mov_rutas.toggleSort('dificultad')">Dificultad <span class="sort-ind">{{ tabla_mov_rutas.sortIndicator('dificultad') }}</span></th>
              <th class="ordenable" @click="tabla_mov_rutas.toggleSort('semaforo')">Semáforo <span class="sort-ind">{{ tabla_mov_rutas.sortIndicator('semaforo') }}</span></th>
              <th class="ordenable" @click="tabla_mov_rutas.toggleSort('incidencias_activas')">Incidencias Activas <span class="sort-ind">{{ tabla_mov_rutas.sortIndicator('incidencias_activas') }}</span></th>
              <th class="ordenable" @click="tabla_mov_rutas.toggleSort('promedio_seguridad')">Seguridad Prom. <span class="sort-ind">{{ tabla_mov_rutas.sortIndicator('promedio_seguridad') }}</span></th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="!tabla_mov_rutas.paginatedRows.value.length">
              <td colspan="6" class="celda-centro">Sin rutas registradas.</td>
            </tr>
            <tr v-for="r in tabla_mov_rutas.paginatedRows.value" :key="r.id">
              <td><strong>{{ r.nombre }}</strong></td>
              <td>{{ r.municipio_origen }}, {{ r.estado_origen }}</td>
              <td>{{ r.dificultad }}</td>
              <td><strong>{{ r.semaforo || 'Verde' }}</strong></td>
              <td>{{ r.incidencias_activas ?? 0 }}</td>
              <td>{{ r.promedio_seguridad != null ? `${r.promedio_seguridad} / 5` : 'Sin reseñas' }}</td>
            </tr>
          </tbody>
        </table>
        <TablePagination
          :page="tabla_mov_rutas.page.value"
          :page-size="tabla_mov_rutas.pageSize.value"
          :total-items="tabla_mov_rutas.totalItems.value"
          :total-pages="tabla_mov_rutas.totalPages.value"
          :start-item="tabla_mov_rutas.startItem.value"
          :end-item="tabla_mov_rutas.endItem.value"
          @update:page="(p) => (tabla_mov_rutas.page.value = p)"
          @update:page-size="(s) => (tabla_mov_rutas.pageSize.value = s)"
        />
      </div>

      <div class="c" style="padding: 18px;">
        <div class="tabla-header">
          <h3 style="margin: 0;">Reporte de Incidencias en Vías e Hitos</h3>
          <input
            v-model="tabla_mov_inc.searchQuery.value"
            type="text"
            class="no-print"
            placeholder="Buscar elemento, severidad, estado..."
          />
        </div>
        <table class="tabla-datos">
          <thead>
            <tr>
              <th class="ordenable" @click="tabla_mov_inc.toggleSort('id')">N.º <span class="sort-ind">{{ tabla_mov_inc.sortIndicator('id') }}</span></th>
              <th class="ordenable" @click="tabla_mov_inc.toggleSort('elemento')">Elemento <span class="sort-ind">{{ tabla_mov_inc.sortIndicator('elemento') }}</span></th>
              <th class="ordenable" @click="tabla_mov_inc.toggleSort('tipo_afectado')">Tipo <span class="sort-ind">{{ tabla_mov_inc.sortIndicator('tipo_afectado') }}</span></th>
              <th class="ordenable" @click="tabla_mov_inc.toggleSort('severidad')">Severidad <span class="sort-ind">{{ tabla_mov_inc.sortIndicator('severidad') }}</span></th>
              <th class="ordenable" @click="tabla_mov_inc.toggleSort('estado')">Estado <span class="sort-ind">{{ tabla_mov_inc.sortIndicator('estado') }}</span></th>
              <th class="ordenable" @click="tabla_mov_inc.toggleSort('fecha_estimada_resolucion')">Resolución Est. <span class="sort-ind">{{ tabla_mov_inc.sortIndicator('fecha_estimada_resolucion') }}</span></th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="!tabla_mov_inc.paginatedRows.value.length">
              <td colspan="6" class="celda-centro">Sin incidencias registradas.</td>
            </tr>
            <tr v-for="i in tabla_mov_inc.paginatedRows.value" :key="i.id">
              <td><strong>#{{ i.id }}</strong></td>
              <td>{{ i.elemento }}</td>
              <td>{{ i.tipo_afectado }}</td>
              <td>{{ i.severidad }}</td>
              <td>{{ i.estado }}</td>
              <td>{{ i.fecha_estimada_resolucion || '—' }}</td>
            </tr>
          </tbody>
        </table>
        <TablePagination
          :page="tabla_mov_inc.page.value"
          :page-size="tabla_mov_inc.pageSize.value"
          :total-items="tabla_mov_inc.totalItems.value"
          :total-pages="tabla_mov_inc.totalPages.value"
          :start-item="tabla_mov_inc.startItem.value"
          :end-item="tabla_mov_inc.endItem.value"
          @update:page="(p) => (tabla_mov_inc.page.value = p)"
          @update:page-size="(s) => (tabla_mov_inc.pageSize.value = s)"
        />
      </div>
    </div>
  </FrameShell>
</template>

<style scoped>
.filtros-bar {
  display: grid;
  grid-template-columns: 1fr 1fr 2fr;
  gap: 14px;
  align-items: end;
}
@media (max-width: 860px) {
  .filtros-bar {
    grid-template-columns: 1fr;
  }
}
.acciones-bar {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  justify-content: flex-end;
}
.kpi-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 14px;
  margin-bottom: 20px;
}
@media (max-width: 860px) {
  .kpi-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
.kpi-card {
  background: #faf6f0;
  border: 1px solid #e7dac8;
  border-radius: 10px;
  padding: 16px;
}
.kpi-label {
  font-size: 12px;
  font-weight: 700;
  color: #8a6a52;
}
.kpi-valor {
  font-size: 26px;
  font-weight: 800;
  color: #4A240A;
  margin-top: 4px;
}
.kpi-sub {
  font-size: 11px;
  color: #6b4e3d;
  margin-top: 6px;
}
.tabla-bloque {
  padding: 0;
  overflow-x: auto;
  margin-bottom: 20px;
}
.tabla-header-bar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  flex-wrap: wrap;
  gap: 10px;
  padding: 12px 16px;
  border-bottom: 1px solid #efe7dc;
}
.titulo-tabla-inline {
  margin: 0;
  font-size: 16px;
}
.tabla-search {
  width: 260px !important;
  max-width: 100%;
  padding: 6px 10px !important;
  font-size: 12px !important;
}
.tabla-datos th.ordenable {
  cursor: pointer;
  user-select: none;
}
.tabla-datos th.ordenable:hover {
  background: #f2e8da;
}
.sort-ind {
  font-size: 11px;
  color: #8a6a52;
  margin-left: 3px;
}
.tabla-datos {
  width: 100%;
  border-collapse: collapse;
  font-size: 13px;
}
.tabla-datos th,
.tabla-datos td {
  padding: 11px 14px;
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
.celda-centro {
  text-align: center !important;
  padding: 24px !important;
  color: #8a6a52;
}
.codigo-badge {
  background: #eef4ff;
  color: #0B54B8;
  padding: 3px 8px;
  border-radius: 6px;
  font-weight: 700;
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
.insignia-resumen-card {
  display: flex;
  justify-content: space-between;
  align-items: center;
  flex-wrap: wrap;
  gap: 14px;
  padding: 16px 20px;
  margin-bottom: 18px;
  background: linear-gradient(135deg, #f3f8ff 0%, #fffaf0 100%);
  border: 1.5px solid #d5e4ff;
  border-left: 5px solid #0B54B8;
}
.insignia-resumen-izq {
  display: flex;
  align-items: center;
  gap: 12px;
}
.insignia-resumen-medalla {
  width: 42px;
  height: 42px;
  border-radius: 50%;
  background: #0B54B8;
  color: #F7AA2B;
  border: 2px solid #F7AA2B;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}
.insignia-resumen-ceja {
  font-size: 10px;
  font-weight: 800;
  letter-spacing: 0.08em;
  color: #6b7f9e;
}
.insignia-resumen-titulo {
  font-size: 18px;
  font-weight: 800;
  color: #0B54B8;
}
.insignia-resumen-der {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 10px;
}
.insignia-resumen-conteo {
  background: #fff3d6;
  color: #8a5300;
  border: 1px solid #F7AA2B;
  border-radius: 999px;
  padding: 5px 12px;
  font-size: 12px;
  font-weight: 800;
}
@media print {
  .no-print {
    display: none !important;
  }
}
</style>
