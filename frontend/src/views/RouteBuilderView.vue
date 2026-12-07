<script setup>
import { ref, computed, onMounted } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import {
  obtener_rutas_dinamicas,
  crear_ruta_dinamica,
  actualizar_ruta_dinamica,
  eliminar_ruta_dinamica
} from '../services/modulo2_api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

// ---- Estado ----
const vista_actual = ref('constructor') // 'constructor' | 'listado'
const lista_rutas_dinamicas = ref([])
const cargando_rutas = ref(false)
const mensaje_confirmacion_ruta = ref('')
const color_mensaje = ref('ok')
const modo_formulario = ref('nuevo') // 'nuevo' | 'editar'
const id_ruta_editando = ref(null)

const busqueda_hito_ruta = ref('')

const hitos_disponibles_catalogo = ref([
  { id: 1, nombre: 'Panteón Nacional', cat: 'Monumento histórico' },
  { id: 2, nombre: 'Plaza Bolívar de Caracas', cat: 'Plaza' },
  { id: 3, nombre: 'Casa Natal del Libertador', cat: 'Museo' },
  { id: 4, nombre: 'Teleférico Warairarepano', cat: 'Mirador' },
  { id: 5, nombre: 'Mural de Cruz-Diez', cat: 'Arte urbano' },
  { id: 6, nombre: 'Mercado Principal de Chacao', cat: 'Mercado tradicional' },
  { id: 7, nombre: 'Teatro Teresa Carreño', cat: 'Teatro' },
  { id: 8, nombre: 'Parque del Este', cat: 'Parque' }
])

const mi_ruta_personalizada = ref([])

const nombre_ruta_dinamica = ref('')

const opciones_transporte_ruta = ref([
  { etiqueta: 'a pie', seleccionada: true },
  { etiqueta: 'bicicleta', seleccionada: false },
  { etiqueta: 'transporte público', seleccionada: true },
  { etiqueta: 'vehículo adaptado', seleccionada: false }
])

const hora_inicio_recorrido = ref('09:00')
const tipo_accesibilidad_ruta = ref('Ninguna')

// El buscador lista los hitos y las categorías disponibles para elegir uno
const opciones_busqueda_hito = computed(() => [
  ...hitos_disponibles_catalogo.value.map(h => ({ valor: h.nombre, etiqueta: h.nombre, detalle: h.cat })),
  ...[...new Set(hitos_disponibles_catalogo.value.map(h => h.cat))].map(c => ({ valor: c, etiqueta: c, detalle: 'Categoría' }))
])

const hitos_disponibles_filtrados = computed(() => {
  if (!busqueda_hito_ruta.value) return hitos_disponibles_catalogo.value
  return hitos_disponibles_catalogo.value.filter(h =>
    h.nombre === busqueda_hito_ruta.value || h.cat === busqueda_hito_ruta.value
  )
})

function mostrar_alerta(msg, tipo = 'ok') {
  mensaje_confirmacion_ruta.value = msg
  color_mensaje.value = tipo
  setTimeout(() => mensaje_confirmacion_ruta.value = '', 4500)
}

function agregar_hito_a_ruta(h) {
  if (mi_ruta_personalizada.value.some(item => item.nombre === h.nombre)) {
    mostrar_alerta('Este hito ya forma parte de tu secuencia de recorrido.', 'err')
    return
  }
  mi_ruta_personalizada.value.push({ id: Date.now(), nombre: h.nombre })
}

function eliminar_hito_de_ruta(indice) {
  mi_ruta_personalizada.value.splice(indice, 1)
}

function subir_posicion_hito(indice) {
  if (indice > 0) {
    const item = mi_ruta_personalizada.value.splice(indice, 1)[0]
    mi_ruta_personalizada.value.splice(indice - 1, 0, item)
  }
}

function bajar_posicion_hito(indice) {
  if (indice < mi_ruta_personalizada.value.length - 1) {
    const item = mi_ruta_personalizada.value.splice(indice, 1)[0]
    mi_ruta_personalizada.value.splice(indice + 1, 0, item)
  }
}

function resetear_constructor() {
  nombre_ruta_dinamica.value = ''
  mi_ruta_personalizada.value = []
  opciones_transporte_ruta.value.forEach(o => o.seleccionada = false)
  opciones_transporte_ruta.value[0].seleccionada = true
  hora_inicio_recorrido.value = '09:00'
  tipo_accesibilidad_ruta.value = 'Ninguna'
  modo_formulario.value = 'nuevo'
  id_ruta_editando.value = null
}

async function cargar_rutas_dinamicas() {
  cargando_rutas.value = true
  try {
    lista_rutas_dinamicas.value = await obtener_rutas_dinamicas()
  } catch (e) {
    mostrar_alerta('⚠ No se pudo conectar con el backend.', 'err')
  } finally {
    cargando_rutas.value = false
  }
}

async function guardar_ruta_boton() {
  if (!nombre_ruta_dinamica.value.trim()) {
    mostrar_alerta('Debes asignar un nombre a tu ruta personalizada.', 'err')
    return
  }

  if (mi_ruta_personalizada.value.length < 2) {
    mostrar_alerta('Una ruta debe tener al menos 2 hitos (origen y destino).', 'err')
    return
  }

  const transporte_seleccionado = opciones_transporte_ruta.value
    .filter(o => o.seleccionada)
    .map(o => o.etiqueta)

  if (transporte_seleccionado.length === 0) {
    mostrar_alerta('Debes seleccionar al menos una preferencia de transporte para tu ruta.', 'err')
    return
  }

  const datos = {
    nombre: nombre_ruta_dinamica.value,
    usuario: props.rol_actual || 'visitante_01',
    hitos: mi_ruta_personalizada.value.map(h => h.nombre),
    transporte: transporte_seleccionado,
    hora_inicio: hora_inicio_recorrido.value,
    accesibilidad: tipo_accesibilidad_ruta.value
  }

  try {
    if (modo_formulario.value === 'editar') {
      await actualizar_ruta_dinamica(id_ruta_editando.value, datos)
      mostrar_alerta('✓ Ruta dinámica actualizada con éxito.')
    } else {
      await crear_ruta_dinamica(datos)
      mostrar_alerta('✓ ¡Ruta dinámica creada con éxito!')
    }
    resetear_constructor()
    await cargar_rutas_dinamicas()
  } catch (e) {
    mostrar_alerta('✕ Error: ' + e.message, 'err')
  }
}

function editar_ruta_dinamica_boton(ruta) {
  modo_formulario.value = 'editar'
  id_ruta_editando.value = ruta.id
  nombre_ruta_dinamica.value = ruta.nombre
  mi_ruta_personalizada.value = (ruta.hitos || []).map((h, i) => ({ id: Date.now() + i, nombre: h }))
  opciones_transporte_ruta.value.forEach(o => {
    o.seleccionada = (ruta.transporte || []).includes(o.etiqueta.toLowerCase())
  })
  hora_inicio_recorrido.value = ruta.hora_inicio || '09:00'
  tipo_accesibilidad_ruta.value = ruta.accesibilidad || 'Ninguna'
  vista_actual.value = 'constructor'
}

async function eliminar_ruta_dinamica_boton(id_ruta) {
  if (!confirm('¿Eliminar esta ruta dinámica?')) return
  try {
    await eliminar_ruta_dinamica(id_ruta)
    mostrar_alerta('✓ Ruta dinámica eliminada.')
    await cargar_rutas_dinamicas()
  } catch (e) {
    mostrar_alerta('✕ Error: ' + e.message, 'err')
  }
}

onMounted(cargar_rutas_dinamicas)
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="rutas"
    ceja_texto="MI RUTA"
    titulo_vista="Constructor de ruta dinámica"
    subtitulo_vista="Elige hitos, define el orden y tus preferencias de transporte."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div style="margin-bottom: 16px; display: flex; gap: 8px;">
      <button class="btn o" style="padding: 6px 14px; font-size: 12px;" @click="emit('navegar', 'rutas')">
        ← Volver a rutas
      </button>
      <button
        :class="['btn', vista_actual === 'constructor' ? '' : 'o']"
        style="padding: 6px 14px; font-size: 12px;"
        @click="vista_actual = 'constructor'"
      >🛠 Constructor</button>
      <button
        :class="['btn', vista_actual === 'listado' ? '' : 'o']"
        style="padding: 6px 14px; font-size: 12px;"
        @click="vista_actual = 'listado'"
      >📋 Mis rutas guardadas</button>
    </div>

    <div v-if="mensaje_confirmacion_ruta" :class="['ban', color_mensaje === 'err' ? 'ban-err' : '']">
      {{ mensaje_confirmacion_ruta }}
    </div>

    <!-- ===================== CONSTRUCTOR ===================== -->
    <div v-if="vista_actual === 'constructor'">
      <!-- Nombre de la ruta -->
      <div class="c" style="margin-bottom: 16px;">
        <label><b>Nombre de tu ruta personalizada *</b></label>
        <input v-model="nombre_ruta_dinamica" type="text" placeholder="Mi ruta Caracas histórica" style="margin-top: 6px;" />
        <small v-if="modo_formulario === 'editar'" style="color: #0B54B8;">Editando ruta #{{ id_ruta_editando }}</small>
      </div>

      <div class="g3">
        <!-- Columna 1: Hitos disponibles -->
        <div class="c">
          <h3>1. Hitos disponibles</h3>
          <SelectorLista
            v-model="busqueda_hito_ruta"
            :opciones="opciones_busqueda_hito"
            placeholder="Elegir hito o categoría…"
            style="margin-bottom: 12px;"
          />
          <div v-for="h in hitos_disponibles_filtrados" :key="h.id" class="it">
            <div style="flex: 1;">
              <b>{{ h.nombre }}</b><br>
              <small style="color: #8a6a52;">{{ h.cat }}</small>
            </div>
            <button class="btn o" style="padding: 6px 12px; font-size: 11px;" @click="agregar_hito_a_ruta(h)">
              + Añadir
            </button>
          </div>
        </div>

        <!-- Columna 2: Orden de visita -->
        <div class="c">
          <h3>2. Orden de visita (mínimo 2 hitos)</h3>
          <div v-if="mi_ruta_personalizada.length === 0" style="color: #8a6a52; padding: 20px 0; text-align: center;">
            Añade al menos 2 hitos desde la columna izquierda
          </div>
          <div v-for="(item, idx) in mi_ruta_personalizada" :key="item.id" class="it">
            <span class="n">{{ idx + 1 }}</span>
            <span style="flex: 1; font-weight: 600; font-size: 13px;">{{ item.nombre }}</span>
            <div class="row" style="gap: 6px;">
              <button class="act" style="padding: 4px 8px; font-size: 11px;" title="Subir" :disabled="idx === 0" @click="subir_posicion_hito(idx)">↑</button>
              <button class="act" style="padding: 4px 8px; font-size: 11px;" title="Bajar" :disabled="idx === mi_ruta_personalizada.length - 1" @click="bajar_posicion_hito(idx)">↓</button>
              <button class="act" style="padding: 4px 8px; font-size: 11px; color: #C70D0E;" title="Quitar" @click="eliminar_hito_de_ruta(idx)">✕</button>
            </div>
          </div>
          <p style="color: #8a6a52; font-size: 12px; margin-top: 14px;">
            Usa los botones ↑ ↓ para ordenar tu recorrido.
          </p>
        </div>

        <!-- Columna 3: Preferencias -->
        <div class="c">
          <h3>3. Preferencias</h3>
          <label>Modos de transporte permitidos *</label>
          <div>
            <span
              v-for="opt in opciones_transporte_ruta"
              :key="opt.etiqueta"
              :class="['chip', opt.seleccionada ? 'y' : '']"
              style="cursor: pointer; user-select: none; margin: 3px;"
              @click="opt.seleccionada = !opt.seleccionada"
            >
              {{ opt.etiqueta }} {{ opt.seleccionada ? '✓' : '' }}
            </span>
          </div>

          <div class="f" style="margin-top: 14px;">
            <div>
              <label>Hora de inicio</label>
              <input v-model="hora_inicio_recorrido" type="time" />
            </div>
            <div>
              <label>Accesibilidad</label>
              <select v-model="tipo_accesibilidad_ruta">
                <option>Ninguna</option>
                <option>Movilidad reducida</option>
                <option>Visual</option>
                <option>Auditiva</option>
              </select>
            </div>
          </div>

          <div class="c" style="background: #FBF4E6; margin-top: 18px; border: 1px solid #eadfcb;">
            <b>Resumen</b><br>
            <span style="font-size: 13px; color: #4A240A;">
              {{ mi_ruta_personalizada.length }} hitos · {{ (mi_ruta_personalizada.length * 50 / 60).toFixed(1) }} h aprox. · {{ (mi_ruta_personalizada.length * 1.35).toFixed(1) }} km
            </span>
          </div>

          <div class="row end" style="gap: 8px; margin-top: 12px;">
            <button v-if="modo_formulario === 'editar'" class="btn o" @click="resetear_constructor">Cancelar</button>
            <button class="btn" style="width: 100%;" @click="guardar_ruta_boton">
              {{ modo_formulario === 'editar' ? 'Actualizar ruta dinámica' : 'Guardar ruta dinámica' }}
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- ===================== LISTADO DE RUTAS GUARDADAS ===================== -->
    <div v-if="vista_actual === 'listado'">
      <div class="c" style="padding: 0; overflow: hidden;">
        <div style="padding: 16px 20px 10px; display: flex; justify-content: space-between; align-items: center;">
          <h3 style="margin: 0;">Mis rutas dinámicas</h3>
          <span v-if="cargando_rutas" style="font-size: 12px; color: #8a6a52;">Cargando…</span>
        </div>
        <table>
          <thead>
            <tr>
              <th>Nombre</th>
              <th>Hitos</th>
              <th>Duración</th>
              <th>Distancia</th>
              <th>Transporte</th>
              <th style="text-align: right; padding-right: 14px;">Acc.</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="r in lista_rutas_dinamicas" :key="r.id">
              <td><b>{{ r.nombre }}</b></td>
              <td>{{ (r.hitos || []).length }} hitos</td>
              <td>{{ r.duracion_estimada }}</td>
              <td>{{ r.distancia_estimada }}</td>
              <td>
                <span v-for="t in (r.transporte || [])" :key="t" class="chip" style="font-size: 10px; margin: 1px;">{{ t }}</span>
              </td>
              <td style="text-align: right; padding-right: 14px;">
                <span style="cursor: pointer; margin-right: 8px;" title="Editar" @click="editar_ruta_dinamica_boton(r)">✎</span>
                <span style="cursor: pointer; color: #C70D0E;" title="Eliminar" @click="eliminar_ruta_dinamica_boton(r.id)">🗑</span>
              </td>
            </tr>
            <tr v-if="!cargando_rutas && lista_rutas_dinamicas.length === 0">
              <td colspan="6" style="text-align: center; color: #8a6a52; padding: 24px;">
                Aún no has guardado rutas personalizadas. Usa el constructor para crear una.
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </FrameShell>
</template>
