<script setup>
// Visor patrimonial de realidad aumentada (Módulo 1, Andrés). Consulta 5 del
// enunciado: dada una latitud, longitud y elevación, trae los puntos de anclaje
// cercanos con su recurso 3D (GET /api/ar/cercanos). La distancia se calcula en
// el backend (Haversine + diferencia de altura) y dice si el usuario ya está
// dentro del radio de activación de cada recurso.
import { computed, onMounted, ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import { obtener_anclajes_cercanos } from '../services/modulo1_api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' }
})
const emit = defineEmits(['navegar', 'seleccionar_hito', 'cerrar_sesion'])

// Lugares de ejemplo para probar sin estar físicamente ahí
const LUGARES_EJEMPLO = [
  { nombre: 'Plaza Bolívar de Caracas', latitud: 10.5061, longitud: -66.9146, elevacion: 900 },
  { nombre: 'Panteón Nacional', latitud: 10.5134, longitud: -66.9124, elevacion: 920 },
  { nombre: 'Casco histórico de Coro', latitud: 11.4069, longitud: -69.6736, elevacion: 20 },
  { nombre: 'Fortín Solano', latitud: 10.4666, longitud: -68.0167, elevacion: 150 },
  { nombre: 'Capilla de Piedra (Mérida)', latitud: 8.7525, longitud: -70.9283, elevacion: 3140 }
]

const latitud = ref(LUGARES_EJEMPLO[0].latitud)
const longitud = ref(LUGARES_EJEMPLO[0].longitud)
const elevacion = ref(LUGARES_EJEMPLO[0].elevacion)
const radio = ref(500)
const resultados = ref([])
const cargando = ref(false)
const buscando_gps = ref(false)
const mensaje_error = ref('')
const ya_busco = ref(false)

const en_alcance = computed(() => resultados.value.filter((r) => r.dentro_de_activacion))
const mas_cercano = computed(() => resultados.value[0] || null)

async function buscar() {
  mensaje_error.value = ''
  if (latitud.value === '' || longitud.value === '') {
    mensaje_error.value = 'Indica la latitud y la longitud.'
    return
  }
  cargando.value = true
  try {
    resultados.value = await obtener_anclajes_cercanos({
      lat: latitud.value,
      lon: longitud.value,
      elev: elevacion.value,
      radio: radio.value
    })
  } catch (e) {
    mensaje_error.value = `No se pudo consultar: ${e.message}`
    resultados.value = []
  } finally {
    cargando.value = false
    ya_busco.value = true
  }
}

function usar_lugar(lugar) {
  latitud.value = lugar.latitud
  longitud.value = lugar.longitud
  elevacion.value = lugar.elevacion
  buscar()
}

function usar_mi_ubicacion() {
  if (!navigator.geolocation) {
    mensaje_error.value = 'Este navegador no permite obtener la ubicación.'
    return
  }
  buscando_gps.value = true
  navigator.geolocation.getCurrentPosition(
    (pos) => {
      latitud.value = Number(pos.coords.latitude.toFixed(6))
      longitud.value = Number(pos.coords.longitude.toFixed(6))
      if (pos.coords.altitude !== null) elevacion.value = Math.round(pos.coords.altitude)
      buscando_gps.value = false
      buscar()
    },
    () => {
      buscando_gps.value = false
      mensaje_error.value = 'No se pudo obtener tu ubicación (permiso denegado o sin señal).'
    },
    { enableHighAccuracy: true, timeout: 10000 }
  )
}

function ver_hito(id_hito) {
  emit('seleccionar_hito', id_hito)
  emit('navegar', 'hito-detalle')
}

function formato_distancia(m) {
  return m >= 1000 ? `${(m / 1000).toFixed(2)} km` : `${Math.round(m)} m`
}

onMounted(buscar)
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="visor-ra"
    ceja_texto="REALIDAD AUMENTADA"
    titulo_vista="Visor patrimonial"
    subtitulo_vista="Recursos 3D de los hitos cercanos a una posición: reconstrucciones, modelos y guías flotantes."
    @navegar="(destino) => emit('navegar', destino)"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div class="visor-grid">
      <!-- Simulación de la cámara del teléfono -->
      <div class="telefono">
        <div class="camara">
          <div v-if="cargando" class="aviso-camara">Buscando recursos…</div>
          <template v-else-if="mas_cercano">
            <div class="etiqueta-hito">
              🏛 {{ mas_cercano.nombre_hito }}<br />
              <small>{{ formato_distancia(mas_cercano.distancia_m) }} · {{ mas_cercano.id_recurso_3d }}</small>
            </div>
            <div
              class="caja-modelo"
              :class="{ activo: mas_cercano.dentro_de_activacion }"
              :style="{ transform: `rotate(${mas_cercano.rotacion || 0}deg) scale(${Math.min(Math.max(mas_cercano.escala || 1, 0.6), 1.3)})` }"
            >
              <span>{{ mas_cercano.dentro_de_activacion ? '[ Modelo 3D activo ]' : '[ Acércate para activar ]' }}</span>
            </div>
            <div class="brujula">Azimut {{ mas_cercano.azimut }}° · Inclinación {{ mas_cercano.inclinacion }}°</div>
          </template>
          <div v-else-if="ya_busco" class="aviso-camara">No hay recursos de realidad aumentada en este radio.</div>
          <div class="pie-camara">
            <span class="pill blue">{{ en_alcance.length }} en alcance · {{ resultados.length }} cerca</span>
          </div>
        </div>
      </div>

      <div>
        <form class="c" style="margin-bottom: 16px;" @submit.prevent="buscar">
          <h3>Posición de origen</h3>
          <div class="campos">
            <div>
              <label>Latitud</label>
              <input v-model.number="latitud" type="number" step="any" min="-90" max="90" required />
            </div>
            <div>
              <label>Longitud</label>
              <input v-model.number="longitud" type="number" step="any" min="-180" max="180" required />
            </div>
            <div>
              <label>Elevación (m)</label>
              <input v-model.number="elevacion" type="number" step="any" />
            </div>
            <div>
              <label>Radio de búsqueda</label>
              <select v-model.number="radio">
                <option :value="100">100 m</option>
                <option :value="500">500 m</option>
                <option :value="1000">1 km</option>
                <option :value="5000">5 km</option>
              </select>
            </div>
          </div>
          <div class="acciones">
            <button type="button" class="act" :disabled="buscando_gps" @click="usar_mi_ubicacion">
              {{ buscando_gps ? 'Ubicando…' : '📍 Usar mi ubicación' }}
            </button>
            <button type="submit" class="btn r" :disabled="cargando">
              {{ cargando ? 'Buscando…' : 'Buscar recursos' }}
            </button>
          </div>
          <div class="ejemplos">
            <span>Probar en:</span>
            <button v-for="l in LUGARES_EJEMPLO" :key="l.nombre" type="button" class="chip-lugar" @click="usar_lugar(l)">
              {{ l.nombre }}
            </button>
          </div>
        </form>

        <div v-if="mensaje_error" class="error-ra">{{ mensaje_error }}</div>

        <div class="c" style="padding: 0; overflow: hidden;">
          <div style="padding: 18px 20px 10px;">
            <h3 style="margin: 0;">Recursos cercanos ({{ resultados.length }})</h3>
          </div>
          <table>
            <thead>
              <tr>
                <th>Hito</th>
                <th>Recurso 3D</th>
                <th>Distancia</th>
                <th>Orientación</th>
                <th>Estado</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="r in resultados" :key="r.id_anclaje">
                <td>
                  <a href="#" class="enlace-hito" @click.prevent="ver_hito(r.id_hito)">{{ r.nombre_hito }}</a>
                </td>
                <td><code>{{ r.id_recurso_3d }}</code></td>
                <td>{{ formato_distancia(r.distancia_m) }}</td>
                <td class="orientacion">
                  Az {{ r.azimut }}° · Inc {{ r.inclinacion }}° · Rot {{ r.rotacion }}°<br />
                  Altura {{ r.altitud_suelo }} m · Escala {{ r.escala }}
                </td>
                <td>
                  <span :class="['chip', r.dentro_de_activacion ? 'g' : 'd']">
                    {{ r.dentro_de_activacion ? 'En alcance' : 'Fuera del radio' }}
                  </span>
                </td>
              </tr>
              <tr v-if="!cargando && ya_busco && resultados.length === 0">
                <td colspan="5" style="text-align: center; padding: 20px;">
                  No hay puntos de anclaje en ese radio. Prueba un radio mayor u otro lugar.
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>
  </FrameShell>
</template>

<style scoped>
.visor-grid {
  display: grid;
  grid-template-columns: 320px 1fr;
  gap: 20px;
  align-items: start;
}
@media (max-width: 980px) {
  .visor-grid {
    grid-template-columns: 1fr;
  }
  .telefono {
    justify-self: center;
  }
}
.telefono {
  width: 300px;
  height: 560px;
  border: 10px solid #4a240a;
  border-radius: 36px;
  overflow: hidden;
  box-shadow: 0 10px 30px rgba(0, 0, 0, 0.15);
}
.camara {
  position: relative;
  width: 100%;
  height: 100%;
  background: linear-gradient(180deg, #9fc4ea, #c9b48a 60%, #4a6b3a);
}
.etiqueta-hito {
  position: absolute;
  left: 18px;
  right: 18px;
  top: 90px;
  background: rgba(255, 255, 255, 0.95);
  border-radius: 12px;
  padding: 12px;
  font-weight: 700;
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.1);
}
.etiqueta-hito small {
  color: #0b54b8;
  font-weight: 600;
  word-break: break-all;
}
.caja-modelo {
  position: absolute;
  left: 60px;
  top: 250px;
  width: 160px;
  height: 140px;
  border: 3px dashed #9aa5b1;
  border-radius: 14px;
  display: grid;
  place-items: center;
  text-align: center;
  padding: 8px;
  background: rgba(255, 255, 255, 0.35);
  font-weight: 700;
  color: #4a240a;
  transition: transform 0.3s;
}
.caja-modelo.activo {
  border-color: #f7aa2b;
  background: rgba(255, 255, 255, 0.55);
}
.brujula {
  position: absolute;
  left: 0;
  right: 0;
  top: 410px;
  text-align: center;
  font-size: 12px;
  font-weight: 700;
  color: #fff;
  text-shadow: 0 1px 3px rgba(0, 0, 0, 0.5);
}
.aviso-camara {
  position: absolute;
  left: 20px;
  right: 20px;
  top: 220px;
  text-align: center;
  background: rgba(255, 255, 255, 0.9);
  border-radius: 12px;
  padding: 14px;
  font-weight: 600;
}
.pie-camara {
  position: absolute;
  bottom: 22px;
  left: 0;
  right: 0;
  text-align: center;
}
.campos {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(140px, 1fr));
  gap: 12px;
}
.acciones {
  display: flex;
  justify-content: flex-end;
  gap: 8px;
  margin-top: 12px;
}
.ejemplos {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px;
  margin-top: 12px;
  font-size: 12.5px;
  color: #7c6a58;
}
.chip-lugar {
  border: 1px solid #d9cdbb;
  background: #fffdf9;
  border-radius: 999px;
  padding: 4px 10px;
  font-size: 12px;
  cursor: pointer;
}
.chip-lugar:hover {
  background: #f5efe6;
}
.enlace-hito {
  font-weight: 700;
  color: #0b54b8;
}
.orientacion {
  font-size: 12px;
  color: #5a4a3a;
}
.error-ra {
  background: #fdecec;
  border: 1px solid #f5b5b5;
  color: #9e1c1c;
  padding: 10px 14px;
  border-radius: 8px;
  font-size: 13px;
  margin-bottom: 12px;
}
</style>
