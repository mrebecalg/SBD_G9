<script setup>
import { ref, computed, onMounted, watch } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import TablePagination from '../components/TablePagination.vue'
import { useDataTable } from '../composables/useDataTable.js'
import {
  obtener_incidencias,
  crear_incidencia,
  cambiar_estado_incidencia,
  ratificar_severidad_incidencia,
  otorgar_prorroga_incidencia,
  eliminar_incidencia,
  obtener_vias
} from '../services/modulo2_api.js'
import { obtener_todos_los_hitos } from '../services/modulo1_api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Guía' },
  clave_rol_actual: { type: String, default: 'g' }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

// ---- Estado ----
const lista_incidencias_activas = ref([])
const cargando_incidencias = ref(false)
const {
  searchQuery: busqueda_incidencias,
  searchOptions: opciones_busqueda_incidencias,
  page: pagina_incidencias,
  pageSize: tamano_incidencias,
  totalItems: total_incidencias,
  totalPages: total_paginas_incidencias,
  startItem: inicio_incidencias,
  endItem: fin_incidencias,
  paginatedRows: incidencias_paginadas,
  toggleSort: ordenar_incidencias,
  sortIndicator: ind_incidencias,
} = useDataTable(lista_incidencias_activas, {
  searchFields: ['id', 'elemento', 'tipo_afectado', 'severidad', 'estado', 'narrativa'],
  initialSortKey: 'id',
  initialSortDir: 'desc',
  initialPageSize: 5,
})
const mensaje_notificacion_incidencia = ref('')
const color_notificacion = ref('ok')

// Modal / Formulario de Prórroga
const incidencia_para_prorroga = ref(null)
const fecha_nueva_prorroga = ref('')
const justificacion_nueva_prorroga = ref('')

const hoy_actual = new Date().toISOString().split('T')[0]

// Determinar el rol en formato estándar ('visitante', 'guia', 'institucion', 'comercio')
const rol_normalizado = computed(() => {
  const r = (props.rol_actual || '').toLowerCase()
  if (r.includes('comercio')) return 'comercio'
  if (r.includes('instituc')) return 'institucion'
  if (r.includes('gu')) return 'guia'
  return 'visitante'
})

const formulario_reporte_incidencia = ref({
  tipo_afectado: 'via', // 'hito' o 'via'
  id_elemento: '',      // id_via o id_hito elegido de la lista
  severidad: 'medio',   // 'bajo', 'medio', 'crítico'
  fecha_estimada_resolucion: '',
  narrativa: '',
  reportado_por: props.rol_actual || 'Usuario'
})

// Vías e hitos existentes: el elemento afectado se elige de la lista
const vias_disponibles = ref([])
const hitos_disponibles = ref([])
const opciones_elemento_afectado = computed(() =>
  formulario_reporte_incidencia.value.tipo_afectado === 'hito'
    ? hitos_disponibles.value.map((h) => ({
        valor: h.id_hito,
        etiqueta: h.nombre,
        detalle: [h.nombre_parroquia, h.nombre_estado].filter(Boolean).join(' · ')
      }))
    : vias_disponibles.value.map((v) => ({ valor: v.id, etiqueta: v.nombre, detalle: v.tipo || '' }))
)
watch(() => formulario_reporte_incidencia.value.tipo_afectado, () => {
  formulario_reporte_incidencia.value.id_elemento = ''
})

async function cargar_elementos_afectables() {
  const [vias, hitos] = await Promise.all([
    obtener_vias().catch(() => []),
    obtener_todos_los_hitos().catch(() => [])
  ])
  vias_disponibles.value = vias
  hitos_disponibles.value = hitos
}

function mostrar_alerta(msg, tipo = 'ok') {
  mensaje_notificacion_incidencia.value = msg
  color_notificacion.value = tipo
  setTimeout(() => mensaje_notificacion_incidencia.value = '', 5000)
}

function color_severidad(sev) {
  const s = (sev || '').toLowerCase()
  if (s === 'crítico' || s === 'critico') return 'r'
  if (s === 'medio') return 'y'
  return ''
}

function color_estado_incidencia(est) {
  const e = (est || '').toLowerCase()
  if (e === 'preliminar') return 'y'
  if (e === 'activo') return 'g'
  if (e === 'vencido') return 'r'
  return 'd' // resuelto
}

function accion_disponible(est) {
  const e = (est || '').toLowerCase()
  if (e === 'preliminar') return 'Verificar'
  if (e === 'activo') return 'Cerrar'
  return null
}

async function cargar_incidencias() {
  cargando_incidencias.value = true
  try {
    lista_incidencias_activas.value = await obtener_incidencias()
  } catch (e) {
    mostrar_alerta('⚠ No se pudo conectar con el backend. ¿Está corriendo python run.py?', 'err')
  } finally {
    cargando_incidencias.value = false
  }
}

async function enviar_reporte_incidencia_boton() {
  if (rol_normalizado.value === 'comercio') {
    mostrar_alerta('Los Comercios no tienen permiso para reportar incidencias.', 'err')
    return
  }

  const elegido = opciones_elemento_afectado.value.find(
    (o) => `${o.valor}` === `${formulario_reporte_incidencia.value.id_elemento}`
  )
  if (!elegido) {
    mostrar_alerta('Elige de la lista la vía o el hito afectado.', 'err')
    return
  }

  if (!formulario_reporte_incidencia.value.narrativa.trim()) {
    mostrar_alerta('La narrativa descriptiva es obligatoria.', 'err')
    return
  }

  if (formulario_reporte_incidencia.value.fecha_estimada_resolucion) {
    if (formulario_reporte_incidencia.value.fecha_estimada_resolucion < hoy_actual) {
      mostrar_alerta('La fecha estimada de resolución no puede ser anterior a hoy.', 'err')
      return
    }
  }

  try {
    const datos = {
      tipo_afectado: formulario_reporte_incidencia.value.tipo_afectado,
      elemento: elegido.etiqueta,
      id_hito: formulario_reporte_incidencia.value.tipo_afectado === 'hito' ? Number(elegido.valor) : null,
      id_via: formulario_reporte_incidencia.value.tipo_afectado === 'via' ? Number(elegido.valor) : null,
      severidad: formulario_reporte_incidencia.value.severidad,
      fecha_reporte: hoy_actual,
      fecha_estimada_resolucion: formulario_reporte_incidencia.value.fecha_estimada_resolucion || null,
      narrativa: formulario_reporte_incidencia.value.narrativa,
      reportado_por: props.rol_actual,
      rol_reportante: rol_normalizado.value
    }

    const nueva = await crear_incidencia(datos)
    const estadoMsg = nueva.estado === 'activo'
      ? `Reporte #${nueva.id} generado por Institución verificado automáticamente como Activo.`
      : `Reporte #${nueva.id} registrado en estado Preliminar (espera verificación de una Institución).`
    mostrar_alerta(`✓ ${estadoMsg}`)

    formulario_reporte_incidencia.value.narrativa = ''
    formulario_reporte_incidencia.value.fecha_estimada_resolucion = ''
    await cargar_incidencias()
  } catch (e) {
    mostrar_alerta('✕ Error: ' + e.message, 'err')
  }
}

async function ratificar_y_verificar_boton(inc) {
  try {
    await ratificar_severidad_incidencia(inc.id, inc.severidad, props.rol_actual || 'Institución de Control')
    mostrar_alerta(`✓ Incidencia #${inc.id} verificada con severidad '${inc.severidad.toUpperCase()}' y activada.`)
    await cargar_incidencias()
  } catch (e) {
    mostrar_alerta('✕ Error: ' + e.message, 'err')
  }
}

async function cambiar_estado_incidencia_boton(inc) {
  const e = (inc.estado || '').toLowerCase()
  const nuevo_estado = e === 'preliminar' ? 'activo' : 'resuelto'
  try {
    const inst = props.rol_actual.toLowerCase().includes('instituc')
      ? props.rol_actual
      : 'Institución Municipal de Control'

    await cambiar_estado_incidencia(inc.id, nuevo_estado, inst)
    mostrar_alerta(`✓ Incidencia #${inc.id} actualizada a: ${nuevo_estado.toUpperCase()}`)
    await cargar_incidencias()
  } catch (e) {
    mostrar_alerta('✕ Error: ' + e.message, 'err')
  }
}

function abrir_modal_prorroga(inc) {
  incidencia_para_prorroga.value = inc
  fecha_nueva_prorroga.value = ''
  justificacion_nueva_prorroga.value = ''
}

async function guardar_prorroga_boton() {
  if (!incidencia_para_prorroga.value) return
  if (!fecha_nueva_prorroga.value) {
    mostrar_alerta('Debes ingresar la fecha límite de la prórroga.', 'err')
    return
  }
  if (!justificacion_nueva_prorroga.value.trim()) {
    mostrar_alerta('Se requiere obligatoriamente una justificación para la prórroga.', 'err')
    return
  }
  try {
    await otorgar_prorroga_incidencia(incidencia_para_prorroga.value.id, {
      fecha_prorroga: fecha_nueva_prorroga.value,
      justificacion_prorroga: justificacion_nueva_prorroga.value,
      institucion_autoriza: props.rol_actual
    })
    mostrar_alerta(`✓ Prórroga concedida con éxito a incidencia #${incidencia_para_prorroga.value.id}`)
    incidencia_para_prorroga.value = null
    await cargar_incidencias()
  } catch (e) {
    mostrar_alerta('✕ Error: ' + e.message, 'err')
  }
}

async function eliminar_incidencia_boton(id_inc) {
  if (!confirm('¿Eliminar este reporte de incidencia?')) return
  try {
    await eliminar_incidencia(id_inc)
    mostrar_alerta('✓ Incidencia eliminada.')
    await cargar_incidencias()
  } catch (e) {
    mostrar_alerta('✕ Error: ' + e.message, 'err')
  }
}

onMounted(() => {
  cargar_incidencias()
  cargar_elementos_afectables()
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="comunidad"
    ceja_texto="ALERTAS DE COMUNIDAD"
    titulo_vista="Incidencias en ruta"
    subtitulo_vista="Reporta obstáculos; la institución verifica, prorroga y cierra."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div style="margin-bottom: 16px;">
      <button class="btn o" style="padding: 6px 14px; font-size: 12px;" @click="emit('navegar', 'comunidad')">
        ← Volver a valoraciones
      </button>
    </div>

    <!-- Banner informativo cuando rol es comercio -->
    <div v-if="rol_normalizado === 'comercio'" class="ban ban-err" style="margin-bottom: 16px;">
      ℹ <b>Aviso:</b> Los Comercios Aliados no están facultados para reportar incidencias operativas. Cambia de rol para realizar reportes.
    </div>

    <div v-if="mensaje_notificacion_incidencia" :class="['ban', color_notificacion === 'err' ? 'ban-err' : '']">
      {{ mensaje_notificacion_incidencia }}
    </div>

    <!-- Modal / Bloque de Prórroga Justificada -->
    <div v-if="incidencia_para_prorroga" class="c" style="margin-bottom: 16px; border: 2px solid #F7AA2B; background: #fffdf8;">
      <h3 style="margin-top: 0; color: #8a5a00;">⏱ Conceder Prórroga Justificada — Incidencia #{{ incidencia_para_prorroga.id }}</h3>
      <p style="font-size: 12px; color: #8a6a52; margin: 4px 0 12px;">
        Fecha de resolución original: <b>{{ incidencia_para_prorroga.fecha_estimada_resolucion || 'No definida' }}</b>.
        La prórroga debe ser estrictamente posterior y estar debidamente motivada.
      </p>
      <div class="f">
        <div>
          <label>Nueva fecha límite de prórroga *</label>
          <input v-model="fecha_nueva_prorroga" type="date" required />
        </div>
        <div class="s2">
          <label>Justificación técnica / administrativa *</label>
          <input v-model="justificacion_nueva_prorroga" type="text" placeholder="Ej: Espera de repuestos de importación / clima adverso..." required />
        </div>
      </div>
      <div class="row end" style="gap: 8px; margin-top: 10px;">
        <button type="button" class="btn o" @click="incidencia_para_prorroga = null">Cancelar</button>
        <button type="button" class="btn y" @click="guardar_prorroga_boton">Conceder Prórroga</button>
      </div>
    </div>

    <div class="g2">
      <!-- Columna 1: Reportar incidencia -->
      <div class="c">
        <h3>Reportar incidencia</h3>
        <p style="font-size: 12px; color: #8a6a52; margin-top: -8px; margin-bottom: 14px;">
          <template v-if="rol_normalizado === 'institucion'">
            ✓ Como <b>Institución</b>, tus reportes se registran directamente como <b>Activos</b>.
          </template>
          <template v-else-if="rol_normalizado === 'comercio'">
            🔒 Los comercios aliados no reportan incidencias en ruta.
          </template>
          <template v-else>
            ℹ Como <b>{{ rol_actual }}</b>, tu alerta ingresará en estado <b>Preliminar</b> para validación institucional.
          </template>
        </p>
        <form @submit.prevent="enviar_reporte_incidencia_boton">
          <div class="f">
            <div>
              <label>Afecta a *</label>
              <select v-model="formulario_reporte_incidencia.tipo_afectado" :disabled="rol_normalizado === 'comercio'">
                <option value="via">Tramo de Vía</option>
                <option value="hito">Hito Turístico</option>
              </select>
            </div>
            <div>
              <label>Elemento afectado *</label>
              <SelectorLista
                v-model="formulario_reporte_incidencia.id_elemento"
                :opciones="opciones_elemento_afectado"
                :placeholder="formulario_reporte_incidencia.tipo_afectado === 'hito' ? 'Elegir hito…' : 'Elegir vía…'"
                texto_vacio=""
                :deshabilitado="rol_normalizado === 'comercio'"
                requerido
              />
            </div>
            <div>
              <label>Nivel de severidad *</label>
              <select v-model="formulario_reporte_incidencia.severidad" :disabled="rol_normalizado === 'comercio'">
                <option value="bajo">Bajo</option>
                <option value="medio">Medio</option>
                <option value="crítico">Crítico</option>
              </select>
            </div>
            <div>
              <label>Resolución estimada</label>
              <input
                v-model="formulario_reporte_incidencia.fecha_estimada_resolucion"
                type="date"
                :min="hoy_actual"
                :disabled="rol_normalizado === 'comercio'"
              />
            </div>
            <div class="s2">
              <label>Narrativa descriptiva *</label>
              <textarea
                v-model="formulario_reporte_incidencia.narrativa"
                rows="4"
                placeholder="Describe el obstáculo, falla de servicio o cierre..."
                :disabled="rol_normalizado === 'comercio'"
                required
              ></textarea>
            </div>
          </div>
          <div class="row end" style="margin-top: 12px;">
            <button
              type="submit"
              class="btn r"
              :disabled="rol_normalizado === 'comercio'"
              :style="{ opacity: rol_normalizado === 'comercio' ? 0.4 : 1 }"
            >
              Enviar reporte
            </button>
          </div>
        </form>
      </div>

      <!-- Columna 2: Supervisión Institucional -->
      <div class="c" style="padding: 0; overflow: hidden;">
        <div style="padding: 20px 20px 10px; display: flex; justify-content: space-between; align-items: center; gap: 8px; flex-wrap: wrap;">
          <h3 style="margin: 0;">{{ rol_normalizado === 'institucion' ? 'Supervisión institucional' : 'Estado de incidencias' }}</h3>
          <div style="display: flex; align-items: center; gap: 8px;">
            <SelectorLista v-model="busqueda_incidencias" :opciones="opciones_busqueda_incidencias" placeholder="Elegir de la lista: elemento, severidad, estado" compacto />
            <span v-if="cargando_incidencias" style="font-size: 12px; color: #8a6a52;">Cargando…</span>
          </div>
        </div>
        <table>
          <thead>
            <tr>
              <th style="cursor: pointer;" @click="ordenar_incidencias('id')">N.º {{ ind_incidencias('id') }}</th>
              <th style="cursor: pointer;" @click="ordenar_incidencias('elemento')">Elemento {{ ind_incidencias('elemento') }}</th>
              <th style="cursor: pointer;" @click="ordenar_incidencias('severidad')">Sev. {{ ind_incidencias('severidad') }}</th>
              <th style="cursor: pointer;" @click="ordenar_incidencias('estado')">Estado {{ ind_incidencias('estado') }}</th>
              <th style="text-align: right; padding-right: 14px;">{{ rol_normalizado === 'institucion' ? 'Acción' : 'Seguimiento' }}</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="inc in incidencias_paginadas" :key="inc.id">
              <td>
                <b>#{{ inc.id }}</b><br>
                <small style="color: #8a6a52;">{{ inc.tipo_afectado }}</small>
              </td>
              <td>
                <b>{{ inc.elemento }}</b><br>
                <small v-if="inc.fecha_prorroga" style="color: #b45309;">Prórroga: {{ inc.fecha_prorroga }}</small>
                <small v-else style="color: #8a6a52;">Est: {{ inc.fecha_estimada_resolucion || '—' }}</small>
              </td>
              <td>
                <select
                  v-if="rol_normalizado === 'institucion' && inc.estado === 'preliminar'"
                  v-model="inc.severidad"
                  style="font-size: 11px; padding: 2px 4px; width: auto;"
                  title="Ratificar o ajustar severidad"
                >
                  <option value="bajo">bajo</option>
                  <option value="medio">medio</option>
                  <option value="crítico">crítico</option>
                </select>
                <span v-else :class="['chip', color_severidad(inc.severidad)]">{{ inc.severidad }}</span>
              </td>
              <td>
                <span :class="['chip', color_estado_incidencia(inc.estado)]">{{ inc.estado }}</span>
              </td>
              <td style="text-align: right; padding-right: 14px;">
                <template v-if="rol_normalizado === 'institucion'">
                  <button
                    v-if="accion_disponible(inc.estado) === 'Verificar'"
                    class="btn"
                    style="padding: 5px 10px; font-size: 11px;"
                    title="Verificar reporte y ratificar severidad"
                    @click="ratificar_y_verificar_boton(inc)"
                  >
                    Verificar
                  </button>
                  <div v-else-if="accion_disponible(inc.estado) === 'Cerrar'" style="display: inline-flex; gap: 4px;">
                    <button
                      class="btn y"
                      style="padding: 5px 8px; font-size: 10px;"
                      title="Conceder Prórroga"
                      @click="abrir_modal_prorroga(inc)"
                    >
                      + Prórroga
                    </button>
                    <button
                      class="btn o"
                      style="padding: 5px 8px; font-size: 11px;"
                      title="Cierre definitivo por autoridad"
                      @click="cambiar_estado_incidencia_boton(inc)"
                    >
                      Cerrar
                    </button>
                  </div>
                  <span v-else style="color: #1e7a3a; font-size: 12px; margin-right: 4px;">✓ Finalizado</span>

                  <span
                    style="cursor: pointer; color: #C70D0E; margin-left: 6px; font-size: 13px;"
                    title="Eliminar"
                    @click="eliminar_incidencia_boton(inc.id)"
                  >🗑</span>
                </template>
                <template v-else>
                  <small v-if="inc.estado === 'preliminar'" style="color: #8a5a00;">⏳ En revisión</small>
                  <small v-else-if="inc.estado === 'activo'" style="color: #0B54B8;">✓ Verificada</small>
                  <small v-else-if="inc.estado === 'resuelto'" style="color: #1e7a3a;">✓ Resuelta</small>
                  <small v-else style="color: #C70D0E;">⌛ Vencida</small>
                </template>
              </td>
            </tr>
            <tr v-if="!cargando_incidencias && incidencias_paginadas.length === 0">
              <td colspan="5" style="text-align: center; color: #8a6a52; padding: 20px;">
                Sin incidencias reportadas.
              </td>
            </tr>
          </tbody>
        </table>
        <TablePagination
          :page="pagina_incidencias"
          :pageSize="tamano_incidencias"
          :totalItems="total_incidencias"
          :totalPages="total_paginas_incidencias"
          :startItem="inicio_incidencias"
          :endItem="fin_incidencias"
          @update:page="(p) => (pagina_incidencias = p)"
          @update:pageSize="(s) => (tamano_incidencias = s)"
        />
      </div>
    </div>
  </FrameShell>
</template>
