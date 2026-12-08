<script setup>
// Categorías de hito (Módulo 1 · Andrés). CRUD contra la base.
// La clave es el nombre: renombrar se propaga a los hitos (ON UPDATE CASCADE)
// y no se puede borrar una categoría que algún hito use.
import { ref, computed, onMounted } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import {
  obtener_categorias, crear_categoria, actualizar_categoria, eliminar_categoria
} from '../services/modulo1_api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Institución' },
  clave_rol_actual: { type: String, default: 'i' }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const es_institucion = computed(() => (props.clave_rol_actual || '').toLowerCase() === 'i')

const lista_categorias = ref([])
const busqueda_texto = ref('')
const mensaje_alerta = ref('')
const color_alerta = ref('ok')

const modo_formulario = ref('nuevo') // 'nuevo' | 'editar'
const nombre_editando = ref(null)
const formulario_categoria = ref({ nombre_categoria: '', descripcion: '' })

// La búsqueda se elige de la lista de categorías existentes
const opciones_busqueda_categorias = computed(() =>
  lista_categorias.value.map((c) => ({ valor: c.nombre_categoria, etiqueta: c.nombre_categoria, detalle: c.descripcion || '' })))

const categorias_filtradas = computed(() => {
  if (!busqueda_texto.value) return lista_categorias.value
  return lista_categorias.value.filter((c) => c.nombre_categoria === busqueda_texto.value)
})

function mostrar_alerta(texto, color = 'ok') {
  mensaje_alerta.value = texto
  color_alerta.value = color
  if (color === 'ok') setTimeout(() => { mensaje_alerta.value = '' }, 3000)
}

async function cargar_categorias() {
  try {
    lista_categorias.value = await obtener_categorias()
  } catch (e) {
    mostrar_alerta(`No se pudieron cargar las categorías: ${e.message}`, 'err')
  }
}

onMounted(cargar_categorias)

function limpiar_formulario() {
  modo_formulario.value = 'nuevo'
  nombre_editando.value = null
  formulario_categoria.value = { nombre_categoria: '', descripcion: '' }
}

function editar_categoria_boton(c) {
  modo_formulario.value = 'editar'
  nombre_editando.value = c.nombre_categoria
  formulario_categoria.value = { nombre_categoria: c.nombre_categoria, descripcion: c.descripcion || '' }
}

async function guardar_categoria_boton() {
  const datos = {
    nombre_categoria: formulario_categoria.value.nombre_categoria.trim(),
    descripcion: formulario_categoria.value.descripcion.trim() || null
  }
  try {
    if (modo_formulario.value === 'nuevo') {
      await crear_categoria(datos)
      mostrar_alerta(`✓ Categoría "${datos.nombre_categoria}" creada.`)
    } else {
      await actualizar_categoria(nombre_editando.value, datos)
      mostrar_alerta(`✓ Categoría "${datos.nombre_categoria}" actualizada.`)
    }
    limpiar_formulario()
    cargar_categorias()
  } catch (e) {
    mostrar_alerta(e.message, 'err')
  }
}

async function eliminar_categoria_boton(c) {
  if (!confirm(`¿Eliminar la categoría "${c.nombre_categoria}"?`)) return
  try {
    await eliminar_categoria(c.nombre_categoria)
    mostrar_alerta(`✓ Categoría "${c.nombre_categoria}" eliminada.`)
    if (nombre_editando.value === c.nombre_categoria) limpiar_formulario()
    cargar_categorias()
  } catch (e) {
    mostrar_alerta(e.message, 'err')
  }
}
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="categorias"
    ceja_texto="CATÁLOGO"
    titulo_vista="Categorías de hito"
    subtitulo_vista="Tipos de patrimonio con los que se clasifican los hitos turísticos."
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

    <div :class="es_institucion ? 'g2 l2' : ''">
      <!-- Lista -->
      <div>
        <div class="c" style="margin-bottom: 16px;">
          <label>Búsqueda</label>
          <SelectorLista v-model="busqueda_texto" :opciones="opciones_busqueda_categorias" placeholder="Elegir categoría…" />
        </div>
        <div class="c" style="padding: 0; overflow: hidden;">
          <table>
            <thead>
              <tr>
                <th>Categoría</th>
                <th>Descripción</th>
                <th>Hitos</th>
                <th v-if="es_institucion" style="text-align: right; padding-right: 20px;">Acciones</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="c in categorias_filtradas" :key="c.nombre_categoria">
                <td><b>{{ c.nombre_categoria }}</b></td>
                <td>{{ c.descripcion }}</td>
                <td>{{ c.hitos }}</td>
                <td v-if="es_institucion" style="text-align: right; padding-right: 20px;">
                  <span
                    style="cursor: pointer; margin-right: 12px; font-size: 15px;"
                    title="Editar"
                    @click="editar_categoria_boton(c)"
                  >✎</span>
                  <span
                    style="cursor: pointer; color: #C70D0E; font-size: 15px;"
                    title="Eliminar"
                    @click="eliminar_categoria_boton(c)"
                  >🗑</span>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
        <div class="row sp" style="margin-top: 16px;">
          <span>Mostrando {{ categorias_filtradas.length }} de {{ lista_categorias.length }} categorías</span>
        </div>
      </div>

      <!-- Formulario (solo Institución) -->
      <div v-if="es_institucion">
        <form class="c" @submit.prevent="guardar_categoria_boton">
          <h3>{{ modo_formulario === 'nuevo' ? 'Nueva categoría' : 'Editar categoría' }}</h3>
          <div class="f">
            <div class="s2">
              <label>Nombre *</label>
              <input v-model="formulario_categoria.nombre_categoria" type="text" maxlength="60" placeholder="Museo" required />
            </div>
            <div class="s2">
              <label>Descripción</label>
              <textarea v-model="formulario_categoria.descripcion" rows="3" placeholder="Qué tipo de hitos agrupa…"></textarea>
            </div>
          </div>
          <p v-if="modo_formulario === 'editar'" style="font-size: 12px; color: #8a6a52;">
            Si cambias el nombre, los hitos de esta categoría se actualizan solos.
          </p>
          <div class="row end">
            <button v-if="modo_formulario === 'editar'" type="button" class="btn o" @click="limpiar_formulario">Cancelar</button>
            <button type="submit" class="btn">Guardar categoría</button>
          </div>
        </form>
      </div>
    </div>
  </FrameShell>
</template>
