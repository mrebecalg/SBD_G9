<script setup>
// Calculadora de ruta (Módulo 1 · Andrés) — funcionalidad de valor agregado.
// "Calculadora de duración estimada y secuencia para rutas dinámicas": al elegir
// varios hitos les asigna su orden de visita (1, 2, 3...) y suma el tiempo total
// según el modo de traslado. El cálculo lo hace la base con fn_calcular_ruta_dinamica
// (database/territorio/08_calculadora_rutas_dinamicas.sql). Solo consulta: no guarda nada.
import { computed, onMounted, ref, watch } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import { calcular_ruta_dinamica, obtener_todos_los_hitos } from '../services/modulo1_api.js'

defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' }
})

const emit = defineEmits(['navegar', 'seleccionar_hito', 'cambiar_rol', 'cerrar_sesion'])

const MODOS = [
  { valor: 'a pie', etiqueta: '🚶 A pie' },
  { valor: 'bicicleta', etiqueta: '🚲 Bicicleta' },
  { valor: 'transporte público', etiqueta: '🚌 Transporte público' },
  { valor: 'vehículo adaptado', etiqueta: '🚐 Vehículo adaptado' }
]

const todos_los_hitos = ref([])
const elegidos = ref([]) // hitos en el orden elegido por el usuario
const hito_a_agregar = ref('')
const modo = ref('a pie')
const hora_inicio = ref('09:00')
const ordenar_por_cercania = ref(false)

const resultado = ref(null)
const calculando = ref(false)
const mensaje_error = ref('')

// En la lista solo salen los hitos que todavía no están en la ruta
const opciones_hitos = computed(() => {
  const ya = new Set(elegidos.value.map((h) => h.id_hito))
  return todos_los_hitos.value
    .filter((h) => !ya.has(h.id_hito))
    .map((h) => ({
      valor: h.id_hito,
      etiqueta: h.nombre,
      detalle: `${h.nombre_municipio}, ${h.nombre_estado}`
    }))
})

function agregar_hito(id_hito) {
  const hito = todos_los_hitos.value.find((h) => `${h.id_hito}` === `${id_hito}`)
  if (hito) elegidos.value.push(hito)
  hito_a_agregar.value = ''
}

function mover(indice, paso) {
  const lista = [...elegidos.value]
  const [hito] = lista.splice(indice, 1)
  lista.splice(indice + paso, 0, hito)
  elegidos.value = lista
}

function quitar(indice) {
  elegidos.value = elegidos.value.filter((_, i) => i !== indice)
}

function limpiar() {
  elegidos.value = []
  resultado.value = null
  mensaje_error.value = ''
}

// Si la base reordenó por cercanía, se puede adoptar ese orden en la lista
const orden_distinto = computed(() =>
  resultado.value &&
  resultado.value.paradas.map((p) => p.id_hito).join(',') !== elegidos.value.map((h) => h.id_hito).join(',')
)

function usar_orden_sugerido() {
  const por_id = new Map(elegidos.value.map((h) => [h.id_hito, h]))
  elegidos.value = resultado.value.paradas.map((p) => por_id.get(p.id_hito)).filter(Boolean)
  ordenar_por_cercania.value = false
}

async function calcular() {
  mensaje_error.value = ''
  if (elegidos.value.length < 2) {
    resultado.value = null
    return
  }
  calculando.value = true
  try {
    resultado.value = await calcular_ruta_dinamica({
      hitos: elegidos.value.map((h) => h.id_hito),
      modo: modo.value,
      hora_inicio: hora_inicio.value || '09:00',
      ordenar_por_cercania: ordenar_por_cercania.value
    })
  } catch (e) {
    resultado.value = null
    mensaje_error.value = e.message
  } finally {
    calculando.value = false
  }
}

// Se recalcula sola con cada cambio
let temporizador = null
watch([elegidos, modo, hora_inicio, ordenar_por_cercania], () => {
  clearTimeout(temporizador)
  temporizador = setTimeout(calcular, 250)
}, { deep: true })

onMounted(async () => {
  try {
    todos_los_hitos.value = await obtener_todos_los_hitos()
  } catch (e) {
    mensaje_error.value = `No se pudo cargar la lista de hitos: ${e.message}`
  }
})

function duracion(minutos) {
  const h = Math.floor(minutos / 60)
  const m = minutos % 60
  if (!h) return `${m} min`
  return m ? `${h} h ${m} min` : `${h} h`
}

function hora(texto) {
  return (texto || '').slice(0, 5)
}

function distancia(metros) {
  return metros >= 1000 ? `${(metros / 1000).toFixed(1).replace('.', ',')} km` : `${metros} m`
}

function color_aviso(aviso) {
  if (!aviso) return 'g'
  return /no se puede|Ya cerró/i.test(aviso) ? 'r' : 'y'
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
    pestana_activa="calculadora-ruta"
    ceja_texto="CALCULADORA DE RUTA"
    titulo_vista="Arma tu ruta y calcula cuánto dura"
    subtitulo_vista="Elige los hitos que quieres visitar: te damos el orden de visita, la hora de llegada a cada uno y el tiempo total según cómo te muevas."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div v-if="mensaje_error" class="ban ban-err">{{ mensaje_error }}</div>

    <div class="g2 calc">
      <!-- Columna izquierda: hitos y opciones -->
      <div>
        <div class="c" style="margin-bottom: 16px;">
          <h3>1. Hitos de tu ruta</h3>
          <SelectorLista
            v-model="hito_a_agregar"
            :opciones="opciones_hitos"
            placeholder="Elegir un hito para añadir…"
            texto_vacio=""
            @cambio="agregar_hito"
          />
          <p v-if="!elegidos.length" class="vacio">Añade al menos 2 hitos para calcular la ruta.</p>
          <div v-for="(h, i) in elegidos" :key="h.id_hito" class="it">
            <span class="n">{{ i + 1 }}</span>
            <span style="flex: 1;">
              <strong>{{ h.nombre }}</strong><br />
              <small>{{ h.nombre_municipio }}, {{ h.nombre_estado }}</small>
            </span>
            <span class="row" style="gap: 4px;">
              <button class="act" title="Subir" :disabled="i === 0" @click="mover(i, -1)">↑</button>
              <button class="act" title="Bajar" :disabled="i === elegidos.length - 1" @click="mover(i, 1)">↓</button>
              <button class="act" title="Quitar" style="color: #C70D0E;" @click="quitar(i)">✕</button>
            </span>
          </div>
          <div v-if="elegidos.length" class="row end" style="margin-top: 10px;">
            <button class="btn o" style="padding: 6px 14px; font-size: 12px;" @click="limpiar">Vaciar ruta</button>
          </div>
        </div>

        <div class="c">
          <h3>2. ¿Cómo te vas a mover?</h3>
          <div class="modos">
            <button
              v-for="m in MODOS"
              :key="m.valor"
              type="button"
              :class="['modo', { activo: modo === m.valor }]"
              @click="modo = m.valor"
            >
              {{ m.etiqueta }}
            </button>
          </div>
          <div class="g2" style="margin-top: 14px; align-items: end;">
            <div>
              <label>Hora de salida</label>
              <input v-model="hora_inicio" type="time" />
            </div>
            <label class="check">
              <input v-model="ordenar_por_cercania" type="checkbox" />
              Ordenar por cercanía (empieza por el primero)
            </label>
          </div>
          <p class="nota">
            Distancia en línea recta con un 30 % extra por calles. Velocidades: a pie 4,5 km/h, bicicleta 14 km/h,
            transporte público 18 km/h más 10 min de espera por tramo y vehículo adaptado 25 km/h. Los tramos de 500 m
            o menos se hacen a pie. El tiempo de visita depende de la categoría del hito.
          </p>
        </div>
      </div>

      <!-- Columna derecha: resultado -->
      <div class="c">
        <h3>3. Tu ruta</h3>
        <p v-if="!resultado" class="vacio">
          {{ calculando ? 'Calculando…' : 'Aquí verás el orden de visita y la duración total.' }}
        </p>

        <template v-else>
          <div class="resumen">
            <div class="total">
              <small>Duración total</small>
              <strong>{{ duracion(resultado.total_min) }}</strong>
              <small>de {{ hora(resultado.hora_inicio) }} a {{ hora(resultado.paradas[resultado.paradas.length - 1].hora_salida) }}</small>
            </div>
            <div><small>Traslados</small><b>{{ duracion(resultado.traslado_min) }}</b></div>
            <div><small>Visitas</small><b>{{ duracion(resultado.visita_min) }}</b></div>
            <div><small>Esperas</small><b>{{ duracion(resultado.espera_min) }}</b></div>
            <div><small>Distancia</small><b>{{ distancia(resultado.distancia_m) }}</b></div>
          </div>

          <div v-if="orden_distinto" class="ban" style="margin: 12px 0 0;">
            El orden por cercanía es distinto al de tu lista.
            <button class="btn o" style="padding: 4px 10px; font-size: 11px; margin-left: 8px;" @click="usar_orden_sugerido">Usar este orden</button>
          </div>

          <div class="secuencia">
            <div v-for="p in resultado.paradas" :key="p.id_hito" class="paso">
              <div v-if="p.orden > 1" class="tramo">
                ↓ {{ distancia(p.distancia_m) }} · {{ duracion(p.min_traslado) }}
                <span v-if="p.min_espera"> · espera {{ duracion(p.min_espera) }}</span>
              </div>
              <div class="it">
                <span class="n">{{ p.orden }}</span>
                <span style="flex: 1; cursor: pointer;" @click="ver_hito(p.id_hito)">
                  <strong>{{ p.nombre }}</strong><br />
                  <small>{{ hora(p.hora_llegada) }} – {{ hora(p.hora_salida) }} · visita {{ duracion(p.min_visita) }}</small>
                  <small v-if="p.aviso"><br /><span :class="['chip', color_aviso(p.aviso)]">{{ p.aviso }}</span></small>
                </span>
                <small class="acum">{{ duracion(p.min_acumulados) }}</small>
              </div>
            </div>
          </div>
        </template>
      </div>
    </div>
  </FrameShell>
</template>

<style scoped>
.calc {
  align-items: start;
}
/* En pantallas angostas el resultado va debajo, para que no quede apretado */
@media (max-width: 1100px) {
  .calc {
    grid-template-columns: 1fr;
  }
}
.vacio {
  color: #8a6a52;
  font-size: 13px;
  margin: 12px 0 0;
}
.modos {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 8px;
}
.modo {
  border: 1px solid #d9cdbb;
  background: #fff;
  border-radius: 8px;
  padding: 10px;
  font-size: 13px;
  cursor: pointer;
  text-align: left;
}
.modo.activo {
  border-color: #0b54b8;
  background: #eaf1fc;
  color: #0b54b8;
  font-weight: 700;
}
.check {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 13px;
  cursor: pointer;
  padding-bottom: 8px;
}
.check input {
  width: auto;
}
.nota {
  font-size: 11.5px;
  color: #8a6a52;
  margin: 12px 0 0;
}
.resumen {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(95px, 1fr));
  gap: 8px;
}
.resumen > div {
  background: #fbf4e6;
  border-radius: 8px;
  padding: 8px 10px;
  display: flex;
  flex-direction: column;
}
.resumen .total {
  grid-column: 1 / -1;
  background: #0b54b8;
  color: #fff;
}
.resumen .total strong {
  font-size: 28px;
}
.resumen small {
  font-size: 11px;
  opacity: 0.8;
}
.secuencia {
  margin-top: 14px;
}
.tramo {
  font-size: 11.5px;
  color: #8a6a52;
  padding: 2px 0 2px 38px;
}
.acum {
  color: #8a6a52;
  white-space: nowrap;
}
</style>
