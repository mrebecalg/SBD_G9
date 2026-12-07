<script setup>
// Selector con lista desplegable (Andrés). Reemplaza los campos donde antes
// había que escribir lo que se buscaba: al hacer clic muestra TODAS las
// opciones, se puede escribir para filtrar la lista (sin importar tildes ni
// mayúsculas) y solo acepta un valor que esté en la lista.
//
// Uso:
//   <SelectorLista v-model="filtro" :opciones="['Zulia', 'Mérida']" placeholder="Todos los estados" />
//   <SelectorLista v-model="id" :opciones="[{ valor: 1, etiqueta: 'Plaza Bolívar' }]" />
//
// v-model vale '' (o null) cuando no hay nada elegido; la ✕ lo limpia.
import { computed, nextTick, ref, watch } from 'vue'

const props = defineProps({
  modelValue: { type: [String, Number, null], default: '' },
  // Lista de textos o de objetos { valor, etiqueta, detalle? }
  opciones: { type: Array, default: () => [] },
  placeholder: { type: String, default: 'Todos' },
  // Texto de la primera opción, que deja el campo vacío. '' = no mostrarla.
  texto_vacio: { type: String, default: 'Todos' },
  deshabilitado: { type: Boolean, default: false },
  requerido: { type: Boolean, default: false },
  // Versión chica, para las barras de búsqueda encima de las tablas
  compacto: { type: Boolean, default: false },
})
const emit = defineEmits(['update:modelValue', 'cambio'])

const abierto = ref(false)
const texto = ref('')
const resaltado = ref(-1)
const caja = ref(null)
const campo = ref(null)
const lista = ref(null)

function normalizar(v) {
  return String(v ?? '')
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .trim()
}

// Normaliza las opciones a { valor, etiqueta, detalle } y quita repetidas
const opciones_norm = computed(() => {
  const vistas = new Set()
  const salida = []
  for (const o of props.opciones || []) {
    if (o === null || o === undefined || o === '') continue
    const item = typeof o === 'object' ? { valor: o.valor, etiqueta: String(o.etiqueta ?? o.valor), detalle: o.detalle || '' } : { valor: o, etiqueta: String(o), detalle: '' }
    const clave = `${item.valor}`
    if (vistas.has(clave)) continue
    vistas.add(clave)
    salida.push(item)
  }
  return salida
})

const seleccionada = computed(() =>
  opciones_norm.value.find((o) => `${o.valor}` === `${props.modelValue}`) || null
)

const filtradas = computed(() => {
  const q = normalizar(texto.value)
  if (!q || (seleccionada.value && texto.value === seleccionada.value.etiqueta)) return opciones_norm.value
  return opciones_norm.value.filter((o) => normalizar(o.etiqueta).includes(q) || normalizar(o.detalle).includes(q))
})

// Lo que se ve en el campo cuando está cerrado
watch(
  () => [props.modelValue, seleccionada.value],
  () => {
    if (!abierto.value) texto.value = seleccionada.value ? seleccionada.value.etiqueta : ''
  },
  { immediate: true }
)

function abrir() {
  if (props.deshabilitado || abierto.value) return
  abierto.value = true
  resaltado.value = Math.max(0, filtradas.value.findIndex((o) => o === seleccionada.value))
  nextTick(desplazar_a_resaltado)
}

function cerrar() {
  abierto.value = false
  // Si lo escrito no es una opción, se vuelve al valor elegido
  texto.value = seleccionada.value ? seleccionada.value.etiqueta : ''
}

function elegir(opcion) {
  emit('update:modelValue', opcion ? opcion.valor : '')
  emit('cambio', opcion ? opcion.valor : '')
  abierto.value = false
  texto.value = opcion ? opcion.etiqueta : ''
  campo.value?.blur()
  // Si la pantalla vació el campo al elegir (p. ej. "añadir a la lista"),
  // el texto tiene que quedar vacío también
  nextTick(() => {
    if (!abierto.value) texto.value = seleccionada.value ? seleccionada.value.etiqueta : ''
  })
}

function limpiar() {
  elegir(null)
}

function al_escribir() {
  if (!abierto.value) abierto.value = true
  resaltado.value = filtradas.value.length ? 0 : -1
}

function al_salir(evento) {
  // No cerrar si el foco se movió dentro del mismo selector (clic en la lista)
  if (caja.value && evento.relatedTarget && caja.value.contains(evento.relatedTarget)) return
  cerrar()
}

function desplazar_a_resaltado() {
  const el = lista.value?.querySelector('.opcion.resaltada')
  if (el) el.scrollIntoView({ block: 'nearest' })
}

function teclado(evento) {
  if (evento.key === 'ArrowDown') {
    evento.preventDefault()
    if (!abierto.value) return abrir()
    resaltado.value = Math.min(filtradas.value.length - 1, resaltado.value + 1)
    nextTick(desplazar_a_resaltado)
  } else if (evento.key === 'ArrowUp') {
    evento.preventDefault()
    resaltado.value = Math.max(0, resaltado.value - 1)
    nextTick(desplazar_a_resaltado)
  } else if (evento.key === 'Enter') {
    if (abierto.value) {
      evento.preventDefault()
      const o = filtradas.value[resaltado.value]
      if (o) elegir(o)
    }
  } else if (evento.key === 'Escape') {
    cerrar()
    campo.value?.blur()
  }
}
</script>

<template>
  <div ref="caja" class="selector-lista" :class="{ abierto, deshabilitado, compacto }">
    <input
      ref="campo"
      v-model="texto"
      type="text"
      class="selector-campo"
      :placeholder="placeholder"
      :disabled="deshabilitado"
      :required="requerido && !seleccionada"
      autocomplete="off"
      role="combobox"
      :aria-expanded="abierto"
      @focus="abrir"
      @click="abrir"
      @input="al_escribir"
      @keydown="teclado"
      @blur="al_salir"
    />
    <button
      v-if="seleccionada && !deshabilitado"
      type="button"
      class="selector-limpiar"
      title="Quitar selección"
      tabindex="-1"
      @mousedown.prevent
      @click="limpiar"
    >
      ✕
    </button>
    <span v-else class="selector-flecha" aria-hidden="true" @mousedown.prevent="abierto ? cerrar() : (campo?.focus())">▾</span>

    <ul v-if="abierto" ref="lista" class="selector-opciones" role="listbox" @mousedown.prevent>
      <li v-if="texto_vacio" class="opcion vacia" @click="limpiar">{{ texto_vacio }}</li>
      <li
        v-for="(o, i) in filtradas"
        :key="`${o.valor}`"
        class="opcion"
        :class="{ resaltada: i === resaltado, elegida: seleccionada && `${seleccionada.valor}` === `${o.valor}` }"
        role="option"
        @mouseenter="resaltado = i"
        @click="elegir(o)"
      >
        <span>{{ o.etiqueta }}</span>
        <small v-if="o.detalle">{{ o.detalle }}</small>
      </li>
      <li v-if="!filtradas.length" class="sin-resultados">No hay opciones con “{{ texto }}”</li>
    </ul>
  </div>
</template>

<style scoped>
.selector-lista {
  position: relative;
  width: 100%;
}
.selector-campo {
  width: 100%;
  padding-right: 30px;
  cursor: pointer;
}
.selector-lista.abierto .selector-campo {
  cursor: text;
}
.selector-limpiar,
.selector-flecha {
  position: absolute;
  right: 8px;
  top: 50%;
  transform: translateY(-50%);
  background: none;
  border: none;
  color: #8a6a52;
  font-size: 13px;
  cursor: pointer;
  padding: 2px 4px;
  line-height: 1;
}
.selector-limpiar:hover {
  color: #c70d0e;
}
.selector-opciones {
  position: absolute;
  z-index: 50;
  left: 0;
  top: calc(100% + 4px);
  /* Al menos tan ancha como el campo; si el campo es angosto, crece para que se lean los nombres */
  min-width: 100%;
  width: max-content;
  max-width: min(420px, 92vw);
  max-height: 260px;
  overflow-x: hidden;
  overflow-y: auto;
  margin: 0;
  padding: 4px 0;
  list-style: none;
  background: #fff;
  border: 1px solid #d9cdbb;
  border-radius: 10px;
  box-shadow: 0 8px 24px rgba(0, 0, 0, 0.12);
}
.opcion {
  display: flex;
  flex-direction: column;
  padding: 7px 12px;
  font-size: 13.5px;
  cursor: pointer;
  color: #3d2c1e;
}
.opcion small {
  font-size: 11.5px;
  color: #8a6a52;
}
.opcion.resaltada {
  background: #f5efe6;
}
.opcion.elegida {
  font-weight: 700;
  color: #0b54b8;
}
.opcion.vacia {
  color: #8a6a52;
  font-style: italic;
  border-bottom: 1px solid #f1ebe0;
}
.sin-resultados {
  padding: 8px 12px;
  font-size: 13px;
  color: #8a6a52;
}
.compacto .selector-campo {
  padding: 6px 28px 6px 10px;
  font-size: 12px;
  border: 1px solid #d5c8b8;
  border-radius: 6px;
}
.compacto .opcion {
  font-size: 12.5px;
  padding: 6px 10px;
}
.deshabilitado .selector-campo {
  cursor: not-allowed;
}
</style>
