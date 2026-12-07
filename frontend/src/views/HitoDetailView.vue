<script setup>
// Ficha de un hito (Módulo 1): datos de la base, eventos culturales y puntos
// de anclaje de realidad aumentada. "Rutas que lo incluyen" se consulta al
// Módulo 2 (búsqueda de rutas por elemento).
import { ref, computed, onMounted } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import {
  obtener_hito, crear_evento, eliminar_evento, crear_anclaje, eliminar_anclaje,
  info_estado_operativo
} from '../services/modulo1_api.js'
import { buscar_rutas_por_elemento } from '../services/modulo2_api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
  hito_id: { type: Number, default: 1 }
})

const emit = defineEmits(['navegar', 'seleccionar_hito', 'cambiar_rol', 'cerrar_sesion'])

const es_institucion = computed(() => (props.clave_rol_actual || '').toLowerCase() === 'i')

const datos_detalle_hito = ref(null)
const rutas_del_hito = ref([])
const mensaje_alerta = ref('')
const color_alerta = ref('ok')

const formulario_evento = ref({ nombre_evento: '', descripcion: '', fecha_inicio: '', fecha_fin: '' })
const formulario_anclaje = ref({
  id_recurso_3d: '', latitud: null, longitud: null, altitud_suelo: 0,
  inclinacion: 0, azimut: 0, rotacion: 0, radio_activacion: 30, escala: 1
})
const mostrar_form_evento = ref(false)
const mostrar_form_anclaje = ref(false)

function mostrar_alerta(texto, color = 'ok') {
  mensaje_alerta.value = texto
  color_alerta.value = color
  if (color === 'ok') setTimeout(() => { mensaje_alerta.value = '' }, 3000)
}

async function cargar_hito() {
  try {
    datos_detalle_hito.value = await obtener_hito(props.hito_id)
  } catch (e) {
    mostrar_alerta(`No se pudo cargar el hito: ${e.message}`, 'err')
    return
  }
  // Las rutas son del Módulo 2: si falla, la ficha se muestra igual
  try {
    const r = await buscar_rutas_por_elemento(datos_detalle_hito.value.nombre)
    rutas_del_hito.value = [
      ...r.rutas_fijas.map((x) => `${x.nombre} · fija`),
      ...r.rutas_dinamicas.map((x) => `${x.nombre} · dinámica`)
    ]
  } catch {
    rutas_del_hito.value = []
  }
}

onMounted(cargar_hito)

const subtitulo = computed(() => {
  const h = datos_detalle_hito.value
  return h ? `${h.nombre_estado} · ${h.nombre_municipio} · ${h.nombre_parroquia}` : ''
})

const texto_horario = computed(() => {
  const h = datos_detalle_hito.value
  if (!h) return ''
  if (h.libre_acceso) return 'Libre acceso (sin horario)'
  return `${h.hora_apertura?.slice(0, 5)}–${h.hora_cierre?.slice(0, 5)}`
})

function fecha_corta(iso) {
  return new Date(`${iso}T00:00:00`).toLocaleDateString('es-VE')
}

function evento_vigente(ev) {
  return ev.fecha_fin >= new Date().toISOString().slice(0, 10)
}

async function guardar_evento_boton() {
  try {
    await crear_evento(props.hito_id, {
      ...formulario_evento.value,
      descripcion: formulario_evento.value.descripcion || null
    })
    formulario_evento.value = { nombre_evento: '', descripcion: '', fecha_inicio: '', fecha_fin: '' }
    mostrar_form_evento.value = false
    mostrar_alerta('✓ Evento registrado.')
    cargar_hito()
  } catch (e) {
    mostrar_alerta(e.message, 'err')
  }
}

async function eliminar_evento_boton(ev) {
  if (!confirm(`¿Eliminar el evento "${ev.nombre_evento}"?`)) return
  try {
    await eliminar_evento(ev.id_evento)
    cargar_hito()
  } catch (e) {
    mostrar_alerta(e.message, 'err')
  }
}

function abrir_form_anclaje() {
  // Por defecto, el anclaje se propone en las coordenadas del hito
  formulario_anclaje.value.latitud = datos_detalle_hito.value.latitud
  formulario_anclaje.value.longitud = datos_detalle_hito.value.longitud
  mostrar_form_anclaje.value = !mostrar_form_anclaje.value
}

async function guardar_anclaje_boton() {
  try {
    await crear_anclaje(props.hito_id, formulario_anclaje.value)
    formulario_anclaje.value.id_recurso_3d = ''
    mostrar_form_anclaje.value = false
    mostrar_alerta('✓ Punto de anclaje de Realidad Aumentada configurado con éxito.')
    cargar_hito()
  } catch (e) {
    mostrar_alerta(e.message, 'err')
  }
}

async function eliminar_anclaje_boton(a) {
  if (!confirm(`¿Eliminar el anclaje del recurso "${a.id_recurso_3d}"?`)) return
  try {
    await eliminar_anclaje(a.id_anclaje)
    cargar_hito()
  } catch (e) {
    mostrar_alerta(e.message, 'err')
  }
}

function editar_hito_boton() {
  emit('seleccionar_hito', props.hito_id)
  emit('navegar', 'hito-form')
}
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="hitos"
    ceja_texto="FICHA TÉCNICA"
    :titulo_vista="datos_detalle_hito?.nombre || 'Hito turístico'"
    :subtitulo_vista="subtitulo"
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div class="row sp" style="margin-bottom: 16px;">
      <button class="btn o" style="padding: 6px 14px; font-size: 12px;" @click="emit('navegar', 'hitos')">
        ← Volver al catálogo
      </button>
      <button v-if="es_institucion && datos_detalle_hito" class="btn y" style="padding: 6px 14px; font-size: 12px;" @click="editar_hito_boton">
        ✎ Editar hito
      </button>
    </div>

    <div v-if="mensaje_alerta" :class="['ban', color_alerta === 'err' ? 'ban-err' : '']">
      {{ mensaje_alerta }}
    </div>

    <div v-if="datos_detalle_hito" class="g2 l2">
      <!-- Columna 1: Fotografía, categorías y eventos -->
      <div>
        <div class="ph" style="height: 260px;">
          <span>Fotografía Patrimonial · {{ datos_detalle_hito.nombre }}</span>
        </div>
        <div class="c" style="margin-top: 16px;">
          <h3>Categorías y estado</h3>
          <div>
            <span v-for="cat in datos_detalle_hito.lista_categorias" :key="cat" class="chip">
              {{ cat }}
            </span>
            <span :class="['chip', info_estado_operativo(datos_detalle_hito.estado).chip]">
              {{ info_estado_operativo(datos_detalle_hito.estado).etiqueta }}
            </span>
          </div>
        </div>

        <!-- Eventos culturales -->
        <div class="c" style="margin-top: 16px;">
          <div class="row sp">
            <h3 style="margin: 0;">Eventos</h3>
            <button v-if="es_institucion" class="btn o" style="padding: 4px 10px; font-size: 11px;" @click="mostrar_form_evento = !mostrar_form_evento">
              {{ mostrar_form_evento ? 'Cancelar' : '+ Evento' }}
            </button>
          </div>

          <form v-if="mostrar_form_evento" class="f" style="margin: 12px 0;" @submit.prevent="guardar_evento_boton">
            <div class="s2">
              <label>Nombre del evento *</label>
              <input v-model="formulario_evento.nombre_evento" type="text" maxlength="120" required />
            </div>
            <div>
              <label>Inicio *</label>
              <input v-model="formulario_evento.fecha_inicio" type="date" required />
            </div>
            <div>
              <label>Fin *</label>
              <input v-model="formulario_evento.fecha_fin" type="date" required />
            </div>
            <div class="s2">
              <label>Descripción</label>
              <input v-model="formulario_evento.descripcion" type="text" />
            </div>
            <div class="s2 row end">
              <button type="submit" class="btn">Guardar evento</button>
            </div>
          </form>

          <p v-if="!datos_detalle_hito.eventos.length" style="margin: 12px 0 0;">Este hito no tiene eventos registrados.</p>
          <div v-for="ev in datos_detalle_hito.eventos" :key="ev.id_evento" class="it">
            <span style="flex: 1;">
              <b>{{ ev.nombre_evento }}</b><br>
              <small>{{ fecha_corta(ev.fecha_inicio) }} – {{ fecha_corta(ev.fecha_fin) }}<span v-if="ev.descripcion"> · {{ ev.descripcion }}</span></small>
            </span>
            <span :class="['chip', evento_vigente(ev) ? 'g' : 'd']">{{ evento_vigente(ev) ? 'Vigente' : 'Finalizado' }}</span>
            <span
              v-if="es_institucion"
              style="cursor: pointer; color: #C70D0E; font-size: 15px; margin-left: 8px;"
              title="Eliminar evento"
              @click="eliminar_evento_boton(ev)"
            >🗑</span>
          </div>
        </div>
      </div>

      <!-- Columna 2: Datos, rutas y anclajes -->
      <div>
        <div class="c" style="margin-bottom: 16px;">
          <h3>Datos y Ubicación</h3>
          <p style="line-height: 1.8; margin: 0;">
            📍 {{ datos_detalle_hito.latitud }}, {{ datos_detalle_hito.longitud }} · {{ datos_detalle_hito.elevacion }} m<br>
            🕒 {{ texto_horario }}
          </p>
        </div>

        <div class="c" style="margin-bottom: 16px;">
          <h3>Rutas que lo incluyen</h3>
          <p v-if="!rutas_del_hito.length" style="margin: 0;">Ninguna ruta pasa por este hito todavía.</p>
          <div v-for="(r, idx) in rutas_del_hito" :key="r" class="it">
            <span class="n">{{ idx + 1 }}</span>
            <span style="font-weight: 600; flex: 1;">{{ r }}</span>
            <button class="btn o" style="padding: 4px 10px; font-size: 11px;" @click="emit('navegar', 'explorar')">
              Ver ruta
            </button>
          </div>
        </div>

        <!-- Puntos de anclaje (realidad aumentada) -->
        <div class="c">
          <div class="row sp">
            <h3 style="margin: 0;">Puntos de anclaje RA</h3>
            <button v-if="es_institucion" class="btn o" style="padding: 4px 10px; font-size: 11px;" @click="abrir_form_anclaje">
              {{ mostrar_form_anclaje ? 'Cancelar' : '+ Anclaje' }}
            </button>
          </div>

          <form v-if="mostrar_form_anclaje" class="f" style="margin: 12px 0;" @submit.prevent="guardar_anclaje_boton">
            <div class="s2">
              <label>Recurso 3D *</label>
              <input v-model="formulario_anclaje.id_recurso_3d" type="text" maxlength="120" placeholder="AR-CCS-..." required />
            </div>
            <div><label>Latitud *</label><input v-model.number="formulario_anclaje.latitud" type="number" step="any" required /></div>
            <div><label>Longitud *</label><input v-model.number="formulario_anclaje.longitud" type="number" step="any" required /></div>
            <div><label>Altitud sobre el suelo (m) *</label><input v-model.number="formulario_anclaje.altitud_suelo" type="number" step="any" required /></div>
            <div><label>Radio de activación (m) *</label><input v-model.number="formulario_anclaje.radio_activacion" type="number" step="any" required /></div>
            <div><label>Azimut (°) *</label><input v-model.number="formulario_anclaje.azimut" type="number" step="any" required /></div>
            <div><label>Inclinación (°) *</label><input v-model.number="formulario_anclaje.inclinacion" type="number" step="any" required /></div>
            <div><label>Rotación (°) *</label><input v-model.number="formulario_anclaje.rotacion" type="number" step="any" required /></div>
            <div><label>Escala *</label><input v-model.number="formulario_anclaje.escala" type="number" step="any" required /></div>
            <div class="s2 row end">
              <button type="submit" class="btn">Guardar anclaje</button>
            </div>
          </form>

          <p v-if="!datos_detalle_hito.puntos_anclaje.length" style="margin: 12px 0 0;">Sin recursos de realidad aumentada.</p>
          <div v-for="a in datos_detalle_hito.puntos_anclaje" :key="a.id_anclaje" class="it">
            <span style="flex: 1;">
              <b>{{ a.id_recurso_3d }}</b><br>
              <small>Radio {{ a.radio_activacion }} m · escala {{ a.escala }} · azimut {{ a.azimut }}° · altura {{ a.altitud_suelo }} m</small>
            </span>
            <span
              v-if="es_institucion"
              style="cursor: pointer; color: #C70D0E; font-size: 15px;"
              title="Eliminar anclaje"
              @click="eliminar_anclaje_boton(a)"
            >🗑</span>
          </div>
        </div>
      </div>
    </div>
  </FrameShell>
</template>
