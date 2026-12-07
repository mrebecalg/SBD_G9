<script setup>
// Territorio (Módulo 1 · Andrés): Estado > Municipio > Parroquia.
// RER-01: todo estado tiene al menos un municipio y todo municipio al menos
// una parroquia; por eso al crear un estado se pide su primer municipio y
// parroquia, y la base no deja borrar el último municipio o parroquia.
import { ref, computed, onMounted } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import {
  obtener_estados, obtener_municipios, obtener_parroquias,
  crear_estado, crear_municipio, crear_parroquia,
  renombrar_estado, renombrar_municipio, renombrar_parroquia,
  eliminar_estado, eliminar_municipio, eliminar_parroquia
} from '../services/modulo1_api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Institución' },
  clave_rol_actual: { type: String, default: 'i' }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const es_institucion = computed(() => (props.clave_rol_actual || '').toLowerCase() === 'i')

const lista_estados = ref([])
const lista_municipios = ref([])
const lista_parroquias = ref([])
const estado_seleccionado = ref('')
const municipio_seleccionado = ref('')

const nuevo_estado = ref({ estado: '', municipio: '', parroquia: '' })
const nuevo_municipio = ref({ municipio: '', parroquia: '' })
const nueva_parroquia = ref('')

const mensaje_alerta = ref('')
const color_alerta = ref('ok')

function mostrar_alerta(texto, color = 'ok') {
  mensaje_alerta.value = texto
  color_alerta.value = color
  if (color === 'ok') setTimeout(() => { mensaje_alerta.value = '' }, 3000)
}

async function ejecutar(accion, texto_ok) {
  try {
    await accion()
    if (texto_ok) mostrar_alerta(texto_ok)
    return true
  } catch (e) {
    mostrar_alerta(e.message, 'err')
    return false
  }
}

async function cargar_estados() {
  await ejecutar(async () => { lista_estados.value = await obtener_estados() })
}
async function cargar_municipios() {
  lista_municipios.value = estado_seleccionado.value
    ? await obtener_municipios(estado_seleccionado.value) : []
}
async function cargar_parroquias() {
  lista_parroquias.value = municipio_seleccionado.value
    ? await obtener_parroquias(estado_seleccionado.value, municipio_seleccionado.value) : []
}

onMounted(cargar_estados)

async function seleccionar_estado(nombre) {
  estado_seleccionado.value = nombre
  municipio_seleccionado.value = ''
  lista_parroquias.value = []
  await ejecutar(cargar_municipios)
}
async function seleccionar_municipio(nombre) {
  municipio_seleccionado.value = nombre
  await ejecutar(cargar_parroquias)
}

// ------------------------------------------------------------- crear
async function crear_estado_boton() {
  const n = nuevo_estado.value
  const ok = await ejecutar(() => crear_estado(n.estado.trim(), n.municipio.trim(), n.parroquia.trim()),
    `✓ Estado "${n.estado}" creado con su primer municipio y parroquia.`)
  if (ok) {
    const nombre = n.estado.trim()
    nuevo_estado.value = { estado: '', municipio: '', parroquia: '' }
    await cargar_estados()
    await seleccionar_estado(nombre)
  }
}
async function crear_municipio_boton() {
  const n = nuevo_municipio.value
  const ok = await ejecutar(() => crear_municipio(estado_seleccionado.value, n.municipio.trim(), n.parroquia.trim()),
    `✓ Municipio "${n.municipio}" creado.`)
  if (ok) {
    nuevo_municipio.value = { municipio: '', parroquia: '' }
    await cargar_estados()
    await ejecutar(cargar_municipios)
  }
}
async function crear_parroquia_boton() {
  const nombre = nueva_parroquia.value.trim()
  const ok = await ejecutar(() => crear_parroquia(estado_seleccionado.value, municipio_seleccionado.value, nombre),
    `✓ Parroquia "${nombre}" creada.`)
  if (ok) {
    nueva_parroquia.value = ''
    await ejecutar(cargar_parroquias)
  }
}

// ------------------------------------------------------------- renombrar
async function renombrar_estado_boton(nombre) {
  const nuevo = prompt('Nuevo nombre del estado:', nombre)?.trim()
  if (!nuevo || nuevo === nombre) return
  if (await ejecutar(() => renombrar_estado(nombre, nuevo), '✓ Estado renombrado (sus municipios e hitos se actualizan solos).')) {
    await cargar_estados()
    if (estado_seleccionado.value === nombre) estado_seleccionado.value = nuevo
  }
}
async function renombrar_municipio_boton(nombre) {
  const nuevo = prompt('Nuevo nombre del municipio:', nombre)?.trim()
  if (!nuevo || nuevo === nombre) return
  if (await ejecutar(() => renombrar_municipio(estado_seleccionado.value, nombre, nuevo), '✓ Municipio renombrado.')) {
    if (municipio_seleccionado.value === nombre) municipio_seleccionado.value = nuevo
    await ejecutar(cargar_municipios)
  }
}
async function renombrar_parroquia_boton(nombre) {
  const nuevo = prompt('Nuevo nombre de la parroquia:', nombre)?.trim()
  if (!nuevo || nuevo === nombre) return
  if (await ejecutar(() => renombrar_parroquia(estado_seleccionado.value, municipio_seleccionado.value, nombre, nuevo), '✓ Parroquia renombrada.')) {
    await ejecutar(cargar_parroquias)
  }
}

// ------------------------------------------------------------- eliminar
async function eliminar_estado_boton(nombre) {
  if (!confirm(`¿Eliminar el estado "${nombre}" con todos sus municipios y parroquias?`)) return
  if (await ejecutar(() => eliminar_estado(nombre), `✓ Estado "${nombre}" eliminado.`)) {
    if (estado_seleccionado.value === nombre) {
      estado_seleccionado.value = ''
      municipio_seleccionado.value = ''
      lista_municipios.value = []
      lista_parroquias.value = []
    }
    await cargar_estados()
  }
}
async function eliminar_municipio_boton(nombre) {
  if (!confirm(`¿Eliminar el municipio "${nombre}" y sus parroquias?`)) return
  if (await ejecutar(() => eliminar_municipio(estado_seleccionado.value, nombre), `✓ Municipio "${nombre}" eliminado.`)) {
    if (municipio_seleccionado.value === nombre) {
      municipio_seleccionado.value = ''
      lista_parroquias.value = []
    }
    await cargar_estados()
    await ejecutar(cargar_municipios)
  }
}
async function eliminar_parroquia_boton(nombre) {
  if (!confirm(`¿Eliminar la parroquia "${nombre}"?`)) return
  if (await ejecutar(() => eliminar_parroquia(estado_seleccionado.value, municipio_seleccionado.value, nombre), `✓ Parroquia "${nombre}" eliminada.`)) {
    await ejecutar(cargar_parroquias)
  }
}
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="territorio"
    ceja_texto="TERRITORIO"
    titulo_vista="Estados, municipios y parroquias"
    subtitulo_vista="División político-territorial donde se ubican los hitos turísticos."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div style="margin-bottom: 16px;">
      <button class="btn o" style="padding: 6px 14px; font-size: 12px;" @click="emit('navegar', 'hitos')">
        ← Volver al catálogo de hitos
      </button>
    </div>

    <div v-if="mensaje_alerta" :class="['ban', color_alerta === 'err' ? 'ban-err' : '']">
      {{ mensaje_alerta }}
    </div>

    <div class="g3">
      <!-- Estados -->
      <div class="c">
        <h3>Estados ({{ lista_estados.length }})</h3>
        <div style="max-height: 420px; overflow-y: auto;">
          <div
            v-for="e in lista_estados"
            :key="e.nombre_estado"
            class="it"
            :style="estado_seleccionado === e.nombre_estado ? 'background: #FBF4E6;' : ''"
          >
            <span style="flex: 1; cursor: pointer; font-weight: 600;" @click="seleccionar_estado(e.nombre_estado)">
              {{ e.nombre_estado }}
              <small style="font-weight: 400;"> · {{ e.municipios }} mun.</small>
            </span>
            <template v-if="es_institucion">
              <span style="cursor: pointer; margin-right: 8px;" title="Renombrar" @click="renombrar_estado_boton(e.nombre_estado)">✎</span>
              <span style="cursor: pointer; color: #C70D0E;" title="Eliminar" @click="eliminar_estado_boton(e.nombre_estado)">🗑</span>
            </template>
          </div>
        </div>

        <form v-if="es_institucion" class="f" style="margin-top: 16px;" @submit.prevent="crear_estado_boton">
          <div class="s2"><label>Nuevo estado *</label><input v-model="nuevo_estado.estado" maxlength="60" required /></div>
          <div><label>Primer municipio *</label><input v-model="nuevo_estado.municipio" maxlength="80" required /></div>
          <div><label>Primera parroquia *</label><input v-model="nuevo_estado.parroquia" maxlength="80" required /></div>
          <div class="s2 row end"><button type="submit" class="btn">+ Agregar estado</button></div>
        </form>
      </div>

      <!-- Municipios -->
      <div class="c">
        <h3>Municipios <span v-if="estado_seleccionado">de {{ estado_seleccionado }}</span></h3>
        <p v-if="!estado_seleccionado" style="margin: 0;">Elige un estado.</p>
        <div
          v-for="m in lista_municipios"
          :key="m.nombre_municipio"
          class="it"
          :style="municipio_seleccionado === m.nombre_municipio ? 'background: #FBF4E6;' : ''"
        >
          <span style="flex: 1; cursor: pointer; font-weight: 600;" @click="seleccionar_municipio(m.nombre_municipio)">
            {{ m.nombre_municipio }}
          </span>
          <template v-if="es_institucion">
            <span style="cursor: pointer; margin-right: 8px;" title="Renombrar" @click="renombrar_municipio_boton(m.nombre_municipio)">✎</span>
            <span style="cursor: pointer; color: #C70D0E;" title="Eliminar" @click="eliminar_municipio_boton(m.nombre_municipio)">🗑</span>
          </template>
        </div>

        <form v-if="es_institucion && estado_seleccionado" class="f" style="margin-top: 16px;" @submit.prevent="crear_municipio_boton">
          <div><label>Nuevo municipio *</label><input v-model="nuevo_municipio.municipio" maxlength="80" required /></div>
          <div><label>Primera parroquia *</label><input v-model="nuevo_municipio.parroquia" maxlength="80" required /></div>
          <div class="s2 row end"><button type="submit" class="btn">+ Agregar municipio</button></div>
        </form>
      </div>

      <!-- Parroquias -->
      <div class="c">
        <h3>Parroquias <span v-if="municipio_seleccionado">de {{ municipio_seleccionado }}</span></h3>
        <p v-if="!municipio_seleccionado" style="margin: 0;">Elige un municipio.</p>
        <div v-for="p in lista_parroquias" :key="p.nombre_parroquia" class="it">
          <span style="flex: 1; font-weight: 600;">{{ p.nombre_parroquia }}</span>
          <template v-if="es_institucion">
            <span style="cursor: pointer; margin-right: 8px;" title="Renombrar" @click="renombrar_parroquia_boton(p.nombre_parroquia)">✎</span>
            <span style="cursor: pointer; color: #C70D0E;" title="Eliminar" @click="eliminar_parroquia_boton(p.nombre_parroquia)">🗑</span>
          </template>
        </div>

        <form v-if="es_institucion && municipio_seleccionado" class="f" style="margin-top: 16px;" @submit.prevent="crear_parroquia_boton">
          <div class="s2"><label>Nueva parroquia *</label><input v-model="nueva_parroquia" maxlength="80" required /></div>
          <div class="s2 row end"><button type="submit" class="btn">+ Agregar parroquia</button></div>
        </form>
      </div>
    </div>
  </FrameShell>
</template>
