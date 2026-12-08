<script setup>
import { ref, computed, onMounted } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import TablePagination from '../components/TablePagination.vue'
import { useDataTable } from '../composables/useDataTable.js'
import {
  obtener_recorridos,
  crear_recorrido,
  actualizar_recorrido,
  finalizar_recorrido,
  evaluar_recorrido_completado,
  eliminar_recorrido,
  obtener_rutas_fijas,
  obtener_rutas_dinamicas
} from '../services/modulo2_api.js'
import { obtener_todos_los_hitos } from '../services/modulo1_api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const rol_normalizado = computed(() => {
  const c = (props.clave_rol_actual || '').toLowerCase()
  if (c === 'i') return 'institucion'
  if (c === 'g') return 'guia'
  if (c === 'c') return 'comercio'
  return 'visitante'
})

// ---- Estado de Evaluación (sólo tras completar recorrido) ----
const recorrido_a_evaluar = ref(null)
const eval_calificacion = ref(5)
const eval_seguridad = ref(5)
const eval_comentario = ref('')

// ---- Estado ----
const lista_recorridos = ref([])
const rutas_disponibles = ref([])
const cargando_recorridos = ref(false)
const {
  searchQuery: busqueda_recorridos,
  searchOptions: opciones_busqueda_recorridos,
  page: pagina_recorridos,
  pageSize: tamano_recorridos,
  totalItems: total_recorridos,
  totalPages: total_paginas_recorridos,
  startItem: inicio_recorridos,
  endItem: fin_recorridos,
  paginatedRows: recorridos_paginados,
  toggleSort: ordenar_recorridos,
  sortIndicator: ind_recorridos,
} = useDataTable(lista_recorridos, {
  searchFields: ['nombre_ruta', 'nombre_hito', 'modo_transporte', 'estado', 'fecha_inicio'],
  sortAccessors: {
    destino: (r) => r.nombre_ruta || r.nombre_hito || '',
  },
  initialSortKey: 'fecha_inicio',
  initialSortDir: 'desc',
  initialPageSize: 5,
})
const mensaje_alerta = ref('')
const color_alerta = ref('ok')
const mostrar_formulario = ref(false)
const modo_formulario = ref('nuevo')
const id_recorrido_editando = ref(null)
const nuevo_hito_visitado = ref('')

const hoy_actual = new Date().toISOString().split('T')[0]

const opciones_modo_transporte = ['a pie', 'bicicleta', 'transporte público', 'vehículo adaptado']

// Hitos registrados en la base: el destino se elige de esta lista
const hitos_disponibles = ref([])
const opciones_hitos = computed(() =>
  hitos_disponibles.value.map((h) => ({
    valor: h.id_hito,
    etiqueta: h.nombre,
    detalle: [h.nombre_parroquia, h.nombre_estado].filter(Boolean).join(' · ')
  }))
)
function al_elegir_hito(id_hito) {
  const hito = hitos_disponibles.value.find((h) => `${h.id_hito}` === `${id_hito}`)
  formulario_recorrido.value.id_hito = hito ? hito.id_hito : null
  formulario_recorrido.value.nombre_hito = hito ? hito.nombre : ''
}

const formulario_recorrido = ref({
  tipo_destino: 'ruta', // 'ruta' | 'hito'
  id_ruta: null,
  nombre_ruta: '',
  id_hito: null,
  nombre_hito: '',
  usuario: props.rol_actual || 'visitante_01',
  fecha_inicio: hoy_actual,
  fecha_fin: null,
  estado: 'en curso', // 'en curso', 'completado', 'cancelado'
  modo_transporte: 'a pie',
  hitos_visitados: [],
  observaciones: ''
})

function mostrar_mensaje(msg, tipo = 'ok') {
  mensaje_alerta.value = msg
  color_alerta.value = tipo
  setTimeout(() => mensaje_alerta.value = '', 4500)
}

function color_estado_recorrido(estado) {
  const e = (estado || '').toLowerCase()
  if (e === 'completado' || e === 'finalizado') return 'g'
  if (e === 'en curso' || e === 'en progreso') return 'y'
  return 'r' // cancelado
}

function resetear_formulario() {
  formulario_recorrido.value = {
    tipo_destino: 'ruta',
    id_ruta: null,
    nombre_ruta: '',
    id_hito: null,
    nombre_hito: '',
    usuario: props.rol_actual || 'visitante_01',
    fecha_inicio: hoy_actual,
    fecha_fin: null,
    estado: 'en curso',
    modo_transporte: 'a pie',
    hitos_visitados: [],
    observaciones: ''
  }
  nuevo_hito_visitado.value = ''
  mostrar_formulario.value = false
  modo_formulario.value = 'nuevo'
  id_recorrido_editando.value = null
}

function seleccionar_ruta(ruta) {
  formulario_recorrido.value.id_ruta = ruta.id
  formulario_recorrido.value.nombre_ruta = ruta.nombre
  formulario_recorrido.value.id_hito = null
  formulario_recorrido.value.nombre_hito = ''
}

function agregar_hito_visitado() {
  const nombre = nuevo_hito_visitado.value.trim()
  if (nombre) {
    formulario_recorrido.value.hitos_visitados.push(nombre)
    nuevo_hito_visitado.value = ''
  }
}

function quitar_hito_visitado(idx) {
  formulario_recorrido.value.hitos_visitados.splice(idx, 1)
}

async function cargar_rutas() {
  try {
    const [fijas, dinamicas] = await Promise.all([obtener_rutas_fijas(), obtener_rutas_dinamicas()])
    rutas_disponibles.value = [
      ...fijas.map(r => ({ ...r, tipo_ruta: 'Fija' })),
      ...dinamicas.map(r => ({ ...r, tipo_ruta: 'Dinámica' }))
    ]
  } catch (e) {
    // silencioso
  }
}

async function cargar_recorridos() {
  cargando_recorridos.value = true
  try {
    lista_recorridos.value = await obtener_recorridos()
  } catch (e) {
    mostrar_mensaje('⚠ No se pudo conectar con el backend. ¿Está corriendo python run.py?', 'err')
  } finally {
    cargando_recorridos.value = false
  }
}

async function guardar_recorrido_boton() {
  if (formulario_recorrido.value.tipo_destino === 'ruta') {
    if (!formulario_recorrido.value.nombre_ruta.trim()) {
      mostrar_mensaje('Debes seleccionar una ruta turística.', 'err')
      return
    }
    formulario_recorrido.value.id_hito = null
    formulario_recorrido.value.nombre_hito = null
  } else {
    if (!formulario_recorrido.value.id_hito) {
      mostrar_mensaje('Debes elegir de la lista el Hito Turístico del recorrido.', 'err')
      return
    }
    formulario_recorrido.value.id_ruta = null
    formulario_recorrido.value.nombre_ruta = null
  }

  if (formulario_recorrido.value.fecha_inicio > hoy_actual) {
    mostrar_mensaje('La fecha de inicio no puede ser posterior a hoy.', 'err')
    return
  }

  if (formulario_recorrido.value.estado === 'completado' && !formulario_recorrido.value.fecha_fin) {
    formulario_recorrido.value.fecha_fin = hoy_actual
  }

  try {
    if (modo_formulario.value === 'editar') {
      await actualizar_recorrido(id_recorrido_editando.value, formulario_recorrido.value)
      mostrar_mensaje('✓ Recorrido actualizado.')
    } else {
      await crear_recorrido(formulario_recorrido.value)
      mostrar_mensaje('✓ Recorrido registrado con éxito.')
    }
    resetear_formulario()
    await cargar_recorridos()
  } catch (e) {
    mostrar_mensaje('✕ Error: ' + e.message, 'err')
  }
}

function editar_recorrido_boton(rec) {
  modo_formulario.value = 'editar'
  id_recorrido_editando.value = rec.id
  formulario_recorrido.value = {
    tipo_destino: rec.tipo_destino || (rec.id_hito || rec.nombre_hito ? 'hito' : 'ruta'),
    id_ruta: rec.id_ruta,
    nombre_ruta: rec.nombre_ruta || '',
    id_hito: rec.id_hito,
    nombre_hito: rec.nombre_hito || '',
    usuario: rec.usuario,
    fecha_inicio: rec.fecha_inicio,
    fecha_fin: rec.fecha_fin,
    estado: rec.estado,
    modo_transporte: rec.modo_transporte || 'a pie',
    hitos_visitados: [...(rec.hitos_visitados || [])],
    observaciones: rec.observaciones || ''
  }
  mostrar_formulario.value = true
}

async function finalizar_recorrido_boton(id_rec) {
  if (!confirm('¿Finalizar y completar este recorrido? Se registrará la fecha actual.')) return
  try {
    await finalizar_recorrido(id_rec)
    mostrar_mensaje('✓ Recorrido completado exitosamente.')
    await cargar_recorridos()
  } catch (e) {
    mostrar_mensaje('✕ Error: ' + e.message, 'err')
  }
}

async function eliminar_recorrido_boton(id_rec) {
  if (!confirm('¿Eliminar este recorrido?')) return
  try {
    await eliminar_recorrido(id_rec)
    mostrar_mensaje('✓ Recorrido eliminado.')
    await cargar_recorridos()
  } catch (e) {
    mostrar_mensaje('✕ Error: ' + e.message, 'err')
  }
}

function abrir_evaluacion(rec) {
  if (rec.estado !== 'completado') {
    mostrar_mensaje('Solo puedes evaluar una ruta o hito una vez que hayas completado el recorrido.', 'err')
    return
  }
  recorrido_a_evaluar.value = rec
  eval_calificacion.value = 5
  eval_seguridad.value = 5
  eval_comentario.value = ''
}

async function guardar_evaluacion_boton() {
  if (!recorrido_a_evaluar.value) return
  try {
    await evaluar_recorrido_completado(recorrido_a_evaluar.value.id, {
      calificacion: eval_calificacion.value,
      seguridad: eval_seguridad.value,
      comentario: eval_comentario.value
    })
    mostrar_mensaje(`✓ ¡Gracias! Evaluación registrada para "${recorrido_a_evaluar.value.nombre_ruta || recorrido_a_evaluar.value.nombre_hito}".`)
    recorrido_a_evaluar.value = null
    await cargar_recorridos()
  } catch (e) {
    mostrar_mensaje('✕ Error: ' + e.message, 'err')
  }
}

onMounted(async () => {
  obtener_todos_los_hitos().then((h) => { hitos_disponibles.value = h }).catch(() => {})
  await cargar_rutas()
  await cargar_recorridos()
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="rutas"
    ceja_texto="REGISTRO"
    titulo_vista="Recorridos"
    subtitulo_vista="Registra tu paso por una ruta o hito turístico."
    @navegar="(d) => emit('navegar', d)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div style="margin-bottom: 16px; display: flex; gap: 8px;">
      <button class="btn o" style="padding: 6px 14px; font-size: 12px;" @click="emit('navegar', 'rutas')">
        ← Volver a rutas
      </button>
    </div>

    <div v-if="mensaje_alerta" :class="['ban', color_alerta === 'err' ? 'ban-err' : '']">
      {{ mensaje_alerta }}
    </div>

    <!-- Banner de Planificación para Institución -->
    <div v-if="rol_normalizado === 'institucion'" class="ban" style="margin-bottom: 16px; background: #f0f6ff; border-color: #0B54B8; color: #0B54B8;">
      📊 <b>Observatorio de Afluencia y Demanda (Institución):</b>
      Total recorridos registrados: <b>{{ lista_recorridos.length }}</b> ·
      Completados: <b>{{ lista_recorridos.filter(r => r.estado === 'completado').length }}</b> ·
      En curso: <b>{{ lista_recorridos.filter(r => r.estado === 'en curso').length }}</b>
    </div>

    <!-- Modal de Evaluación (habilitado únicamente para recorridos completados) -->
    <div v-if="recorrido_a_evaluar" class="c" style="margin-bottom: 16px; border: 2px solid #F7AA2B; background: #fffdf8;">
      <h3 style="margin-top: 0; color: #8a5a00;">⭐ Evaluar Recorrido Completado: {{ recorrido_a_evaluar.nombre_ruta || recorrido_a_evaluar.nombre_hito }}</h3>
      <p style="font-size: 12px; color: #5c4632;">
        Recorrido finalizado el {{ recorrido_a_evaluar.fecha_fin || hoy_actual }}. Tu valoración ayuda a otros turistas y a las instituciones.
      </p>
      <div class="f">
        <div>
          <label>Calificación General (1 a 5 estrellas)</label>
          <select v-model.number="eval_calificacion">
            <option :value="5">★★★★★ (5/5 - Excelente)</option>
            <option :value="4">★★★★☆ (4/5 - Muy buena)</option>
            <option :value="3">★★★☆☆ (3/5 - Buena)</option>
            <option :value="2">★★☆☆☆ (2/5 - Regular)</option>
            <option :value="1">★☆☆☆☆ (1/5 - Deficiente)</option>
          </select>
        </div>
        <div>
          <label>Seguridad Percibida (1 a 5)</label>
          <select v-model.number="eval_seguridad">
            <option :value="5">5 - Muy seguro</option>
            <option :value="4">4 - Seguro</option>
            <option :value="3">3 - Moderado</option>
            <option :value="2">2 - Precaución</option>
            <option :value="1">1 - Inseguro</option>
          </select>
        </div>
        <div class="s2">
          <label>Comentario / Reseña</label>
          <textarea v-model="eval_comentario" rows="2" placeholder="Describe tu experiencia, el estado de las vías y el acompañamiento…"></textarea>
        </div>
      </div>
      <div class="row end" style="gap: 8px; margin-top: 10px;">
        <button type="button" class="btn o" @click="recorrido_a_evaluar = null">Cancelar</button>
        <button type="button" class="btn y" @click="guardar_evaluacion_boton">Publicar Evaluación</button>
      </div>
    </div>

    <div :class="(mostrar_formulario || recorrido_a_evaluar) ? 'g2' : ''">
      <!-- Columna 1: Tabla de recorridos -->
      <div class="c" style="padding: 0; overflow-x: auto;">
        <div style="padding: 16px 20px 10px; display: flex; justify-content: space-between; align-items: center; gap: 8px; flex-wrap: wrap;">
          <h3 style="margin: 0;">Mis recorridos</h3>
          <div style="display: flex; gap: 8px; align-items: center;">
            <SelectorLista v-model="busqueda_recorridos" :opciones="opciones_busqueda_recorridos" placeholder="Elegir de la lista: destino, modo, estado" compacto />
            <button class="btn y" style="padding: 7px 12px; font-size: 12px;" @click="mostrar_formulario = !mostrar_formulario; modo_formulario = 'nuevo'">
              {{ mostrar_formulario && modo_formulario === 'nuevo' ? '— Ocultar' : '+ Iniciar recorrido' }}
            </button>
          </div>
        </div>
        <table>
          <thead>
            <tr>
              <th style="cursor: pointer;" @click="ordenar_recorridos('destino')">Destino {{ ind_recorridos('destino') }}</th>
              <th style="cursor: pointer;" @click="ordenar_recorridos('modo_transporte')">Transporte {{ ind_recorridos('modo_transporte') }}</th>
              <th style="cursor: pointer;" @click="ordenar_recorridos('fecha_inicio')">Fechas {{ ind_recorridos('fecha_inicio') }}</th>
              <th style="cursor: pointer;" @click="ordenar_recorridos('estado')">Estado {{ ind_recorridos('estado') }}</th>
              <th style="text-align: right; padding-right: 14px;">Acc.</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="rec in recorridos_paginados" :key="rec.id">
              <td>
                <b>{{ rec.nombre_ruta || rec.nombre_hito || 'Recorrido #' + rec.id }}</b><br>
                <small style="color: #8a6a52;">{{ rec.id_hito || rec.nombre_hito ? 'Hito individual' : 'Ruta turística' }}</small>
              </td>
              <td><span class="chip">{{ rec.modo_transporte || 'a pie' }}</span></td>
              <td>
                <small>{{ rec.fecha_inicio }} → {{ rec.fecha_fin || 'En curso' }}</small>
              </td>
              <td><span :class="['chip', color_estado_recorrido(rec.estado)]">{{ rec.estado }}</span></td>
              <td style="text-align: right; padding-right: 14px;">
                <button
                  v-if="rec.estado === 'en curso'"
                  class="btn"
                  style="padding: 4px 8px; font-size: 10px; margin-right: 4px;"
                  title="Completar recorrido"
                  @click="finalizar_recorrido_boton(rec.id)"
                >Completar</button>
                <button
                  v-else-if="rec.estado === 'completado' && !rec.evaluacion"
                  class="btn y"
                  style="padding: 4px 8px; font-size: 10px; margin-right: 4px;"
                  title="Evaluar ruta o hito recorrido"
                  @click="abrir_evaluacion(rec)"
                >⭐ Evaluar</button>
                <span
                  v-else-if="rec.evaluacion"
                  class="chip g"
                  style="font-size: 10px; margin-right: 4px;"
                  :title="rec.evaluacion.comentario || 'Evaluado'"
                >★ {{ rec.evaluacion.calificacion }}/5</span>
                <span style="cursor: pointer; margin-right: 6px;" title="Editar" @click="editar_recorrido_boton(rec)">✎</span>
                <span style="cursor: pointer; color: #C70D0E;" title="Eliminar" @click="eliminar_recorrido_boton(rec.id)">🗑</span>
              </td>
            </tr>
            <tr v-if="!cargando_recorridos && recorridos_paginados.length === 0">
              <td colspan="5" style="text-align: center; color: #8a6a52; padding: 24px;">
                No tienes recorridos registrados. Inicia uno para verificar tus visitas.
              </td>
            </tr>
          </tbody>
        </table>
        <TablePagination
          :page="pagina_recorridos"
          :pageSize="tamano_recorridos"
          :totalItems="total_recorridos"
          :totalPages="total_paginas_recorridos"
          :startItem="inicio_recorridos"
          :endItem="fin_recorridos"
          @update:page="(p) => (pagina_recorridos = p)"
          @update:pageSize="(s) => (tamano_recorridos = s)"
        />
      </div>

      <!-- Columna 2: Formulario -->
      <div v-if="mostrar_formulario" class="c">
        <h3>{{ modo_formulario === 'editar' ? `Editando recorrido #${id_recorrido_editando}` : 'Iniciar nuevo recorrido' }}</h3>
        <form @submit.prevent="guardar_recorrido_boton">
          <div class="f">
            <div>
              <label>Tipo de destino *</label>
              <select v-model="formulario_recorrido.tipo_destino">
                <option value="ruta">Ruta Turística</option>
                <option value="hito">Hito Turístico Individual</option>
              </select>
            </div>

            <div>
              <label>Modo de transporte *</label>
              <select v-model="formulario_recorrido.modo_transporte">
                <option v-for="m in opciones_modo_transporte" :key="m" :value="m">{{ m }}</option>
              </select>
            </div>

            <!-- Si destino es ruta -->
            <div v-if="formulario_recorrido.tipo_destino === 'ruta'" class="s2">
              <label>Selecciona la ruta *</label>
              <div style="border: 1px solid #eadfcb; border-radius: 8px; padding: 8px; max-height: 110px; overflow-y: auto; background: #fbf4e6;">
                <div
                  v-for="r in rutas_disponibles"
                  :key="r.tipo_ruta + '-' + r.id"
                  :style="{
                    padding: '4px 8px',
                    cursor: 'pointer',
                    borderRadius: '4px',
                    background: formulario_recorrido.id_ruta === r.id && formulario_recorrido.nombre_ruta === r.nombre ? '#fde68a' : 'transparent'
                  }"
                  @click="seleccionar_ruta(r)"
                >
                  <b>{{ r.nombre }}</b>
                  <span class="chip" style="font-size: 9px; margin-left: 6px;">{{ r.tipo_ruta }}</span>
                </div>
              </div>
              <small v-if="formulario_recorrido.nombre_ruta" style="color: #0B54B8;">✓ Ruta seleccionada: {{ formulario_recorrido.nombre_ruta }}</small>
            </div>

            <!-- Si destino es hito -->
            <div v-else class="s2">
              <label>Nombre del hito turístico *</label>
              <SelectorLista
                :model-value="formulario_recorrido.id_hito"
                :opciones="opciones_hitos"
                placeholder="Elegir hito…"
                texto_vacio=""
                requerido
                @update:model-value="al_elegir_hito"
              />
            </div>

            <div>
              <label>Fecha de inicio *</label>
              <input v-model="formulario_recorrido.fecha_inicio" type="date" :max="hoy_actual" required />
            </div>

            <div>
              <label>Estado de recorrido *</label>
              <select v-model="formulario_recorrido.estado">
                <option value="en curso">En curso</option>
                <option value="completado">Completado</option>
                <option value="cancelado">Cancelado</option>
              </select>
            </div>

            <div v-if="formulario_recorrido.estado === 'completado'">
              <label>Fecha de finalización *</label>
              <input v-model="formulario_recorrido.fecha_fin" type="date" :min="formulario_recorrido.fecha_inicio" required />
            </div>

            <div class="s2">
              <label>Observaciones del recorrido</label>
              <textarea v-model="formulario_recorrido.observaciones" rows="2" placeholder="Notas sobre el estado del recorrido…"></textarea>
            </div>
          </div>

          <div class="row end" style="gap: 8px; margin-top: 12px;">
            <button type="button" class="btn o" @click="resetear_formulario">Cancelar</button>
            <button type="submit" class="btn r">
              {{ modo_formulario === 'editar' ? 'Actualizar recorrido' : 'Iniciar recorrido' }}
            </button>
          </div>
        </form>
      </div>
    </div>
  </FrameShell>
</template>
