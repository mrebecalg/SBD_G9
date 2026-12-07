<script setup>
import { computed, inject, onMounted, reactive, ref, watch } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import TablePagination from '../components/TablePagination.vue'
import { useDataTable } from '../composables/useDataTable.js'
import {
  createEvaluacion,
  deleteEvaluacion,
  getEvaluaciones,
  getEvaluacionesElegibles,
  updateEvaluacion,
} from '../services/api.js'

defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
})

const emit = defineEmits(['navegar', 'cerrar_sesion'])

const sesion = inject('sesion_usuario', ref(null))
const id_usuario = computed(() => sesion?.value?.id_usuario || '')

const rutas = ref([])
const hitos = ref([])
const cargando_elegibles = ref(true)
const mis_evaluaciones = ref([])

// Filtros, búsqueda, ordenamiento y paginado para Mis Evaluaciones
const filtro_calificacion_min = ref(0) // 0 = todas, 5, 4, 3
const filtro_tipo = ref('todas') // 'todas' | 'ruta' | 'hito'

const evaluaciones_filtradas = computed(() =>
  mis_evaluaciones.value.filter((ev) => {
    if (filtro_tipo.value !== 'todas' && ev.tipo !== filtro_tipo.value) return false
    if (filtro_calificacion_min.value > 0 && Number(ev.calificacion || 0) < filtro_calificacion_min.value) {
      return false
    }
    return true
  })
)

const tabla_eval = useDataTable(evaluaciones_filtradas, {
  searchFields: [
    'nombre_visitante',
    'id_usuario_visitante',
    'objetivo',
    'opinion',
    'codigo_resena',
    'tipo',
  ],
  sortAccessors: {
    fecha_emision: (r) => r.fecha_emision,
    calificacion: (r) => Number(r.calificacion ?? 0),
    seguridad_percibida: (r) => Number(r.seguridad_percibida ?? 0),
  },
  initialSortKey: 'fecha_emision',
  initialSortDir: 'desc',
  initialPageSize: 5,
})

watch([filtro_calificacion_min, filtro_tipo], () => {
  tabla_eval.page.value = 1
})

function limpiarFiltrosEval() {
  tabla_eval.searchQuery.value = ''
  filtro_calificacion_min.value = 0
  filtro_tipo.value = 'todas'
  tabla_eval.page.value = 1
}

const tiene_rutas = computed(() => rutas.value.length > 0)
const tiene_hitos = computed(() => hitos.value.length > 0)
const tiene_elegibles = computed(() => tiene_rutas.value || tiene_hitos.value)
const cargando = ref(false)
const enviando = ref(false)
const ok_msg = ref('')
const err_msg = ref('')

// Formulario de nueva evaluación (XOR Ruta vs Hito)
const form = reactive({
  tipo: 'ruta', // 'ruta' | 'hito'
  ruta_key: '',
  id_hito: '',
  calificacion: 5,
  seguridad_percibida: 5,
  opinion: '',
})

// Edición inline de reseña existente
const editando_codigo = ref(null)
const form_edit = reactive({
  calificacion: 5,
  seguridad_percibida: 5,
  opinion: '',
})
const guardando_edit = ref(false)

const ruta_obj = computed(() =>
  rutas.value.find((r) => `${r.nombre_ruta}||${r.estado}||${r.municipio}` === form.ruta_key) || null
)

async function cargarElegibles() {
  cargando_elegibles.value = true
  try {
    const data = await getEvaluacionesElegibles()
    rutas.value = data.rutas || []
    hitos.value = data.hitos || []

    if (rutas.value.length > 0) {
      const r0 = rutas.value[0]
      form.ruta_key = `${r0.nombre_ruta}||${r0.estado}||${r0.municipio}`
    } else {
      form.ruta_key = ''
    }

    if (hitos.value.length > 0) {
      form.id_hito = hitos.value[0].id_hito
    } else {
      form.id_hito = ''
    }

    if (rutas.value.length > 0) {
      form.tipo = 'ruta'
    } else if (hitos.value.length > 0) {
      form.tipo = 'hito'
    }
  } catch (err) {
    err_msg.value = err.message || 'No se pudieron consultar tus recorridos elegibles.'
  } finally {
    cargando_elegibles.value = false
  }
}

async function cargarMisEvaluaciones() {
  cargando.value = true
  try {
    const resp = await getEvaluaciones({
      solo_verificadas: false,
      page: 1,
      page_size: 50,
      sort_by: 'fecha_emision',
      sort_dir: 'desc',
    })
    mis_evaluaciones.value = (resp.items || []).filter(
      (ev) => ev.id_usuario_visitante === id_usuario.value
    )
  } catch (err) {
    err_msg.value = err.message || 'No se pudieron cargar tus evaluaciones.'
  } finally {
    cargando.value = false
  }
}

async function publicarEvaluacion() {
  ok_msg.value = ''
  err_msg.value = ''
  enviando.value = true

  try {
    const payload = {
      calificacion: Number(form.calificacion),
      seguridad_percibida: Number(form.seguridad_percibida),
      opinion: form.opinion.trim(),
      recorrido_verificado: true,
    }

    if (form.tipo === 'ruta') {
      if (!ruta_obj.value) {
        err_msg.value = 'Selecciona una ruta para evaluar.'
        enviando.value = false
        return
      }
      payload.nombre_ruta = ruta_obj.value.nombre_ruta
      payload.nombre_estado_origen = ruta_obj.value.estado
      payload.nombre_municipio_origen = ruta_obj.value.municipio
      payload.id_hito = null
    } else {
      if (!form.id_hito) {
        err_msg.value = 'Selecciona un hito para evaluar.'
        enviando.value = false
        return
      }
      payload.id_hito = Number(form.id_hito)
      payload.nombre_ruta = null
      payload.nombre_estado_origen = null
      payload.nombre_municipio_origen = null
    }

    const resp = await createEvaluacion(payload)
    ok_msg.value = resp.mensaje
    form.opinion = ''
    form.ruta_key = ''
    form.id_hito = ''
    await Promise.all([cargarElegibles(), cargarMisEvaluaciones()])
  } catch (err) {
    err_msg.value = err.message || 'No se pudo publicar la evaluación.'
  } finally {
    enviando.value = false
  }
}

function iniciarEdicion(ev) {
  ok_msg.value = ''
  err_msg.value = ''
  editando_codigo.value = ev.codigo_resena
  form_edit.calificacion = Number(ev.calificacion)
  form_edit.seguridad_percibida = Number(ev.seguridad_percibida)
  form_edit.opinion = ev.opinion || ev.comentario || ''
}

async function guardarEdicion(codigo) {
  ok_msg.value = ''
  err_msg.value = ''
  guardando_edit.value = true
  try {
    const resp = await updateEvaluacion(codigo, {
      calificacion: Number(form_edit.calificacion),
      seguridad_percibida: Number(form_edit.seguridad_percibida),
      opinion: form_edit.opinion.trim(),
    })
    ok_msg.value = resp.mensaje
    editando_codigo.value = null
    await cargarMisEvaluaciones()
  } catch (err) {
    err_msg.value = err.message || 'No se pudo actualizar la evaluación.'
  } finally {
    guardando_edit.value = false
  }
}

async function eliminar(ev) {
  if (!window.confirm(`¿Eliminar tu reseña sobre "${ev.objetivo}"?`)) return
  ok_msg.value = ''
  err_msg.value = ''
  try {
    const resp = await deleteEvaluacion(ev.codigo_resena)
    ok_msg.value = resp.mensaje
    await Promise.all([cargarElegibles(), cargarMisEvaluaciones()])
  } catch (err) {
    err_msg.value = err.message || 'No se pudo eliminar la evaluación.'
  }
}

onMounted(async () => {
  await Promise.all([cargarElegibles(), cargarMisEvaluaciones()])
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="evaluacion"
    ceja_texto="EXPERIENCIA DEL VISITANTE"
    titulo_vista="Emitir Evaluación"
    @navegar="(destino) => emit('navegar', destino)"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div v-if="ok_msg" class="ban" style="margin-bottom: 14px;">{{ ok_msg }}</div>
    <div v-if="err_msg" class="alerta_error">{{ err_msg }}</div>

    <!-- Estado de carga o sin visitas elegibles -->
    <div v-if="cargando_elegibles" class="c" style="padding: 24px; margin-bottom: 24px; text-align: center;">
      Consultando tus recorridos completados...
    </div>

    <div v-else-if="!tiene_elegibles" class="c" style="padding: 28px; margin-bottom: 24px; text-align: center;">
      <p style="margin: 0; font-size: 15px; color: #5c4033; line-height: 1.5;">
        {{
          mis_evaluaciones.length > 0
            ? 'Ya has evaluado todos los hitos y rutas que has visitado.'
            : 'Aún no tienes recorridos completados ni visitas registradas para evaluar. Cuando completes una ruta o canjees un pase en un hito, podrás calificar tu experiencia aquí.'
        }}
      </p>
    </div>

    <!-- Formulario de nueva evaluación (solo lugares elegibles) -->
    <form v-else class="c" style="padding: 24px; margin-bottom: 24px;" @submit.prevent="publicarEvaluacion">
      <h3 style="margin: 0 0 14px;">Comparte tu valoración</h3>

      <!-- Selector XOR Ruta vs Hito -->
      <div class="row" style="gap: 10px; margin-bottom: 16px; flex-wrap: wrap;">
        <button
          type="button"
          class="act"
          :class="{ tab_activa_btn: form.tipo === 'ruta' }"
          :disabled="!tiene_rutas"
          :title="!tiene_rutas ? 'No tienes rutas completadas para evaluar' : ''"
          @click="form.tipo = 'ruta'"
        >
          Evaluar una Ruta {{ !tiene_rutas ? '(sin rutas completadas)' : '' }}
        </button>
        <button
          type="button"
          class="act"
          :class="{ tab_activa_btn: form.tipo === 'hito' }"
          :disabled="!tiene_hitos"
          :title="!tiene_hitos ? 'No tienes hitos con visita completada para evaluar' : ''"
          @click="form.tipo = 'hito'"
        >
          Evaluar un Hito Turístico {{ !tiene_hitos ? '(sin hitos visitados)' : '' }}
        </button>
      </div>

      <div class="f">
        <div v-if="form.tipo === 'ruta'" class="s2">
          <label>Ruta recorrida *</label>
          <select v-model="form.ruta_key" required>
            <option
              v-for="r in rutas"
              :key="`${r.nombre_ruta}||${r.estado}||${r.municipio}`"
              :value="`${r.nombre_ruta}||${r.estado}||${r.municipio}`"
            >
              {{ r.nombre_ruta }} — {{ r.estado }} / {{ r.municipio }}
            </option>
          </select>
        </div>
        <div v-else class="s2">
          <label>Hito visitado *</label>
          <select v-model="form.id_hito" required>
            <option v-for="h in hitos" :key="h.id_hito" :value="h.id_hito">
              {{ h.nombre }}
            </option>
          </select>
        </div>

        <div>
          <label>Calificación general (1 a 5 estrellas) *</label>
          <div class="estrellas-row">
            <button
              v-for="n in 5"
              :key="n"
              type="button"
              class="btn-estrella"
              :class="{ activa: n <= form.calificacion }"
              @click="form.calificacion = n"
            >
              ★
            </button>
            <span class="subtexto" style="margin-left: 6px;">{{ form.calificacion }} / 5</span>
          </div>
        </div>

        <div>
          <label>Seguridad percibida (1 a 5) *</label>
          <div class="estrellas-row">
            <button
              v-for="n in 5"
              :key="n"
              type="button"
              class="btn-seguridad"
              :class="{ activa: n <= form.seguridad_percibida }"
              @click="form.seguridad_percibida = n"
            >
              {{ n }}
            </button>
          </div>
        </div>

        <div class="s2">
          <label>Tu opinión *</label>
          <textarea
            v-model="form.opinion"
            rows="3"
            placeholder="Cuéntanos cómo fue tu experiencia en el recorrido..."
            minlength="3"
            required
          />
        </div>
      </div>

      <div class="row end" style="margin-top: 16px;">
        <button type="submit" class="btn r" :disabled="enviando">
          {{ enviando ? 'Publicando...' : 'Publicar evaluación' }}
        </button>
      </div>
    </form>

    <!-- Mis Evaluaciones -->
    <div class="c" style="padding: 0; overflow: hidden;">
      <div style="padding: 20px 22px 14px;">
        <div class="row" style="justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 10px; margin-bottom: 14px;">
          <h3 style="margin: 0;">Mis Evaluaciones</h3>
          <div class="row" style="gap: 6px; flex-wrap: wrap;">
            <span class="subtexto" style="align-self: center; margin-right: 4px;">Ordenar por:</span>
            <button
              type="button"
              class="act sort-chip"
              :class="{ tab_activa_btn: tabla_eval.sortKey.value === 'fecha_emision' }"
              @click="tabla_eval.toggleSort('fecha_emision')"
            >
              Fecha {{ tabla_eval.sortIndicator('fecha_emision') }}
            </button>
            <button
              type="button"
              class="act sort-chip"
              :class="{ tab_activa_btn: tabla_eval.sortKey.value === 'calificacion' }"
              @click="tabla_eval.toggleSort('calificacion')"
            >
              Calificación {{ tabla_eval.sortIndicator('calificacion') }}
            </button>
            <button
              type="button"
              class="act sort-chip"
              :class="{ tab_activa_btn: tabla_eval.sortKey.value === 'seguridad_percibida' }"
              @click="tabla_eval.toggleSort('seguridad_percibida')"
            >
              Seguridad {{ tabla_eval.sortIndicator('seguridad_percibida') }}
            </button>
          </div>
        </div>

        <!-- Barra de búsqueda y filtros -->
        <div class="filtros-eval-grid">
          <div>
            <label>Buscar reseñas</label>
            <SelectorLista v-model="tabla_eval.searchQuery.value" :opciones="tabla_eval.searchOptions.value" placeholder="Elegir de la lista: visitante, ruta, hito o comentario" />
          </div>
          <div>
            <label>Calificación mínima</label>
            <select v-model.number="filtro_calificacion_min">
              <option :value="0">Todas</option>
              <option :value="5">5★</option>
              <option :value="4">4★+</option>
              <option :value="3">3★+</option>
            </select>
          </div>
          <div>
            <label>Tipo</label>
            <select v-model="filtro_tipo">
              <option value="todas">Todas</option>
              <option value="ruta">Rutas</option>
              <option value="hito">Hitos</option>
            </select>
          </div>
          <div style="display: flex; align-items: flex-end;">
            <button type="button" class="act" style="width: 100%;" @click="limpiarFiltrosEval">
              Limpiar
            </button>
          </div>
        </div>

        <p v-if="cargando" class="subtexto" style="margin-top: 14px;">Cargando tus evaluaciones...</p>
        <p v-else-if="tabla_eval.paginatedRows.value.length === 0" class="subtexto" style="margin-top: 14px;">
          {{ mis_evaluaciones.length === 0 ? 'Aún no has publicado evaluaciones.' : 'No hay evaluaciones que coincidan con los filtros.' }}
        </p>

        <div v-else class="lista-resenas" style="margin-top: 14px;">
          <div v-for="ev in tabla_eval.paginatedRows.value" :key="ev.codigo_resena" class="resena-card">
            <template v-if="editando_codigo === ev.codigo_resena">
              <div class="f">
                <div>
                  <label>Calificación (1-5)</label>
                  <input v-model="form_edit.calificacion" type="number" min="1" max="5" required />
                </div>
                <div>
                  <label>Seguridad percibida (1-5)</label>
                  <input v-model="form_edit.seguridad_percibida" type="number" min="1" max="5" required />
                </div>
                <div class="s2">
                  <label>Opinión</label>
                  <textarea v-model="form_edit.opinion" rows="2" required />
                </div>
              </div>
              <div class="row end" style="margin-top: 10px; gap: 8px;">
                <button type="button" class="act" @click="editando_codigo = null">Cancelar</button>
                <button type="button" class="btn r" :disabled="guardando_edit" @click="guardarEdicion(ev.codigo_resena)">
                  {{ guardando_edit ? 'Guardando...' : 'Guardar cambios' }}
                </button>
              </div>
            </template>

            <template v-else>
              <div class="row" style="justify-content: space-between; align-items: flex-start; gap: 10px; flex-wrap: wrap;">
                <div>
                  <span class="chip-mini azul">{{ ev.tipo === 'ruta' ? 'Ruta' : 'Hito' }}</span>
                  <strong style="margin-left: 8px;">{{ ev.objetivo }}</strong>
                  <div class="subtexto" style="margin-top: 4px;">
                    {{ ev.fecha_emision }} · Calificación: <strong>{{ ev.calificacion }}/5 ★</strong> · Seguridad: <strong>{{ ev.seguridad_percibida }}/5</strong>
                  </div>
                </div>
                <div class="row" style="gap: 6px;">
                  <button type="button" class="act" style="padding: 4px 10px; font-size: 12px;" @click="iniciarEdicion(ev)">
                    Editar
                  </button>
                  <button type="button" class="btn-danger-mini" @click="eliminar(ev)">
                    Eliminar
                  </button>
                </div>
              </div>
              <p style="margin: 10px 0 0; font-size: 14px; color: #3a2618;">{{ ev.opinion }}</p>
            </template>
          </div>
        </div>
      </div>

      <TablePagination
        :page="tabla_eval.page.value"
        :page-size="tabla_eval.pageSize.value"
        :total-items="tabla_eval.totalItems.value"
        :total-pages="tabla_eval.totalPages.value"
        :start-item="tabla_eval.startItem.value"
        :end-item="tabla_eval.endItem.value"
        @update:page="(p) => (tabla_eval.page.value = p)"
        @update:page-size="(s) => (tabla_eval.pageSize.value = s)"
      />
    </div>
  </FrameShell>
</template>

<style scoped>
.tab_activa_btn {
  border-color: #0B54B8 !important;
  color: #0B54B8 !important;
  font-weight: 700 !important;
}
.estrellas-row {
  display: flex;
  align-items: center;
  gap: 6px;
  margin-top: 6px;
}
.btn-estrella {
  background: transparent;
  border: none;
  font-size: 24px;
  color: #d9cbb8;
  cursor: pointer;
  padding: 0 2px;
}
.btn-estrella.activa {
  color: #F7AA2B;
}
.btn-seguridad {
  width: 34px;
  height: 34px;
  border-radius: 8px;
  border: 1px solid #d9cbb8;
  background: #fff;
  color: #4A240A;
  font-weight: 700;
  cursor: pointer;
}
.btn-seguridad.activa {
  background: #0B54B8;
  color: #fff;
  border-color: #0B54B8;
}
.lista-resenas {
  display: flex;
  flex-direction: column;
  gap: 12px;
}
.resena-card {
  border: 1px solid #efe7dc;
  border-radius: 10px;
  padding: 14px 16px;
  background: #fffdfa;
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
.subtexto {
  font-size: 12px;
  color: #8a6a52;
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
.filtros-eval-grid {
  display: grid;
  grid-template-columns: 2fr 1fr 1fr auto;
  gap: 12px;
}
@media (max-width: 780px) {
  .filtros-eval-grid {
    grid-template-columns: 1fr 1fr;
  }
}
@media (max-width: 500px) {
  .filtros-eval-grid {
    grid-template-columns: 1fr;
  }
}
.sort-chip {
  padding: 5px 10px !important;
  font-size: 12px !important;
}
</style>
