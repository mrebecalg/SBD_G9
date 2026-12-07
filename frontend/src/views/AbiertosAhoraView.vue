<script setup>
// Abiertos ahora (Módulo 1 · Andrés) — funcionalidad de valor agregado.
// Muestra los hitos 'disponible' que están abiertos en este momento (o son de
// libre acceso) y los eventos culturales del día en la zona elegida.
// La lógica está en la base: fn_hitos_abiertos_ahora y fn_eventos_del_dia
// (database/territorio_hitos/07_valor_agregado_territorio_hitos.sql).
import { ref, onMounted } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import {
  obtener_abiertos_ahora, obtener_estados, obtener_municipios, obtener_parroquias
} from '../services/modulo1_api.js'

defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' }
})

const emit = defineEmits(['navegar', 'seleccionar_hito', 'cambiar_rol', 'cerrar_sesion'])

const lista_estados = ref([])
const lista_municipios = ref([])
const lista_parroquias = ref([])
const estado = ref('')
const municipio = ref('')
const parroquia = ref('')
const otra_hora = ref('') // vacío = ahora; "AAAA-MM-DDTHH:MM" para probar

const momento = ref(null)
const hitos = ref([])
const eventos = ref([])
const cargando = ref(false)
const mensaje_error = ref('')

async function buscar() {
  cargando.value = true
  mensaje_error.value = ''
  try {
    const r = await obtener_abiertos_ahora({
      estado: estado.value,
      municipio: municipio.value,
      parroquia: parroquia.value,
      momento: otra_hora.value
    })
    momento.value = r.momento
    hitos.value = r.hitos
    eventos.value = r.eventos
  } catch (e) {
    hitos.value = []
    eventos.value = []
    mensaje_error.value = e.message
  } finally {
    cargando.value = false
  }
}

async function cambiar_estado() {
  municipio.value = ''
  parroquia.value = ''
  lista_parroquias.value = []
  lista_municipios.value = estado.value ? await obtener_municipios(estado.value) : []
  buscar()
}

async function cambiar_municipio() {
  parroquia.value = ''
  lista_parroquias.value = municipio.value ? await obtener_parroquias(estado.value, municipio.value) : []
  buscar()
}

onMounted(async () => {
  try {
    lista_estados.value = await obtener_estados()
  } catch (e) {
    mensaje_error.value = e.message
  }
  buscar()
})

function texto_momento(m) {
  if (!m) return ''
  const d = new Date(m)
  return d.toLocaleString('es-VE', { weekday: 'long', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' })
}

function texto_cierre(h) {
  if (h.libre_acceso) return 'Libre acceso'
  const min = h.minutos_para_cerrar
  if (min <= 60) return `Cierra en ${min} min`
  return `Hasta las ${h.hora_cierre.slice(0, 5)}`
}

function texto_fecha(f) {
  return new Date(`${f}T00:00:00`).toLocaleDateString('es-VE', { day: 'numeric', month: 'short' })
}

function ver_hito(id) {
  emit('seleccionar_hito', id)
  emit('navegar', 'hito-detalle')
}
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="abiertos-ahora"
    ceja_texto="ABIERTOS AHORA"
    titulo_vista="¿Qué puedo visitar ahora?"
    subtitulo_vista="Hitos disponibles que están abiertos en este momento y eventos culturales de hoy."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div style="margin-bottom: 16px;">
      <button class="btn o" style="padding: 6px 14px; font-size: 12px;" @click="emit('navegar', 'hitos')">
        ← Volver al catálogo de hitos
      </button>
    </div>

    <div class="c" style="margin-bottom: 20px;">
      <div class="g4">
        <div>
          <label>Estado</label>
          <select v-model="estado" @change="cambiar_estado">
            <option value="">Todo el país</option>
            <option v-for="e in lista_estados" :key="e.nombre_estado">{{ e.nombre_estado }}</option>
          </select>
        </div>
        <div>
          <label>Municipio</label>
          <select v-model="municipio" :disabled="!estado" @change="cambiar_municipio">
            <option value="">Todos</option>
            <option v-for="m in lista_municipios" :key="m.nombre_municipio">{{ m.nombre_municipio }}</option>
          </select>
        </div>
        <div>
          <label>Parroquia</label>
          <select v-model="parroquia" :disabled="!municipio" @change="buscar">
            <option value="">Todas</option>
            <option v-for="p in lista_parroquias" :key="p.nombre_parroquia">{{ p.nombre_parroquia }}</option>
          </select>
        </div>
        <div>
          <label>Probar otra fecha y hora</label>
          <input v-model="otra_hora" type="datetime-local" @change="buscar" />
        </div>
      </div>
      <p v-if="momento" style="font-size: 12px; color: #8a6a52; margin: 10px 0 0;">
        Resultados para el {{ texto_momento(momento) }} (hora de Venezuela).
        <span v-if="otra_hora" style="cursor: pointer; text-decoration: underline;" @click="otra_hora = ''; buscar()">Volver a ahora</span>
      </p>
    </div>

    <div v-if="mensaje_error" class="ban ban-err">{{ mensaje_error }}</div>

    <div class="g2">
      <!-- Hitos abiertos -->
      <div class="c">
        <h3>Abiertos ahora ({{ hitos.length }})</h3>
        <p v-if="!hitos.length" style="margin: 0;">
          {{ cargando ? 'Buscando…' : 'No hay hitos abiertos en esta zona a esta hora.' }}
        </p>
        <div v-for="h in hitos" :key="h.id_hito" class="it" style="cursor: pointer;" @click="ver_hito(h.id_hito)">
          <span style="flex: 1;">
            <strong>{{ h.nombre }}</strong><br />
            <small>{{ h.nombre_parroquia }}, {{ h.nombre_municipio }} ({{ h.nombre_estado }}) · {{ h.categorias }}</small>
          </span>
          <span :class="['chip', h.libre_acceso ? 'g' : (h.minutos_para_cerrar <= 60 ? 'y' : 'g')]">
            {{ texto_cierre(h) }}
          </span>
        </div>
      </div>

      <!-- Eventos del día -->
      <div class="c">
        <h3>Eventos de hoy ({{ eventos.length }})</h3>
        <p v-if="!eventos.length" style="margin: 0;">
          {{ cargando ? 'Buscando…' : 'No hay eventos culturales hoy en esta zona.' }}
        </p>
        <div v-for="e in eventos" :key="e.id_evento" class="it" style="cursor: pointer;" @click="ver_hito(e.id_hito)">
          <span style="flex: 1;">
            <strong>{{ e.nombre_evento }}</strong><br />
            <small>{{ e.nombre_hito }} · {{ e.nombre_parroquia }}</small>
            <small v-if="e.descripcion"><br />{{ e.descripcion }}</small>
          </span>
          <span class="chip">{{ texto_fecha(e.fecha_inicio) }} – {{ texto_fecha(e.fecha_fin) }}</span>
        </div>
      </div>
    </div>
  </FrameShell>
</template>
