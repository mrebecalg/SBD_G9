<script setup>
// Crear / editar hito (Módulo 1). Guarda en la base vía backend/modulo1.
// Los errores de la base (CHECK, UNIQUE, triggers RE/RER) se muestran tal cual.
import { ref, watch, onMounted, computed } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import {
  obtener_hito, crear_hito, actualizar_hito, obtener_categorias,
  obtener_estados, obtener_municipios, obtener_parroquias, ESTADOS_OPERATIVOS_HITO
} from '../services/modulo1_api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Institución' },
  clave_rol_actual: { type: String, default: 'i' },
  hito_id: { type: Number, default: null } // null = hito nuevo
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const es_nuevo = computed(() => !props.hito_id)

const formulario_hito = ref({
  nombre: '',
  estado: '',
  municipio: '',
  parroquia: '',
  estado_operativo: 'disponible',
  acceso: 'Con horario',
  apertura: '09:00',
  cierre: '16:00',
  latitud: null,
  longitud: null,
  elevacion: null
})

const lista_estados = ref([])
const lista_municipios = ref([])
const lista_parroquias = ref([])
const lista_categorias_hito = ref([]) // [{ nombre, seleccionada }]

const mensaje_alerta_formulario = ref('')
const color_alerta = ref('ok')
const guardando = ref(false)
let cargando_datos_iniciales = true

function alternar_categoria_hito(cat) {
  cat.seleccionada = !cat.seleccionada
}

async function cargar_municipios() {
  const f = formulario_hito.value
  lista_municipios.value = f.estado ? await obtener_municipios(f.estado) : []
}
async function cargar_parroquias() {
  const f = formulario_hito.value
  lista_parroquias.value = f.municipio ? await obtener_parroquias(f.estado, f.municipio) : []
}

// Selects en cascada: Estado > Municipio > Parroquia
watch(() => formulario_hito.value.estado, async () => {
  if (cargando_datos_iniciales) return
  formulario_hito.value.municipio = ''
  formulario_hito.value.parroquia = ''
  lista_parroquias.value = []
  await cargar_municipios()
})
watch(() => formulario_hito.value.municipio, async () => {
  if (cargando_datos_iniciales) return
  formulario_hito.value.parroquia = ''
  await cargar_parroquias()
})

onMounted(async () => {
  try {
    const [estados, categorias] = await Promise.all([obtener_estados(), obtener_categorias()])
    lista_estados.value = estados
    let seleccionadas = []

    if (!es_nuevo.value) {
      const h = await obtener_hito(props.hito_id)
      formulario_hito.value = {
        nombre: h.nombre,
        estado: h.nombre_estado,
        municipio: h.nombre_municipio,
        parroquia: h.nombre_parroquia,
        estado_operativo: h.estado,
        acceso: h.libre_acceso ? 'Libre acceso' : 'Con horario',
        apertura: h.hora_apertura?.slice(0, 5) ?? '',
        cierre: h.hora_cierre?.slice(0, 5) ?? '',
        latitud: h.latitud,
        longitud: h.longitud,
        elevacion: h.elevacion
      }
      seleccionadas = h.lista_categorias
      await cargar_municipios()
      await cargar_parroquias()
    }

    lista_categorias_hito.value = categorias.map((c) => ({
      nombre: c.nombre_categoria,
      seleccionada: seleccionadas.includes(c.nombre_categoria)
    }))
  } catch (e) {
    color_alerta.value = 'err'
    mensaje_alerta_formulario.value = `No se pudieron cargar los datos: ${e.message}`
  } finally {
    cargando_datos_iniciales = false
  }
})

async function guardar_hito_boton() {
  const f = formulario_hito.value
  const categorias = lista_categorias_hito.value.filter((c) => c.seleccionada).map((c) => c.nombre)
  if (!categorias.length) {
    color_alerta.value = 'err'
    mensaje_alerta_formulario.value = 'Elige al menos una categoría para el hito.'
    return
  }
  const libre_acceso = f.acceso === 'Libre acceso'
  const datos_hito = {
    nombre: f.nombre.trim(),
    estado: f.estado_operativo,
    libre_acceso,
    hora_apertura: libre_acceso ? null : (f.apertura || null),
    hora_cierre: libre_acceso ? null : (f.cierre || null),
    latitud: f.latitud,
    longitud: f.longitud,
    elevacion: f.elevacion,
    nombre_estado: f.estado,
    nombre_municipio: f.municipio,
    nombre_parroquia: f.parroquia,
    categorias
  }

  guardando.value = true
  try {
    if (es_nuevo.value) await crear_hito(datos_hito)
    else await actualizar_hito(props.hito_id, datos_hito)
    color_alerta.value = 'ok'
    mensaje_alerta_formulario.value = '✓ Hito guardado con éxito en el catálogo.'
    setTimeout(() => {
      emit('navegar', 'hitos')
    }, 1000)
  } catch (e) {
    color_alerta.value = 'err'
    mensaje_alerta_formulario.value = e.message
  } finally {
    guardando.value = false
  }
}
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="hitos"
    ceja_texto="HITOS"
    :titulo_vista="es_nuevo ? 'Crear hito' : 'Editar hito'"
    subtitulo_vista="Registra datos, ubicación, estado y categorías."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div style="margin-bottom: 16px;">
      <button class="btn o" style="padding: 6px 14px; font-size: 12px;" @click="emit('navegar', 'hitos')">
        ← Volver al catálogo de hitos
      </button>
    </div>

    <div v-if="mensaje_alerta_formulario" :class="['ban', color_alerta === 'err' ? 'ban-err' : '']">
      {{ mensaje_alerta_formulario }}
    </div>

    <form @submit.prevent="guardar_hito_boton">
      <div class="g2 l2">
        <!-- Izquierda: Datos Generales -->
        <div class="c">
          <h3>Datos generales</h3>
          <div class="f">
            <div class="s2">
              <label>Nombre del hito *</label>
              <input v-model="formulario_hito.nombre" type="text" maxlength="120" placeholder="Panteón Nacional" required />
            </div>

            <div>
              <label>Estado *</label>
              <select v-model="formulario_hito.estado" required>
                <option value="" disabled>Elegir…</option>
                <option v-for="e in lista_estados" :key="e.nombre_estado">{{ e.nombre_estado }}</option>
              </select>
            </div>

            <div>
              <label>Municipio *</label>
              <select v-model="formulario_hito.municipio" required :disabled="!formulario_hito.estado">
                <option value="" disabled>Elegir…</option>
                <option v-for="m in lista_municipios" :key="m.nombre_municipio">{{ m.nombre_municipio }}</option>
              </select>
            </div>

            <div>
              <label>Parroquia *</label>
              <select v-model="formulario_hito.parroquia" required :disabled="!formulario_hito.municipio">
                <option value="" disabled>Elegir…</option>
                <option v-for="p in lista_parroquias" :key="p.nombre_parroquia">{{ p.nombre_parroquia }}</option>
              </select>
            </div>

            <div>
              <label>Estado operativo *</label>
              <select v-model="formulario_hito.estado_operativo">
                <option v-for="e in ESTADOS_OPERATIVOS_HITO" :key="e.valor" :value="e.valor">{{ e.etiqueta }}</option>
              </select>
            </div>

            <div class="s2">
              <label>Categorías * (una o varias)</label>
              <div>
                <span
                  v-for="cat in lista_categorias_hito"
                  :key="cat.nombre"
                  :class="['chip', cat.seleccionada ? 'y' : '']"
                  style="cursor: pointer; user-select: none; font-size: 12px; padding: 6px 12px;"
                  @click="alternar_categoria_hito(cat)"
                >
                  {{ cat.nombre }} {{ cat.seleccionada ? '✓' : '' }}
                </span>
              </div>
            </div>
          </div>
        </div>

        <!-- Derecha: Acceso y Ubicación -->
        <div>
          <!-- Acceso -->
          <div class="c" style="margin-bottom: 16px;">
            <h3>Acceso</h3>
            <div class="row">
              <label style="cursor: pointer; display: flex; align-items: center; gap: 6px;">
                <input
                  type="radio"
                  name="acceso"
                  value="Libre acceso"
                  v-model="formulario_hito.acceso"
                  style="width: auto;"
                />
                Libre acceso
              </label>
              <label style="cursor: pointer; display: flex; align-items: center; gap: 6px;">
                <input
                  type="radio"
                  name="acceso"
                  value="Con horario"
                  v-model="formulario_hito.acceso"
                  style="width: auto;"
                />
                Con horario
              </label>
            </div>
            <div class="f" style="margin-top: 12px;">
              <div>
                <label>Apertura</label>
                <input
                  v-model="formulario_hito.apertura"
                  type="time"
                  :disabled="formulario_hito.acceso === 'Libre acceso'"
                  :required="formulario_hito.acceso === 'Con horario'"
                />
              </div>
              <div>
                <label>Cierre</label>
                <input
                  v-model="formulario_hito.cierre"
                  type="time"
                  :disabled="formulario_hito.acceso === 'Libre acceso'"
                  :required="formulario_hito.acceso === 'Con horario'"
                />
              </div>
            </div>
          </div>

          <!-- Ubicación -->
          <div class="c">
            <h3>Ubicación</h3>
            <div class="f">
              <div>
                <label>Latitud *</label>
                <input v-model.number="formulario_hito.latitud" type="number" step="any" placeholder="10.5061" required />
              </div>
              <div>
                <label>Longitud *</label>
                <input v-model.number="formulario_hito.longitud" type="number" step="any" placeholder="-66.9146" required />
              </div>
              <div class="s2">
                <label>Elevación (m) *</label>
                <input v-model.number="formulario_hito.elevacion" type="number" step="any" placeholder="925" required />
              </div>
            </div>
            <p style="font-size: 12px; color: #8a6a52; margin-top: 8px;">
              Dos hitos pueden compartir coordenadas.
            </p>
          </div>
        </div>
      </div>

      <!-- Botones de Acción -->
      <div class="row end">
        <button type="button" class="btn o" @click="emit('navegar', 'hitos')">
          Cancelar
        </button>
        <button type="submit" class="btn" :disabled="guardando">
          {{ guardando ? 'Guardando…' : 'Guardar hito' }}
        </button>
      </div>
    </form>
  </FrameShell>
</template>
