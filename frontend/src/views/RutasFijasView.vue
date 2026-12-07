<script setup>
import { ref, computed, onMounted, watch } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import SelectorLista from '../components/SelectorLista.vue'
import TablePagination from '../components/TablePagination.vue'
import { useDataTable } from '../composables/useDataTable.js'
import {
  obtener_rutas_fijas,
  crear_ruta_fija,
  actualizar_ruta_fija,
  eliminar_ruta_fija,
  adscribir_guia_ruta_fija,
  desvincular_guia_ruta_fija,
  obtener_paradas
} from '../services/modulo2_api.js'
import { obtener_municipios, obtener_todos_los_hitos } from '../services/modulo1_api.js'
import { getGuias } from '../services/api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Guía' },
  clave_rol_actual: { type: String, default: 'g' }
})
const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const rol_normalizado = computed(() => {
  const c = (props.clave_rol_actual || '').toLowerCase()
  if (c === 'i') return 'institucion'
  if (c === 'g') return 'guia'
  if (c === 'c') return 'comercio'
  return 'visitante'
})

const nombre_guia_sesion = ref('Guía Baquiano')
const solo_mis_rutas_guia = ref(false)
const promocion_comercio_ruta = ref('')

// Estado
const lista_rutas_fijas = ref([])
const cargando_rutas = ref(false)
const mensaje_alerta_rutas = ref('')
const color_alerta_rutas = ref('ok')
const modo_formulario = ref('nuevo') // 'nuevo' | 'editar'
const id_ruta_editando = ref(null)
const nuevo_hito_secuencia = ref('')

const formulario_ruta_fija = ref({
  nombre: '',
  estado_origen: 'Distrito Capital',
  municipio_origen: 'Libertador',
  duracion: '3 h',
  duracion_horas: 3.0,
  mejor_hora: '08:00',
  dificultad: 'baja', // 'baja', 'media', 'alta'
  guia: 'Sin guía',
  secuencia_hitos: []
})

// ---- Listas para elegir en el formulario (en vez de escribir) ----
const municipios_del_estado = ref([])
const opciones_nodos = ref([])
const opciones_guias = ref([])

// Municipios del estado de origen elegido
watch(
  () => formulario_ruta_fija.value.estado_origen,
  async (estado) => {
    municipios_del_estado.value = []
    if (!estado) return
    try {
      const lista = (await obtener_municipios(estado)).map((m) => m.nombre_municipio)
      if (formulario_ruta_fija.value.estado_origen !== estado) return
      municipios_del_estado.value = lista
      if (!lista.includes(formulario_ruta_fija.value.municipio_origen)) formulario_ruta_fija.value.municipio_origen = ''
    } catch {
      municipios_del_estado.value = []
    }
  },
  { immediate: true }
)

// Hitos y paradas que se pueden añadir a la secuencia, y guías registrados
async function cargar_listas_formulario() {
  const [hitos, paradas] = await Promise.all([
    obtener_todos_los_hitos().catch(() => []),
    obtener_paradas().catch(() => [])
  ])
  opciones_nodos.value = [
    ...hitos.map((h) => ({ valor: h.nombre, etiqueta: h.nombre, detalle: `Hito · ${h.nombre_municipio || ''}, ${h.nombre_estado || ''}` })),
    ...paradas.map((pa) => ({ valor: pa.nombre, etiqueta: pa.nombre, detalle: `Parada · ${pa.nombre_via || pa.modalidad || ''}` }))
  ].sort((a, b) => a.etiqueta.localeCompare(b.etiqueta, 'es'))

  try {
    const guias = []
    for (let pagina = 1; pagina <= 20; pagina++) {
      const resp = await getGuias({ page: pagina, page_size: 50 })
      const items = resp.items || []
      guias.push(...items)
      if (!items.length || guias.length >= (resp.total ?? guias.length)) break
    }
    opciones_guias.value = guias.map((g) => ({
      valor: g.id_usuario,
      etiqueta: `${g.nombre || ''} ${g.apellido || ''}`.trim() || g.id_usuario,
      detalle: g.id_usuario
    }))
  } catch {
    opciones_guias.value = []
  }
}

function mostrar_alerta(mensaje, tipo = 'ok') {
  mensaje_alerta_rutas.value = mensaje
  color_alerta_rutas.value = tipo
  setTimeout(() => mensaje_alerta_rutas.value = '', 4500)
}

function color_dificultad(dif) {
  const d = (dif || '').toLowerCase()
  if (d === 'baja') return 'g'
  if (d === 'media') return 'y'
  return 'r'
}

function resetear_formulario() {
  formulario_ruta_fija.value = {
    nombre: '',
    estado_origen: 'Distrito Capital',
    municipio_origen: 'Libertador',
    duracion: '3 h',
    duracion_horas: 3.0,
    mejor_hora: '08:00',
    dificultad: 'baja',
    guia: 'Sin guía',
    secuencia_hitos: []
  }
  nuevo_hito_secuencia.value = ''
  modo_formulario.value = 'nuevo'
  id_ruta_editando.value = null
}

function agregar_hito_secuencia() {
  const nombre = nuevo_hito_secuencia.value.trim()
  if (nombre) {
    if (formulario_ruta_fija.value.secuencia_hitos.includes(nombre)) {
      mostrar_alerta('Este elemento ya está en la secuencia de la ruta.', 'err')
      return
    }
    formulario_ruta_fija.value.secuencia_hitos.push(nombre)
    nuevo_hito_secuencia.value = ''
  }
}

function quitar_hito_secuencia(indice) {
  formulario_ruta_fija.value.secuencia_hitos.splice(indice, 1)
}

async function cargar_rutas_fijas() {
  cargando_rutas.value = true
  try {
    lista_rutas_fijas.value = await obtener_rutas_fijas()
  } catch (e) {
    mostrar_alerta('⚠ No se pudo conectar con el backend. ¿Está corriendo python run.py?', 'err')
  } finally {
    cargando_rutas.value = false
  }
}

async function guardar_ruta_fija_boton() {
  if (!formulario_ruta_fija.value.nombre.trim()) {
    mostrar_alerta('El nombre de la ruta es obligatorio.', 'err')
    return
  }
  if (formulario_ruta_fija.value.secuencia_hitos.length < 2) {
    mostrar_alerta('Toda ruta debe tener al menos 2 elementos en su secuencia (origen y destino).', 'err')
    return
  }
  try {
    if (modo_formulario.value === 'editar') {
      await actualizar_ruta_fija(id_ruta_editando.value, formulario_ruta_fija.value)
      mostrar_alerta('✓ Ruta fija actualizada con éxito.')
    } else {
      await crear_ruta_fija(formulario_ruta_fija.value)
      mostrar_alerta('✓ Ruta fija creada con éxito.')
    }
    resetear_formulario()
    await cargar_rutas_fijas()
  } catch (e) {
    mostrar_alerta(`✕ Error: ${e.message}`, 'err')
  }
}

function editar_ruta_fija_boton(ruta) {
  modo_formulario.value = 'editar'
  id_ruta_editando.value = ruta.id
  formulario_ruta_fija.value = {
    nombre: ruta.nombre,
    estado_origen: ruta.estado_origen,
    municipio_origen: ruta.municipio_origen,
    duracion: ruta.duracion,
    duracion_horas: ruta.duracion_horas || 3.0,
    mejor_hora: ruta.mejor_hora || '08:00',
    dificultad: ruta.dificultad || 'baja',
    guia: ruta.guia,
    secuencia_hitos: [...(ruta.secuencia_hitos || [])]
  }
}

async function eliminar_ruta_fija_boton(id_ruta) {
  if (!confirm('¿Eliminar esta ruta fija? Esta acción no se puede deshacer.')) return
  try {
    await eliminar_ruta_fija(id_ruta)
    mostrar_alerta('✓ Ruta fija eliminada.')
    await cargar_rutas_fijas()
  } catch (e) {
    mostrar_alerta(`✕ Error: ${e.message}`, 'err')
  }
}

const rutas_filtradas_vista = computed(() => {
  if (rol_normalizado.value === 'guia' && solo_mis_rutas_guia.value) {
    return lista_rutas_fijas.value.filter(r =>
      (r.guias_adscritos || []).includes(nombre_guia_sesion.value)
    )
  }
  return lista_rutas_fijas.value
})

const {
  searchQuery: busqueda_rutas,
  searchOptions: opciones_busqueda_rutas,
  page: pagina_rutas,
  pageSize: tamano_pagina_rutas,
  totalItems: total_rutas,
  totalPages: total_paginas_rutas,
  startItem: inicio_rutas,
  endItem: fin_rutas,
  paginatedRows: rutas_paginadas,
  toggleSort: ordenar_rutas,
  sortIndicator: indicador_orden_rutas,
} = useDataTable(rutas_filtradas_vista, {
  searchFields: [
    'nombre',
    'estado_origen',
    'municipio_origen',
    'dificultad',
    'semaforo',
    (r) => (r.guias_adscritos || []).join(' '),
  ],
  optionFields: ['nombre', 'estado_origen', 'municipio_origen', 'dificultad', 'semaforo', (r) => r.guias_adscritos || []],
  initialSortKey: 'nombre',
  initialPageSize: 5,
})

function esta_adscrito(ruta) {
  return (ruta.guias_adscritos || []).includes(nombre_guia_sesion.value)
}

function estilo_semaforo(semaforo) {
  if (semaforo === 'Rojo') return 'background:#fee2e2;color:#991b1b;border:1px solid #fca5a5;'
  if (semaforo === 'Amarillo') return 'background:#fef9c3;color:#854d0e;border:1px solid #fde047;'
  return 'background:#dcfce7;color:#166534;border:1px solid #86efac;'
}

async function adscribirme_boton(ruta) {
  try {
    await adscribir_guia_ruta_fija(ruta.id, nombre_guia_sesion.value)
    mostrar_alerta(`✓ Te has adscrito como guía de "${ruta.nombre}".`)
    await cargar_rutas_fijas()
  } catch (e) {
    mostrar_alerta(`✕ Error: ${e.message}`, 'err')
  }
}

async function desvincularme_boton(ruta) {
  try {
    await desvincular_guia_ruta_fija(ruta.id, nombre_guia_sesion.value)
    mostrar_alerta(`✓ Te has desvinculado de "${ruta.nombre}".`)
    await cargar_rutas_fijas()
  } catch (e) {
    mostrar_alerta(`✕ Error: ${e.message}`, 'err')
  }
}

onMounted(() => {
  cargar_rutas_fijas()
  if (rol_normalizado.value === 'institucion') cargar_listas_formulario()
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="rutas"
    ceja_texto="GESTIÓN"
    titulo_vista="Rutas fijas"
    subtitulo_vista="Rutas prediseñadas por instituciones y guías."
    @navegar="(d) => emit('navegar', d)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div v-if="mensaje_alerta_rutas" :class="['ban', color_alerta_rutas === 'err' ? 'ban-err' : '']">
      {{ mensaje_alerta_rutas }}
    </div>

    <div style="display: flex; flex-direction: column; gap: 20px;">
      <!-- Tabla de rutas a ancho completo -->
      <div class="c" style="padding: 0; overflow-x: auto;">
        <div style="padding: 20px 20px 10px; display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 8px;">
          <h3 style="margin: 0;">Rutas fijas</h3>
          <div style="display: flex; align-items: center; gap: 8px; flex-wrap: wrap;">
            <SelectorLista v-model="busqueda_rutas" :opciones="opciones_busqueda_rutas" placeholder="Elegir de la lista: ruta, estado, guía" compacto style="min-width: 210px;" />
            <button
              v-if="rol_normalizado === 'guia'"
              class="btn o"
              :style="solo_mis_rutas_guia ? 'background: #0B54B8; color: #fff; padding: 5px 10px; font-size: 11px;' : 'padding: 5px 10px; font-size: 11px;'"
              @click="solo_mis_rutas_guia = !solo_mis_rutas_guia"
            >
              {{ solo_mis_rutas_guia ? '✓ Mis rutas adscritas' : 'Ver mis rutas' }}
            </button>
            <span v-if="cargando_rutas" style="font-size: 12px; color: #8a6a52;">Cargando…</span>
          </div>
        </div>
        <table>
          <thead>
            <tr>
              <th style="cursor: pointer;" @click="ordenar_rutas('nombre')">Ruta · Origen {{ indicador_orden_rutas('nombre') }}</th>
              <th style="cursor: pointer;" @click="ordenar_rutas('duracion_horas')">Duración / Horario {{ indicador_orden_rutas('duracion_horas') }}</th>
              <th style="cursor: pointer;" @click="ordenar_rutas('dificultad')">Dificultad {{ indicador_orden_rutas('dificultad') }}</th>
              <th style="cursor: pointer;" @click="ordenar_rutas('semaforo')">Semáforo / Seguridad {{ indicador_orden_rutas('semaforo') }}</th>
              <th>Guías adscritos</th>
              <th style="text-align: right; padding-right: 14px;">Acc.</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="r in rutas_paginadas" :key="r.id">
              <td>
                <b>{{ r.nombre }}</b><br>
                <small style="color: #8a6a52;">{{ r.municipio_origen }}, {{ r.estado_origen }}</small>
              </td>
              <td>
                {{ r.duracion }}<br>
                <small style="color: #8a6a52;">Inicio ideal: {{ r.mejor_hora || '08:00' }}</small>
              </td>
              <td><span :class="['chip', color_dificultad(r.dificultad)]">{{ r.dificultad }}</span></td>
              <td>
                <span class="chip" :style="estilo_semaforo(r.semaforo)" style="font-size: 11px; font-weight: 700;">
                  {{ r.semaforo === 'Rojo' ? '🔴' : r.semaforo === 'Amarillo' ? '🟡' : '🟢' }}
                  {{ r.semaforo || 'Verde' }} ({{ r.incidencias_activas ?? 0 }})
                </span><br>
                <small style="color: #8a6a52;">
                  {{ r.promedio_seguridad != null ? `Seguridad: ${r.promedio_seguridad} / 5` : 'Sin reseñas aún' }}
                </small>
              </td>
              <td>
                <div style="display: flex; flex-wrap: wrap; gap: 3px;">
                  <span
                    v-for="g in (r.guias_adscritos && r.guias_adscritos.length ? r.guias_adscritos : [r.guia])"
                    :key="g"
                    class="chip"
                    style="font-size: 10px;"
                  >{{ g }}</span>
                </div>
              </td>
              <td style="text-align: right; padding-right: 14px;">
                <!-- Rol Institución: Editar y Eliminar -->
                <template v-if="rol_normalizado === 'institucion'">
                  <span style="cursor: pointer; margin-right: 8px;" title="Editar" @click="editar_ruta_fija_boton(r)">✎</span>
                  <span style="cursor: pointer; color: #C70D0E;" title="Eliminar" @click="eliminar_ruta_fija_boton(r.id)">🗑</span>
                </template>
                <!-- Rol Guía: Adscribirse o Desvincularse -->
                <template v-else-if="rol_normalizado === 'guia'">
                  <button
                    v-if="!esta_adscrito(r)"
                    class="btn"
                    style="padding: 4px 8px; font-size: 10px;"
                    @click="adscribirme_boton(r)"
                  >+ Adscribirme</button>
                  <button
                    v-else
                    class="btn o"
                    style="padding: 4px 8px; font-size: 10px; border-color: #C70D0E; color: #C70D0E;"
                    @click="desvincularme_boton(r)"
                  >Desvincularme</button>
                </template>
                <!-- Rol Visitante: Iniciar recorrido -->
                <template v-else-if="rol_normalizado === 'visitante'">
                  <button
                    class="btn y"
                    style="padding: 4px 8px; font-size: 10px;"
                    @click="emit('navegar', 'recorridos')"
                  >Recorrer →</button>
                </template>
                <!-- Rol Comercio: Solo consulta / enlace comercial -->
                <template v-else>
                  <span class="chip" style="font-size: 10px;">Consulta</span>
                </template>
              </td>
            </tr>
            <tr v-if="!cargando_rutas && rutas_paginadas.length === 0">
              <td colspan="6" style="text-align: center; color: #8a6a52; padding: 24px;">
                No hay rutas fijas registradas para esta vista.
              </td>
            </tr>
          </tbody>
        </table>
        <TablePagination
          :page="pagina_rutas"
          :pageSize="tamano_pagina_rutas"
          :totalItems="total_rutas"
          :totalPages="total_paginas_rutas"
          :startItem="inicio_rutas"
          :endItem="fin_rutas"
          @update:page="(p) => (pagina_rutas = p)"
          @update:pageSize="(s) => (tamano_pagina_rutas = s)"
        />
      </div>

      <!-- Columna derecha: Contextual según Rol -->
      <div v-if="rol_normalizado === 'institucion'" class="c">
        <h3>{{ modo_formulario === 'editar' ? `Editando ruta #${id_ruta_editando}` : 'Nueva ruta fija institucional' }}</h3>
        <form @submit.prevent="guardar_ruta_fija_boton">
          <div class="f">
            <div class="s2">
              <label>Nombre de la ruta *</label>
              <input v-model="formulario_ruta_fija.nombre" type="text" placeholder="Ruta del Cacao" required />
            </div>

            <div>
              <label>Estado de origen *</label>
              <select v-model="formulario_ruta_fija.estado_origen">
                <option>Distrito Capital</option>
                <option>Miranda</option>
                <option>Sucre</option>
                <option>Barinas</option>
                <option>Mérida</option>
                <option>Bolívar</option>
                <option>Táchira</option>
                <option>Zulia</option>
              </select>
            </div>

            <div>
              <label>Municipio de origen *</label>
              <SelectorLista
                v-model="formulario_ruta_fija.municipio_origen"
                :opciones="municipios_del_estado"
                placeholder="Elegir municipio…"
                texto_vacio=""
                requerido
              />
            </div>

            <div>
              <label>Duración estimada *</label>
              <input v-model="formulario_ruta_fija.duracion" type="text" placeholder="3 h" required />
            </div>

            <div>
              <label>Mejor hora de inicio</label>
              <input v-model="formulario_ruta_fija.mejor_hora" type="time" />
            </div>

            <div>
              <label>Nivel de dificultad *</label>
              <select v-model="formulario_ruta_fija.dificultad">
                <option value="baja">Baja</option>
                <option value="media">Media</option>
                <option value="alta">Alta</option>
              </select>
            </div>

            <div>
              <label>Guía asignado</label>
              <SelectorLista
                v-model="formulario_ruta_fija.guia"
                :opciones="opciones_guias"
                placeholder="Sin guía"
                texto_vacio="Sin guía"
              />
            </div>

            <!-- Secuencia de hitos -->
            <div class="s2">
              <label>Secuencia ordenada de nodos (mínimo 2 elementos sin duplicados) *</label>
              <div v-for="(h, idx) in formulario_ruta_fija.secuencia_hitos" :key="idx" class="it" style="margin-bottom: 4px;">
                <span class="n">{{ idx + 1 }}</span>
                <span style="flex: 1; font-weight: 600;">{{ h }}</span>
                <span style="cursor: pointer; color: #C70D0E; font-size: 11px;" @click="quitar_hito_secuencia(idx)">✕</span>
              </div>
              <div class="row" style="gap: 6px; margin-top: 6px;">
                <SelectorLista
                  v-model="nuevo_hito_secuencia"
                  :opciones="opciones_nodos"
                  placeholder="Elegir hito o parada a añadir…"
                  texto_vacio=""
                  style="flex: 1;"
                  @cambio="agregar_hito_secuencia"
                />
                <button type="button" class="btn o" style="padding: 7px 10px; font-size: 11px;" @click="agregar_hito_secuencia">
                  + Añadir
                </button>
              </div>
              <small style="color: #8a6a52; margin-top: 4px; display: block;">
                El punto de partida (orden 1) debe pertenecer al municipio de origen declarado.
              </small>
            </div>
          </div>

          <div class="row end" style="gap: 8px; margin-top: 12px;">
            <button v-if="modo_formulario === 'editar'" type="button" class="btn o" @click="resetear_formulario">
              Cancelar
            </button>
            <button type="submit" class="btn r">
              {{ modo_formulario === 'editar' ? 'Actualizar ruta' : 'Guardar ruta fija' }}
            </button>
          </div>
        </form>
      </div>

      <!-- Columna derecha para Guía: Adscripción e Historial -->
      <div v-else-if="rol_normalizado === 'guia'" class="c">
        <h3>Panel del Guía / Baquiano</h3>
        <p style="font-size: 13px; color: #5c4632;">
          Como guía certificado, puedes adscribirte a las rutas fijas para acompañar a los visitantes y narrar la historia del recorrido.
        </p>
        <div class="f" style="margin-top: 12px;">
          <div class="s2">
            <label>Tu nombre público de guía</label>
            <input v-model="nombre_guia_sesion" type="text" placeholder="Ej: Guía Baquiano" />
          </div>
        </div>
        <div class="ban" style="margin-top: 14px; font-size: 12px;">
          ✓ Haz clic en <b>"+ Adscribirme"</b> en cualquier ruta de la tabla izquierda para ofrecer tu acompañamiento.
        </div>
        <div style="margin-top: 16px;">
          <button class="btn o" style="width: 100%;" @click="emit('navegar', 'incidencias')">
            ⚠ Reportar incidencia en ruta
          </button>
        </div>
      </div>

      <!-- Columna derecha para Visitante: Invitación a Ruta Dinámica -->
      <div v-else-if="rol_normalizado === 'visitante'" class="c">
        <h3>Rutas Fijas</h3>
        <p style="font-size: 13px; color: #5c4632;">
          Las rutas fijas son itinerarios permanentes diseñados por especialistas e instituciones. Puedes iniciar un recorrido en cualquiera de ellas o diseñar tu propio itinerario personalizado.
        </p>
        <div style="display: flex; flex-direction: column; gap: 10px; margin-top: 16px;">
          <button class="btn y" @click="emit('navegar', 'ruta-builder')">
            ✨ Diseñar mi Ruta Dinámica
          </button>
          <button class="btn" @click="emit('navegar', 'recorridos')">
            🚶 Registrar / Ver mis Recorridos
          </button>
          <button class="btn o" @click="emit('navegar', 'vias-paradas')">
            🛣 Consultar estado de Vías y Paradas
          </button>
        </div>
      </div>

      <!-- Columna derecha para Comercio: Promoción Indirecta -->
      <div v-else class="c">
        <h3>Alianza Comercial sobre Rutas</h3>
        <p style="font-size: 13px; color: #5c4632;">
          Los comercios y aliados no modifican rutas ni reportan incidencias, pero pueden vincular experiencias promocionales (degustaciones, descuentos, artesanías) sobre el trayecto de las rutas turísticas.
        </p>
        <div class="ban" style="margin-top: 12px; font-size: 12px; background: #fffdf5; border-color: #f7aa2b; color: #8a5a00;">
          💡 Selecciona las rutas con mayor afluencia en el catálogo para asociar tus promociones turísticas.
        </div>
        <div class="f" style="margin-top: 12px;">
          <div class="s2">
            <label>Experiencia promocional rápida</label>
            <input v-model="promocion_comercio_ruta" type="text" placeholder="Ej: 15% desc. Café Colonial en Ruta Caraqueña" />
          </div>
        </div>
        <button
          class="btn y"
          style="margin-top: 10px; width: 100%;"
          @click="promocion_comercio_ruta ? mostrar_alerta('✓ Experiencia promocional vinculada: ' + promocion_comercio_ruta) : mostrar_alerta('Escribe una promoción primero', 'err'); promocion_comercio_ruta = ''"
        >
          ★ Promover Experiencia en Ruta
        </button>
      </div>
    </div>
  </FrameShell>
</template>
