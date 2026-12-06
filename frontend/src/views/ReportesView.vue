<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import { getReportesModulo3 } from '../services/api.js'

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
const cargando = ref(false)
const err_msg = ref('')

const rol = computed(() => reporte.value?.rol || '')
const kpis = computed(() => reporte.value?.kpis || {})
const tablas = computed(() => reporte.value?.tablas || {})

async function cargarReporte() {
  cargando.value = true
  err_msg.value = ''
  try {
    reporte.value = await getReportesModulo3({
      fecha_inicio: filtros.fecha_inicio,
      fecha_fin: filtros.fecha_fin,
    })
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
        (tablas.value.historial_credenciales || []).map((c) => [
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
        (tablas.value.resumen_evaluaciones || []).map((e) => [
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
        (tablas.value.desempeno_experiencias || []).map((e) => [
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
        (tablas.value.ultimos_canjes || []).map((c) => [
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
        (tablas.value.guias_por_zona || []).map((g) => [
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
        (tablas.value.ranking_valorados || []).map((r) => [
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
        (tablas.value.experiencias_vigentes || []).map((e) => [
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

onMounted(cargarReporte)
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

    <div v-if="err_msg" class="alerta_error">{{ err_msg }}</div>
    <div v-else-if="cargando && !reporte" class="c" style="padding: 28px; text-align: center;">
      Cargando indicadores...
    </div>

    <template v-else-if="reporte">
      <!-- ==================== VISITANTE ==================== -->
      <template v-if="rol === 'visitante'">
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
          <h3 class="titulo-tabla">Historial reciente de credenciales</h3>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th>Código</th>
                <th>Hito</th>
                <th>Fecha y hora</th>
                <th>Beneficiarios</th>
                <th>Monto</th>
                <th>Estado</th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tablas.historial_credenciales?.length">
                <td colspan="6" class="celda-centro">Sin credenciales registradas en el período.</td>
              </tr>
              <tr v-for="c in tablas.historial_credenciales || []" :key="c.codigo">
                <td><code class="codigo-badge">{{ c.codigo }}</code></td>
                <td>{{ c.nombre_hito }}</td>
                <td>{{ c.fecha_visita }} · {{ String(c.hora_visita || '').slice(0, 5) }}</td>
                <td>{{ c.numero_beneficiarios }}</td>
                <td>$ {{ Number(c.monto).toFixed(2) }}</td>
                <td><span class="chip-mini">{{ c.estado }}</span></td>
              </tr>
            </tbody>
          </table>
        </div>

        <div class="c tabla-bloque">
          <h3 class="titulo-tabla">Resumen de mis evaluaciones</h3>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th>Fecha</th>
                <th>Tipo</th>
                <th>Objetivo</th>
                <th>Calificación</th>
                <th>Seguridad</th>
                <th>Opinión</th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tablas.resumen_evaluaciones?.length">
                <td colspan="6" class="celda-centro">Sin evaluaciones registradas en el período.</td>
              </tr>
              <tr v-for="e in tablas.resumen_evaluaciones || []" :key="e.codigo_resena">
                <td style="white-space: nowrap;">{{ e.fecha_emision }}</td>
                <td><span class="chip-mini azul">{{ e.tipo }}</span></td>
                <td><strong>{{ e.objetivo }}</strong></td>
                <td><strong>{{ e.calificacion }} / 5 ★</strong></td>
                <td>{{ e.seguridad_percibida }} / 5</td>
                <td>{{ e.opinion }}</td>
              </tr>
            </tbody>
          </table>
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
          <h3 class="titulo-tabla">Desempeño de experiencias promocionales</h3>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th>Experiencia</th>
                <th>Ruta</th>
                <th>Precio neto</th>
                <th>Cupos hoy / Máx.</th>
                <th>Vigencia</th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tablas.desempeno_experiencias?.length">
                <td colspan="5" class="celda-centro">No tienes experiencias registradas en el período.</td>
              </tr>
              <tr v-for="e in tablas.desempeno_experiencias || []" :key="e.id_expprom">
                <td><strong>{{ e.titulo }}</strong></td>
                <td>{{ e.nombre_ruta }}</td>
                <td><strong style="color: #0B54B8;">$ {{ Number(e.precio_neto).toFixed(2) }}</strong></td>
                <td><strong>{{ e.cupos_disponibles_hoy }}</strong> / {{ e.cupo_maximo }}</td>
                <td>{{ e.fecha_activacion }} al {{ e.fecha_vencimiento }}</td>
              </tr>
            </tbody>
          </table>
        </div>

        <div class="c tabla-bloque">
          <h3 class="titulo-tabla">Últimos canjes validados</h3>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th>Código</th>
                <th>Hito</th>
                <th>Visitante</th>
                <th>Fecha de canje</th>
                <th>Beneficiarios</th>
                <th>Monto</th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tablas.ultimos_canjes?.length">
                <td colspan="6" class="celda-centro">No hay canjes validados en el período.</td>
              </tr>
              <tr v-for="c in tablas.ultimos_canjes || []" :key="c.codigo">
                <td><code class="codigo-badge">{{ c.codigo }}</code></td>
                <td>{{ c.nombre_hito }}</td>
                <td>{{ c.nombre_visitante }}</td>
                <td>{{ String(c.fecha_hora_canje || '').replace('T', ' ').slice(0, 16) }}</td>
                <td>{{ c.numero_beneficiarios }}</td>
                <td>$ {{ Number(c.monto).toFixed(2) }}</td>
              </tr>
            </tbody>
          </table>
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
          <h3 class="titulo-tabla">Distribución de guías certificados por zona</h3>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th>Zona asignada</th>
                <th>Guías registrados</th>
                <th>Tarifa horaria promedio</th>
                <th>Trayectoria promedio</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="g in tablas.guias_por_zona || []" :key="g.zona_asignada">
                <td><strong>{{ g.zona_asignada }}</strong></td>
                <td>{{ g.total_guias }}</td>
                <td>$ {{ Number(g.tarifa_promedio).toFixed(2) }}</td>
                <td>{{ g.trayectoria_promedio }} años</td>
              </tr>
            </tbody>
          </table>
        </div>

        <div class="c tabla-bloque">
          <h3 class="titulo-tabla">Ranking de rutas e hitos mejor valorados</h3>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th>Tipo</th>
                <th>Objetivo</th>
                <th>Reseñas verificadas</th>
                <th>Calificación promedio</th>
                <th>Seguridad promedio</th>
                <th>Última evaluación</th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tablas.ranking_valorados?.length">
                <td colspan="6" class="celda-centro">Sin evaluaciones verificadas en el período.</td>
              </tr>
              <tr v-for="r in tablas.ranking_valorados || []" :key="`${r.tipo}-${r.objetivo}`">
                <td><span class="chip-mini azul">{{ r.tipo }}</span></td>
                <td><strong>{{ r.objetivo }}</strong></td>
                <td>{{ r.total_resenas }}</td>
                <td><strong>{{ Number(r.promedio_calificacion).toFixed(2) }} ★</strong></td>
                <td>{{ Number(r.promedio_seguridad).toFixed(2) }} / 5</td>
                <td>{{ r.ultima_evaluacion }}</td>
              </tr>
            </tbody>
          </table>
        </div>

        <div class="c tabla-bloque">
          <h3 class="titulo-tabla">Experiencias promocionales vigentes y ocupación de cupos</h3>
          <table class="tabla-datos">
            <thead>
              <tr>
                <th>Experiencia</th>
                <th>Comercio aliado</th>
                <th>Ruta</th>
                <th>Precio neto</th>
                <th>Cupos disponibles hoy</th>
                <th>Vencimiento</th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="!tablas.experiencias_vigentes?.length">
                <td colspan="6" class="celda-centro">No hay experiencias vigentes hoy.</td>
              </tr>
              <tr v-for="e in tablas.experiencias_vigentes || []" :key="e.id_expprom">
                <td><strong>{{ e.titulo }}</strong></td>
                <td>{{ e.comercio }}</td>
                <td>{{ e.nombre_ruta }}</td>
                <td><strong>$ {{ Number(e.precio_neto).toFixed(2) }}</strong></td>
                <td><strong>{{ e.cupos_disponibles_hoy }}</strong> / {{ e.cupo_maximo }}</td>
                <td>{{ e.fecha_vencimiento }}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </template>
    </template>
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
.titulo-tabla {
  margin: 0;
  padding: 14px 16px;
  font-size: 16px;
  border-bottom: 1px solid #efe7dc;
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
@media print {
  .no-print {
    display: none !important;
  }
}
</style>
