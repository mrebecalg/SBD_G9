<script setup>
// Catálogo de hitos turísticos (Módulo 1). Datos reales desde la base vía
// backend/modulo1: filtros, orden por columna y paginado se resuelven en la API.
import { ref, computed, onMounted, watch } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import {
  obtener_hitos, obtener_todos_los_hitos, eliminar_hito, obtener_categorias, obtener_estados,
  ESTADOS_OPERATIVOS_HITO, info_estado_operativo
} from '../services/modulo1_api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Institución' },
  clave_rol_actual: { type: String, default: 'i' }
})

const emit = defineEmits(['navegar', 'seleccionar_hito', 'cambiar_rol', 'cerrar_sesion'])

// Solo la Institución administra el catálogo; los demás roles lo consultan
const es_institucion = computed(() => (props.clave_rol_actual || '').toLowerCase() === 'i')

const lista_hitos = ref([])
const total_hitos = ref(0)
const cargando_hitos = ref(false)
const mensaje_alerta = ref('')
const color_alerta = ref('ok')

const lista_categorias = ref([])
const lista_estados = ref([])

const busqueda_texto_filtro = ref('')
// Opciones del buscador: todos los hitos y sus parroquias, para elegir de la lista
const opciones_busqueda_hitos = ref([])
const categoria_seleccionada_filtro = ref('Todas')
const estado_operativo_filtro = ref('Todos')
const region_seleccionada_filtro = ref('Todos')

const columna_orden = ref('nombre')
const direccion_orden = ref('asc')
const pagina_actual = ref(1)
const tamano_pagina = 10

const total_paginas = computed(() => Math.max(1, Math.ceil(total_hitos.value / tamano_pagina)))

async function cargar_hitos() {
  cargando_hitos.value = true
  try {
    const respuesta = await obtener_hitos({
      page: pagina_actual.value,
      size: tamano_pagina,
      sort: columna_orden.value,
      dir: direccion_orden.value,
      q: busqueda_texto_filtro.value.trim(),
      categoria: categoria_seleccionada_filtro.value === 'Todas' ? '' : categoria_seleccionada_filtro.value,
      estado_operativo: estado_operativo_filtro.value === 'Todos' ? '' : estado_operativo_filtro.value,
      estado: region_seleccionada_filtro.value === 'Todos' ? '' : region_seleccionada_filtro.value
    })
    lista_hitos.value = respuesta.items
    total_hitos.value = respuesta.total
  } catch (e) {
    mostrar_alerta(`No se pudo cargar el catálogo: ${e.message}`, 'err')
  } finally {
    cargando_hitos.value = false
  }
}

function mostrar_alerta(texto, color = 'ok') {
  mensaje_alerta.value = texto
  color_alerta.value = color
  if (color === 'ok') setTimeout(() => { mensaje_alerta.value = '' }, 3000)
}

// Trae los nombres de todos los hitos para la lista del buscador
async function cargar_opciones_busqueda() {
  const hitos = await obtener_todos_los_hitos()
  const parroquias = [...new Set(hitos.map((h) => h.nombre_parroquia).filter(Boolean))].sort((a, b) => a.localeCompare(b, 'es'))
  opciones_busqueda_hitos.value = [
    ...hitos.map((h) => ({
      valor: h.nombre,
      etiqueta: h.nombre,
      detalle: [h.nombre_parroquia, h.nombre_estado].filter(Boolean).join(' · ')
    })),
    ...parroquias.map((p) => ({ valor: p, etiqueta: p, detalle: 'Parroquia (todos sus hitos)' }))
  ]
}

onMounted(async () => {
  cargar_hitos()
  cargar_opciones_busqueda().catch((e) => mostrar_alerta(`No se pudo cargar la lista de búsqueda: ${e.message}`, 'err'))
  try {
    const [cats, estados] = await Promise.all([obtener_categorias(), obtener_estados()])
    lista_categorias.value = cats
    lista_estados.value = estados
  } catch (e) {
    mostrar_alerta(`No se pudieron cargar los filtros: ${e.message}`, 'err')
  }
})

// Al cambiar un filtro se vuelve a la página 1 (la búsqueda espera a que dejes de escribir)
let temporizador_busqueda = null
watch(busqueda_texto_filtro, () => {
  clearTimeout(temporizador_busqueda)
  temporizador_busqueda = setTimeout(() => { pagina_actual.value = 1; cargar_hitos() }, 300)
})
watch([categoria_seleccionada_filtro, estado_operativo_filtro, region_seleccionada_filtro], () => {
  pagina_actual.value = 1
  cargar_hitos()
})

function ordenar_por(columna) {
  if (columna_orden.value === columna) {
    direccion_orden.value = direccion_orden.value === 'asc' ? 'desc' : 'asc'
  } else {
    columna_orden.value = columna
    direccion_orden.value = 'asc'
  }
  cargar_hitos()
}

function flecha_orden(columna) {
  if (columna_orden.value !== columna) return '⇅'
  return direccion_orden.value === 'asc' ? '↑' : '↓'
}

function ir_a_pagina(numero) {
  if (numero < 1 || numero > total_paginas.value || numero === pagina_actual.value) return
  pagina_actual.value = numero
  cargar_hitos()
}

// Hasta 5 botones de página alrededor de la actual
const paginas_visibles = computed(() => {
  const inicio = Math.max(1, Math.min(pagina_actual.value - 2, total_paginas.value - 4))
  const fin = Math.min(total_paginas.value, inicio + 4)
  return Array.from({ length: fin - inicio + 1 }, (_, i) => inicio + i)
})

function limpiar_filtros_boton() {
  busqueda_texto_filtro.value = ''
  categoria_seleccionada_filtro.value = 'Todas'
  estado_operativo_filtro.value = 'Todos'
  region_seleccionada_filtro.value = 'Todos'
}

function ver_detalle(id_hito) {
  emit('seleccionar_hito', id_hito)
  emit('navegar', 'hito-detalle')
}

function editar_hito(id_hito) {
  emit('seleccionar_hito', id_hito)
  emit('navegar', 'hito-form')
}

function nuevo_hito() {
  emit('seleccionar_hito', null)
  emit('navegar', 'hito-form')
}

async function eliminar_hito_boton(h) {
  if (!confirm(`¿Eliminar el hito "${h.nombre}"? También se borran sus eventos y puntos de anclaje.`)) return
  try {
    await eliminar_hito(h.id_hito)
    mostrar_alerta(`✓ Hito "${h.nombre}" eliminado.`)
    if (lista_hitos.value.length === 1 && pagina_actual.value > 1) pagina_actual.value--
    cargar_hitos()
  } catch (e) {
    mostrar_alerta(e.message, 'err')
  }
}

function texto_ubicacion(h) {
  return `${h.nombre_estado} · ${h.nombre_municipio} · ${h.nombre_parroquia}`
}
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="hitos"
    ceja_texto="CATÁLOGO"
    titulo_vista="Hitos turísticos"
    subtitulo_vista="Busca, ordena y administra los puntos de interés de Venezuela."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div v-if="mensaje_alerta" :class="['ban', color_alerta === 'err' ? 'ban-err' : '']">
      {{ mensaje_alerta }}
    </div>

    <!-- Tarjeta de Filtros -->
    <div class="c" style="margin-bottom: 20px;">
      <div class="g4">
        <div>
          <label>Búsqueda</label>
          <SelectorLista
            v-model="busqueda_texto_filtro"
            :opciones="opciones_busqueda_hitos"
            placeholder="Elegir hito o parroquia…"
          />
        </div>
        <div>
          <label>Categoría</label>
          <select v-model="categoria_seleccionada_filtro">
            <option>Todas</option>
            <option v-for="c in lista_categorias" :key="c.nombre_categoria">{{ c.nombre_categoria }}</option>
          </select>
        </div>
        <div>
          <label>Estado operativo</label>
          <select v-model="estado_operativo_filtro">
            <option>Todos</option>
            <option v-for="e in ESTADOS_OPERATIVOS_HITO" :key="e.valor" :value="e.valor">{{ e.etiqueta }}</option>
          </select>
        </div>
        <div>
          <label>Estado</label>
          <select v-model="region_seleccionada_filtro">
            <option>Todos</option>
            <option v-for="e in lista_estados" :key="e.nombre_estado">{{ e.nombre_estado }}</option>
          </select>
        </div>
      </div>

      <div class="row end">
        <button class="btn o" @click="limpiar_filtros_boton">Limpiar</button>
        <button class="btn" @click="emit('navegar', 'abiertos-ahora')">🕒 Abiertos ahora</button>
        <template v-if="es_institucion">
          <button class="btn o" @click="emit('navegar', 'categorias')">Categorías</button>
          <button class="btn o" @click="emit('navegar', 'territorio')">Territorio</button>
          <button class="btn y" @click="nuevo_hito">+ Nuevo hito</button>
        </template>
      </div>
    </div>

    <!-- Tabla de Datos -->
    <div class="c" style="padding: 0; overflow: hidden;">
      <table>
        <thead>
          <tr>
            <th style="cursor: pointer;" @click="ordenar_por('nombre')">Nombre {{ flecha_orden('nombre') }}</th>
            <th style="cursor: pointer;" @click="ordenar_por('categorias')">Categoría {{ flecha_orden('categorias') }}</th>
            <th style="cursor: pointer;" @click="ordenar_por('nombre_estado')">Estado · Municipio · Parroquia {{ flecha_orden('nombre_estado') }}</th>
            <th style="cursor: pointer;" @click="ordenar_por('estado')">Estado operativo {{ flecha_orden('estado') }}</th>
            <th style="cursor: pointer;" @click="ordenar_por('elevacion')">Elev. (m) {{ flecha_orden('elevacion') }}</th>
            <th style="text-align: right; padding-right: 20px;">Acciones</th>
          </tr>
        </thead>
        <tbody>
          <tr v-if="cargando_hitos && !lista_hitos.length">
            <td colspan="6" style="text-align: center; padding: 24px;">Cargando hitos…</td>
          </tr>
          <tr v-else-if="!lista_hitos.length">
            <td colspan="6" style="text-align: center; padding: 24px;">No hay hitos con esos filtros.</td>
          </tr>
          <tr v-for="h in lista_hitos" :key="h.id_hito">
            <td>
              <b style="cursor: pointer; color: #0B54B8;" @click="ver_detalle(h.id_hito)">
                {{ h.nombre }}
              </b>
            </td>
            <td>{{ h.categorias }}</td>
            <td>{{ texto_ubicacion(h) }}</td>
            <td>
              <span :class="['chip', info_estado_operativo(h.estado).chip]">
                {{ info_estado_operativo(h.estado).etiqueta }}
              </span>
            </td>
            <td>{{ h.elevacion }}</td>
            <td style="text-align: right; padding-right: 20px;">
              <span
                style="cursor: pointer; margin-right: 12px; font-size: 15px;"
                title="Ver detalle"
                @click="ver_detalle(h.id_hito)"
              >👁️</span>
              <template v-if="es_institucion">
                <span
                  style="cursor: pointer; margin-right: 12px; font-size: 15px;"
                  title="Editar"
                  @click="editar_hito(h.id_hito)"
                >✎</span>
                <span
                  style="cursor: pointer; color: #C70D0E; font-size: 15px;"
                  title="Eliminar"
                  @click="eliminar_hito_boton(h)"
                >🗑</span>
              </template>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Paginación -->
    <div class="row sp" style="margin-top: 16px;">
      <span>Mostrando {{ lista_hitos.length }} de {{ total_hitos }} hitos</span>
      <span class="row" style="gap: 4px;">
        <span class="chip" style="cursor: pointer;" @click="ir_a_pagina(pagina_actual - 1)">‹</span>
        <span
          v-for="n in paginas_visibles"
          :key="n"
          :class="['chip', n === pagina_actual ? 'y' : '']"
          style="cursor: pointer;"
          @click="ir_a_pagina(n)"
        >{{ n }}</span>
        <span class="chip" style="cursor: pointer;" @click="ir_a_pagina(pagina_actual + 1)">›</span>
      </span>
    </div>
  </FrameShell>
</template>
