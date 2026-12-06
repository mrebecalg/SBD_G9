<script setup>
import { computed, inject, onMounted, reactive, ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import {
  createExperiencia,
  deleteExperiencia,
  getCatalogos,
  getComerciosRuta,
  getExperiencias,
  updateExperiencia,
} from '../services/api.js'

defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
})

const emit = defineEmits(['navegar', 'cerrar_sesion'])

const sesion = inject('sesion_usuario', ref(null))
const rol = computed(() => sesion?.value?.rol || '')
const id_usuario = computed(() => sesion?.value?.id_usuario || '')
const puede_gestionar = computed(() => rol.value === 'guia' || rol.value === 'comercio')

const tab_activa = ref('experiencias') // 'experiencias' | 'comercios'

// Catálogos
const catalogos = reactive({
  rutas: [],
  hitos: [],
  comercios: [],
  guias: [],
})

// Estado listado de experiencias
const filtros = reactive({
  search: '',
  nombre_ruta: '',
  categoria_comercial: '',
  solo_vigentes: false,
})
const sort_by = ref('fecha_vencimiento')
const sort_dir = ref('asc')
const page = ref(1)
const page_size = ref(6)
const items = ref([])
const total = ref(0)
const cargando = ref(false)
const error_msg = ref('')
const ok_msg = ref('')

const total_paginas = computed(() => Math.max(1, Math.ceil(total.value / page_size.value)))

// Estado Comercios Aliados por Ruta
const filtros_com = reactive({
  nombre_ruta: '',
  categoria_comercial: '',
  solo_rutas_fijas: false,
})
const comercios_ruta = ref([])
const cargando_com = ref(false)
const error_com = ref('')

// Formulario Crear / Editar experiencia (solo guia y comercio)
const mostrar_form = ref(false)
const editando_id = ref(null)
const guardando = ref(false)
const form_exp = reactive({
  titulo: '',
  descripcion: '',
  precio_total: 25,
  porcentaje_descuento: 10,
  cupo_maximo: 15,
  fecha_activacion: '',
  fecha_vencimiento: '',
  codigo_promocional: '',
  id_usuario_comercio: '',
  id_usuario_guia: '',
  ruta_key: '',
  hitos: [],
})

const ruta_seleccionada_obj = computed(() => {
  if (!form_exp.ruta_key) return null
  return (
    catalogos.rutas.find(
      (r) => `${r.nombre_ruta}||${r.estado}||${r.municipio}` === form_exp.ruta_key
    ) || null
  )
})

const hitos_de_ruta = computed(() => {
  if (!ruta_seleccionada_obj.value) return []
  const ids = new Set(ruta_seleccionada_obj.value.hitos_ids || [])
  return catalogos.hitos.filter((h) => ids.has(h.id_hito))
})

function esDueno(exp) {
  if (!puede_gestionar.value) return false
  return exp.id_usuario_comercio === id_usuario.value || exp.id_usuario_guia === id_usuario.value
}

async function cargarCatalogos() {
  try {
    const data = await getCatalogos()
    catalogos.rutas = data.rutas || []
    catalogos.hitos = data.hitos || []
    catalogos.comercios = data.comercios || []
    catalogos.guias = data.guias || []
  } catch {
    // Se ignora si falla inicialmente; los listados siguen funcionando
  }
}

async function cargarExperiencias() {
  cargando.value = true
  error_msg.value = ''
  try {
    const resp = await getExperiencias({
      search: filtros.search,
      nombre_ruta: filtros.nombre_ruta,
      categoria_comercial: filtros.categoria_comercial,
      solo_vigentes: filtros.solo_vigentes,
      page: page.value,
      page_size: page_size.value,
      sort_by: sort_by.value,
      sort_dir: sort_dir.value,
    })
    items.value = resp.items || []
    total.value = resp.total ?? 0
  } catch (err) {
    error_msg.value = err.message || 'No se pudieron cargar las experiencias.'
  } finally {
    cargando.value = false
  }
}

async function cargarComerciosRuta() {
  cargando_com.value = true
  error_com.value = ''
  try {
    const resp = await getComerciosRuta({
      nombre_ruta: filtros_com.nombre_ruta,
      categoria_comercial: filtros_com.categoria_comercial,
      solo_rutas_fijas: filtros_com.solo_rutas_fijas,
    })
    comercios_ruta.value = resp.items || []
  } catch (err) {
    error_com.value = err.message || 'No se pudieron cargar los comercios aliados.'
  } finally {
    cargando_com.value = false
  }
}

function aplicarFiltros() {
  page.value = 1
  cargarExperiencias()
}

function limpiarFiltros() {
  filtros.search = ''
  filtros.nombre_ruta = ''
  filtros.categoria_comercial = ''
  filtros.solo_vigentes = false
  page.value = 1
  cargarExperiencias()
}

function ordenarPor(campo) {
  if (sort_by.value === campo) {
    sort_dir.value = sort_dir.value === 'asc' ? 'desc' : 'asc'
  } else {
    sort_by.value = campo
    sort_dir.value = 'asc'
  }
  page.value = 1
  cargarExperiencias()
}

function iconoOrden(campo) {
  if (sort_by.value !== campo) return '⇅'
  return sort_dir.value === 'asc' ? '↑' : '↓'
}

function abrirNueva() {
  ok_msg.value = ''
  error_msg.value = ''
  editando_id.value = null
  const hoy = new Date().toISOString().slice(0, 10)
  form_exp.titulo = ''
  form_exp.descripcion = ''
  form_exp.precio_total = 30
  form_exp.porcentaje_descuento = 10
  form_exp.cupo_maximo = 15
  form_exp.fecha_activacion = hoy
  form_exp.fecha_vencimiento = ''
  form_exp.codigo_promocional = ''
  form_exp.id_usuario_comercio = rol.value === 'comercio' ? id_usuario.value : (catalogos.comercios[0]?.id_usuario || '')
  form_exp.id_usuario_guia = rol.value === 'guia' ? id_usuario.value : (catalogos.guias[0]?.id_usuario || '')

  const rutaConHitos = catalogos.rutas.find((r) => (r.hitos_ids || []).length > 0) || catalogos.rutas[0]
  form_exp.ruta_key = rutaConHitos
    ? `${rutaConHitos.nombre_ruta}||${rutaConHitos.estado}||${rutaConHitos.municipio}`
    : ''
  form_exp.hitos = rutaConHitos?.hitos_ids?.length ? [rutaConHitos.hitos_ids[0]] : []
  mostrar_form.value = true
}

function abrirEditar(exp) {
  ok_msg.value = ''
  error_msg.value = ''
  editando_id.value = exp.id_expprom
  form_exp.titulo = exp.titulo
  form_exp.descripcion = exp.descripcion
  form_exp.precio_total = Number(exp.precio_total)
  form_exp.porcentaje_descuento = Number(exp.porcentaje_descuento)
  form_exp.cupo_maximo = Number(exp.cupo_maximo)
  form_exp.fecha_activacion = exp.fecha_activacion
  form_exp.fecha_vencimiento = exp.fecha_vencimiento
  form_exp.codigo_promocional = exp.codigo_promocional || ''
  form_exp.id_usuario_comercio = exp.id_usuario_comercio
  form_exp.id_usuario_guia = exp.id_usuario_guia
  form_exp.ruta_key = `${exp.nombre_ruta}||${exp.nombre_estado_origen}||${exp.nombre_municipio_origen}`
  form_exp.hitos = (exp.hitos || []).map((h) => h.id_hito)
  mostrar_form.value = true
}

function alCambiarRuta() {
  const disponibles = new Set(hitos_de_ruta.value.map((h) => h.id_hito))
  form_exp.hitos = form_exp.hitos.filter((id) => disponibles.has(id))
}

function toggleHito(idHito) {
  const idx = form_exp.hitos.indexOf(idHito)
  if (idx >= 0) {
    form_exp.hitos.splice(idx, 1)
  } else {
    form_exp.hitos.push(idHito)
  }
}

async function guardarExperiencia() {
  error_msg.value = ''
  ok_msg.value = ''
  if (!ruta_seleccionada_obj.value) {
    error_msg.value = 'Debes seleccionar una ruta.'
    return
  }
  if (form_exp.hitos.length === 0) {
    error_msg.value = 'Debes seleccionar al menos un hito de la ruta.'
    return
  }

  guardando.value = true
  try {
    const payload = {
      titulo: form_exp.titulo.trim(),
      descripcion: form_exp.descripcion.trim(),
      precio_total: Number(form_exp.precio_total),
      porcentaje_descuento: Number(form_exp.porcentaje_descuento),
      cupo_maximo: Number(form_exp.cupo_maximo),
      fecha_activacion: form_exp.fecha_activacion,
      fecha_vencimiento: form_exp.fecha_vencimiento,
      codigo_promocional: form_exp.codigo_promocional.trim() || null,
      nombre_ruta: ruta_seleccionada_obj.value.nombre_ruta,
      nombre_estado_origen: ruta_seleccionada_obj.value.estado,
      nombre_municipio_origen: ruta_seleccionada_obj.value.municipio,
      hitos: [...form_exp.hitos],
    }

    if (editando_id.value) {
      await updateExperiencia(editando_id.value, payload)
      ok_msg.value = 'Experiencia promocional actualizada correctamente.'
    } else {
      payload.id_usuario_comercio = form_exp.id_usuario_comercio
      payload.id_usuario_guia = form_exp.id_usuario_guia
      await createExperiencia(payload)
      ok_msg.value = 'Experiencia promocional creada correctamente.'
    }
    mostrar_form.value = false
    await cargarExperiencias()
    if (tab_activa.value === 'comercios') {
      await cargarComerciosRuta()
    }
  } catch (err) {
    error_msg.value = err.message || 'No se pudo guardar la experiencia.'
  } finally {
    guardando.value = false
  }
}

async function eliminarExp(exp) {
  if (!window.confirm(`¿Eliminar la experiencia "${exp.titulo}"?`)) return
  error_msg.value = ''
  ok_msg.value = ''
  try {
    await deleteExperiencia(exp.id_expprom)
    ok_msg.value = 'Experiencia promocional eliminada.'
    await cargarExperiencias()
  } catch (err) {
    error_msg.value = err.message || 'No se pudo eliminar la experiencia.'
  }
}

function cambiarTab(nueva) {
  tab_activa.value = nueva
  if (nueva === 'comercios') {
    cargarComerciosRuta()
  }
}

onMounted(async () => {
  await Promise.all([cargarCatalogos(), cargarExperiencias()])
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="experiencias"
    ceja_texto="OFERTAS Y ALIADOS"
    titulo_vista="Experiencias Promocionales"
    @navegar="(destino) => emit('navegar', destino)"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <!-- Pestañas -->
    <div class="row" style="justify-content: space-between; align-items: center; margin-bottom: 18px; flex-wrap: wrap; gap: 10px;">
      <div class="row" style="gap: 8px;">
        <button
          type="button"
          class="act"
          :class="{ tab_activa_btn: tab_activa === 'experiencias' }"
          @click="cambiarTab('experiencias')"
        >
          Experiencias Promocionales
        </button>
        <button
          type="button"
          class="act"
          :class="{ tab_activa_btn: tab_activa === 'comercios' }"
          @click="cambiarTab('comercios')"
        >
          Comercios Aliados por Ruta
        </button>
      </div>

      <button
        v-if="puede_gestionar && tab_activa === 'experiencias'"
        type="button"
        class="btn r"
        @click="abrirNueva"
      >
        + Nueva Experiencia
      </button>
    </div>

    <div v-if="ok_msg" class="ban" style="margin-bottom: 14px;">{{ ok_msg }}</div>
    <div v-if="error_msg" class="alerta_error">{{ error_msg }}</div>

    <!-- TAB 1: EXPERIENCIAS PROMOCIONALES -->
    <template v-if="tab_activa === 'experiencias'">
      <!-- Formulario Crear / Editar (solo guia y comercio) -->
      <form v-if="mostrar_form && puede_gestionar" class="c" style="padding: 22px; margin-bottom: 20px;" @submit.prevent="guardarExperiencia">
        <div class="row" style="justify-content: space-between; align-items: center; margin-bottom: 14px;">
          <h3 style="margin: 0;">{{ editando_id ? 'Editar experiencia promocional' : 'Nueva experiencia promocional' }}</h3>
          <button type="button" class="act" @click="mostrar_form = false">Cerrar</button>
        </div>

        <div class="f">
          <div class="s2">
            <label>Título *</label>
            <input v-model="form_exp.titulo" type="text" required />
          </div>
          <div class="s2">
            <label>Descripción *</label>
            <textarea v-model="form_exp.descripcion" rows="2" required />
          </div>
          <div>
            <label>Precio total ($) *</label>
            <input v-model="form_exp.precio_total" type="number" min="0" step="0.01" required />
          </div>
          <div>
            <label>Descuento (%) *</label>
            <input v-model="form_exp.porcentaje_descuento" type="number" min="0" max="100" step="0.01" required />
          </div>
          <div>
            <label>Cupo máximo *</label>
            <input v-model="form_exp.cupo_maximo" type="number" min="1" required />
          </div>
          <div>
            <label>Código promocional (opcional)</label>
            <input v-model="form_exp.codigo_promocional" type="text" placeholder="Ej. CARACAS20" />
          </div>
          <div>
            <label>Fecha de activación *</label>
            <input v-model="form_exp.fecha_activacion" type="date" required />
          </div>
          <div>
            <label>Fecha de vencimiento *</label>
            <input v-model="form_exp.fecha_vencimiento" type="date" required />
          </div>

          <div v-if="!editando_id && rol === 'comercio'">
            <label>Guía asignado *</label>
            <select v-model="form_exp.id_usuario_guia" required>
              <option v-for="g in catalogos.guias" :key="g.id_usuario" :value="g.id_usuario">
                {{ g.nombre }} {{ g.apellido }} ({{ g.id_usuario }})
              </option>
            </select>
          </div>
          <div v-if="!editando_id && rol === 'guia'">
            <label>Comercio aliado *</label>
            <select v-model="form_exp.id_usuario_comercio" required>
              <option v-for="c in catalogos.comercios" :key="c.id_usuario" :value="c.id_usuario">
                {{ c.razon_social }} ({{ c.categoria_comercial }})
              </option>
            </select>
          </div>

          <div class="s2">
            <label>Ruta turística *</label>
            <select v-model="form_exp.ruta_key" required @change="alCambiarRuta">
              <option value="" disabled>Selecciona una ruta</option>
              <option
                v-for="r in catalogos.rutas"
                :key="`${r.nombre_ruta}||${r.estado}||${r.municipio}`"
                :value="`${r.nombre_ruta}||${r.estado}||${r.municipio}`"
              >
                {{ r.nombre_ruta }} — {{ r.estado }} / {{ r.municipio }} ({{ (r.hitos_ids || []).length }} hitos)
              </option>
            </select>
          </div>

          <div class="s2">
            <label>Hitos incluidos en esta ruta *</label>
            <div v-if="hitos_de_ruta.length" class="chips-selector">
              <button
                v-for="h in hitos_de_ruta"
                :key="h.id_hito"
                type="button"
                class="chip-btn"
                :class="{ activo: form_exp.hitos.includes(h.id_hito) }"
                @click="toggleHito(h.id_hito)"
              >
                {{ h.nombre }} {{ form_exp.hitos.includes(h.id_hito) ? '✓' : '+' }}
              </button>
            </div>
            <p v-else class="subtexto">Esta ruta no tiene hitos registrados en su recorrido.</p>
          </div>
        </div>

        <div class="row end" style="margin-top: 16px; gap: 10px;">
          <button type="button" class="act" @click="mostrar_form = false">Cancelar</button>
          <button type="submit" class="btn r" :disabled="guardando">
            {{ guardando ? 'Guardando...' : editando_id ? 'Guardar cambios' : 'Crear experiencia' }}
          </button>
        </div>
      </form>

      <!-- Filtros -->
      <form class="c" style="padding: 18px; margin-bottom: 18px;" @submit.prevent="aplicarFiltros">
        <div class="filtros-grid">
          <div>
            <label>Búsqueda</label>
            <input v-model="filtros.search" type="text" placeholder="Título, código, comercio o ruta" />
          </div>
          <div>
            <label>Ruta</label>
            <input v-model="filtros.nombre_ruta" type="text" placeholder="Ej. Circuito Bolivariano" />
          </div>
          <div>
            <label>Categoría comercial</label>
            <input v-model="filtros.categoria_comercial" type="text" placeholder="Ej. Posada, Cafetería" />
          </div>
        </div>
        <div class="row" style="justify-content: space-between; align-items: center; margin-top: 14px; flex-wrap: wrap; gap: 10px;">
          <label class="check-inline">
            <input v-model="filtros.solo_vigentes" type="checkbox" @change="aplicarFiltros" />
            <span>Mostrar solo experiencias vigentes hoy</span>
          </label>
          <div class="row" style="gap: 8px;">
            <button type="button" class="act" @click="limpiarFiltros">Limpiar</button>
            <button type="submit" class="btn r" :disabled="cargando">Buscar</button>
          </div>
        </div>
      </form>

      <!-- Tabla de experiencias -->
      <div class="c" style="padding: 0; overflow-x: auto;">
        <table class="tabla-datos">
          <thead>
            <tr>
              <th class="ordenable" @click="ordenarPor('titulo')">Experiencia {{ iconoOrden('titulo') }}</th>
              <th>Comercio / Guía</th>
              <th>Ruta e Hitos</th>
              <th class="ordenable" @click="ordenarPor('precio_total')">Precio {{ iconoOrden('precio_total') }}</th>
              <th class="ordenable" @click="ordenarPor('porcentaje_descuento')">Desc. {{ iconoOrden('porcentaje_descuento') }}</th>
              <th>Precio neto</th>
              <th class="ordenable" @click="ordenarPor('cupo_maximo')">Cupos hoy {{ iconoOrden('cupo_maximo') }}</th>
              <th class="ordenable" @click="ordenarPor('fecha_vencimiento')">Vigencia {{ iconoOrden('fecha_vencimiento') }}</th>
              <th v-if="puede_gestionar">Acciones</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="cargando">
              <td :colspan="puede_gestionar ? 9 : 8" class="celda-centro">Cargando experiencias...</td>
            </tr>
            <tr v-else-if="items.length === 0">
              <td :colspan="puede_gestionar ? 9 : 8" class="celda-centro">No se encontraron experiencias promocionales.</td>
            </tr>
            <tr v-for="exp in items" :key="exp.id_expprom">
              <td>
                <strong>{{ exp.titulo }}</strong>
                <div class="subtexto">{{ exp.descripcion }}</div>
                <span v-if="exp.codigo_promocional" class="chip-mini azul" style="margin-top: 4px; display: inline-block;">
                  Código: {{ exp.codigo_promocional }}
                </span>
              </td>
              <td>
                <strong>{{ exp.razon_social_comercio }}</strong>
                <div class="subtexto">{{ exp.categoria_comercial }}</div>
                <div class="subtexto">Guía: {{ exp.nombre_guia }}</div>
              </td>
              <td>
                <strong>{{ exp.nombre_ruta }}</strong>
                <div class="subtexto">{{ exp.duracion_estimada }} min</div>
                <div class="chips-mini" style="margin-top: 4px;">
                  <span v-for="h in exp.hitos || []" :key="h.id_hito" class="chip-mini">{{ h.nombre }}</span>
                </div>
              </td>
              <td>$ {{ Number(exp.precio_total).toFixed(2) }}</td>
              <td>{{ Number(exp.porcentaje_descuento).toFixed(0) }}%</td>
              <td><strong style="color: #0B54B8;">$ {{ Number(exp.precio_neto).toFixed(2) }}</strong></td>
              <td>
                <strong>{{ exp.cupos_disponibles_hoy }}</strong> / {{ exp.cupo_maximo }}
              </td>
              <td>
                <div>{{ exp.fecha_activacion }}</div>
                <div class="subtexto">hasta {{ exp.fecha_vencimiento }}</div>
              </td>
              <td v-if="puede_gestionar">
                <div v-if="esDueno(exp)" class="row" style="gap: 6px;">
                  <button type="button" class="act" style="padding: 4px 10px; font-size: 12px;" @click="abrirEditar(exp)">
                    Editar
                  </button>
                  <button type="button" class="btn-danger-mini" @click="eliminarExp(exp)">
                    Eliminar
                  </button>
                </div>
                <span v-else class="subtexto">Solo lectura</span>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <!-- Paginación -->
      <div class="row" style="justify-content: space-between; align-items: center; margin-top: 14px;">
        <span class="subtexto">Mostrando {{ items.length }} de {{ total }} · Página {{ page }} de {{ total_paginas }}</span>
        <div class="row" style="gap: 8px;">
          <button type="button" class="act" :disabled="page <= 1 || cargando" @click="page--; cargarExperiencias()">← Anterior</button>
          <button type="button" class="act" :disabled="page >= total_paginas || cargando" @click="page++; cargarExperiencias()">Siguiente →</button>
        </div>
      </div>
    </template>

    <!-- TAB 2: COMERCIOS ALIADOS POR RUTA -->
    <template v-else>
      <form class="c" style="padding: 18px; margin-bottom: 18px;" @submit.prevent="cargarComerciosRuta">
        <div class="filtros-grid">
          <div>
            <label>Ruta</label>
            <input v-model="filtros_com.nombre_ruta" type="text" placeholder="Ej. Circuito Bolivariano" />
          </div>
          <div>
            <label>Categoría comercial</label>
            <input v-model="filtros_com.categoria_comercial" type="text" placeholder="Ej. Posada, Restaurante" />
          </div>
          <div style="display: flex; align-items: flex-end;">
            <label class="check-inline">
              <input v-model="filtros_com.solo_rutas_fijas" type="checkbox" @change="cargarComerciosRuta" />
              <span>Solo rutas fijas</span>
            </label>
          </div>
        </div>
        <div class="row end" style="margin-top: 14px; gap: 8px;">
          <button type="submit" class="btn r" :disabled="cargando_com">Filtrar comercios</button>
        </div>
      </form>

      <div v-if="error_com" class="alerta_error">{{ error_com }}</div>

      <div class="c" style="padding: 0; overflow-x: auto;">
        <table class="tabla-datos">
          <thead>
            <tr>
              <th>Comercio Aliado</th>
              <th>Categoría</th>
              <th>Horario</th>
              <th>Ruta y Tiempo Estimado</th>
              <th>Experiencia / Hitos</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="cargando_com">
              <td colspan="5" class="celda-centro">Cargando comercios aliados...</td>
            </tr>
            <tr v-else-if="comercios_ruta.length === 0">
              <td colspan="5" class="celda-centro">No se encontraron comercios aliados para esos filtros.</td>
            </tr>
            <tr v-for="c in comercios_ruta" :key="`${c.id_usuario_comercio}-${c.id_expprom}`">
              <td>
                <strong>{{ c.razon_social }}</strong>
                <div class="subtexto">Aforo: {{ c.aforo }} personas</div>
              </td>
              <td><span class="chip-mini azul">{{ c.categoria_comercial }}</span></td>
              <td>{{ String(c.hora_apertura).slice(0, 5) }} - {{ String(c.hora_cierre).slice(0, 5) }}</td>
              <td>
                <strong>{{ c.nombre_ruta }}</strong>
                <div class="subtexto">{{ c.nombre_estado_origen }} / {{ c.nombre_municipio_origen }}</div>
                <div class="subtexto">Tiempo estimado: {{ c.tiempo_estimado_minutos }} min</div>
              </td>
              <td>
                <strong>{{ c.titulo_experiencia }}</strong> ($ {{ Number(c.precio_neto).toFixed(2) }})
                <div class="chips-mini" style="margin-top: 4px;">
                  <span v-for="h in c.hitos_asociados || []" :key="h.id_hito" class="chip-mini">{{ h.nombre }}</span>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </template>
  </FrameShell>
</template>

<style scoped>
.tab_activa_btn {
  border-color: #0B54B8 !important;
  color: #0B54B8 !important;
  font-weight: 700 !important;
}
.filtros-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 14px;
}
@media (max-width: 760px) {
  .filtros-grid {
    grid-template-columns: 1fr;
  }
}
.check-inline {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  font-size: 13px;
  cursor: pointer;
}
.check-inline input {
  width: auto;
}
.tabla-datos {
  width: 100%;
  border-collapse: collapse;
  font-size: 13px;
}
.tabla-datos th,
.tabla-datos td {
  padding: 12px 14px;
  border-bottom: 1px solid #efe7dc;
  text-align: left;
  vertical-align: top;
}
.tabla-datos th {
  background: #faf6f0;
  color: #4A240A;
  font-weight: 700;
  white-space: nowrap;
}
.tabla-datos th.ordenable {
  cursor: pointer;
  user-select: none;
}
.celda-centro {
  text-align: center !important;
  padding: 26px !important;
  color: #8a6a52;
}
.subtexto {
  font-size: 12px;
  color: #8a6a52;
  margin-top: 2px;
}
.chips-mini {
  display: flex;
  flex-wrap: wrap;
  gap: 4px;
}
.chip-mini {
  background: #f5efe6;
  color: #4A240A;
  border-radius: 999px;
  padding: 2px 8px;
  font-size: 11px;
  font-weight: 600;
}
.chip-mini.azul {
  background: #eef4ff;
  color: #0B54B8;
}
.chips-selector {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-top: 6px;
}
.chip-btn {
  border: 1px solid #d9cbb8;
  background: #fff;
  color: #4A240A;
  border-radius: 999px;
  padding: 5px 12px;
  font-size: 12px;
  font-weight: 600;
  cursor: pointer;
}
.chip-btn.activo {
  background: #0B54B8;
  color: #fff;
  border-color: #0B54B8;
}
.btn-danger-mini {
  background: #fff;
  border: 1px solid #C70D0E;
  color: #C70D0E;
  border-radius: 6px;
  padding: 4px 10px;
  font-size: 12px;
  font-weight: 600;
  cursor: pointer;
}
.btn-danger-mini:hover {
  background: #C70D0E;
  color: #fff;
}
.alerta_error {
  background: #fdecec;
  border: 1px solid #f5b5b5;
  color: #9e1c1c;
  padding: 10px 14px;
  border-radius: 8px;
  font-size: 13px;
  font-weight: 600;
  margin-bottom: 14px;
}
</style>
