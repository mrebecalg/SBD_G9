<script setup>
import { ref, computed, onMounted } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import TablePagination from '../components/TablePagination.vue'
import { useDataTable } from '../composables/useDataTable.js'
import {
  obtener_vias, crear_via, actualizar_via, eliminar_via,
  obtener_paradas, crear_parada, actualizar_parada, eliminar_parada,
  obtener_monitor_transbordo
} from '../services/modulo2_api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Institución' },
  clave_rol_actual: { type: String, default: 'i' }
})
const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const rol_normalizado = computed(() => {
  const c = (props.clave_rol_actual || '').toLowerCase()
  if (c === 'i') return 'institucion'
  if (c === 'g') return 'guia'
  if (c === 'c') return 'comercio'
  return 'visitante'
})

// ---- Estado general ----
const mensaje_info = ref('')
const color_info = ref('ok')
const alertas_transbordo = ref([])

async function cargar_monitor_transbordo() {
  try {
    const resp = await obtener_monitor_transbordo()
    alertas_transbordo.value = resp.alertas || []
  } catch {
    alertas_transbordo.value = []
  }
}
const pestana_activa_vp = ref('vias') // 'vias' | 'paradas'

// ---- VÍAS ----
const lista_vias = ref([])
const cargando_vias = ref(false)
const {
  searchQuery: busqueda_vias,
  page: pagina_vias,
  pageSize: tamano_vias,
  totalItems: total_vias,
  totalPages: total_paginas_vias,
  startItem: inicio_vias,
  endItem: fin_vias,
  paginatedRows: vias_paginadas,
  toggleSort: ordenar_vias,
  sortIndicator: ind_vias,
} = useDataTable(lista_vias, {
  searchFields: ['nombre', 'tipo', 'tipo_terreno', 'estado', (v) => (v.modos_transporte || []).join(' ')],
  initialSortKey: 'nombre',
  initialPageSize: 5,
})
const mostrar_formulario_via = ref(false)
const modo_formulario_via = ref('nuevo')
const id_via_editando = ref(null)

const opciones_modo_transporte = ['a pie', 'bicicleta', 'transporte público', 'vehículo adaptado']

const formulario_via = ref({
  nombre: '',
  tipo: 'Avenida',
  modos_transporte: ['a pie'],
  tipo_terreno: 'Asfalto',
  desnivel_metros: 0.0,
  estado: 'operativa', // 'operativa' | 'cierre total'
  longitud_km: 1.0,
  descripcion: ''
})

function color_estado_via(estado) {
  const e = (estado || '').toLowerCase()
  if (e === 'operativa') return 'g'
  if (e === 'cierre total') return 'r'
  return 'y'
}

function resetear_formulario_via() {
  formulario_via.value = {
    nombre: '',
    tipo: 'Avenida',
    modos_transporte: ['a pie'],
    tipo_terreno: 'Asfalto',
    desnivel_metros: 0.0,
    estado: 'operativa',
    longitud_km: 1.0,
    descripcion: ''
  }
  mostrar_formulario_via.value = false
  modo_formulario_via.value = 'nuevo'
  id_via_editando.value = null
}

async function cargar_vias() {
  cargando_vias.value = true
  try {
    lista_vias.value = await obtener_vias()
  } catch (e) {
    mostrar_mensaje('⚠ No se pudo cargar vías: ' + e.message, 'err')
  } finally {
    cargando_vias.value = false
  }
}

async function guardar_via_boton() {
  if (!formulario_via.value.nombre.trim()) {
    mostrar_mensaje('El nombre de la vía es obligatorio.', 'err')
    return
  }
  if (!formulario_via.value.modos_transporte || formulario_via.value.modos_transporte.length === 0) {
    mostrar_mensaje('Toda vía debe tener al menos un modo de recorrido permitido.', 'err')
    return
  }
  try {
    if (modo_formulario_via.value === 'editar') {
      await actualizar_via(id_via_editando.value, formulario_via.value)
      mostrar_mensaje('✓ Vía actualizada con éxito.')
    } else {
      await crear_via(formulario_via.value)
      mostrar_mensaje('✓ Vía registrada con éxito.')
    }
    resetear_formulario_via()
    await cargar_vias()
    await cargar_paradas()
  } catch (e) {
    mostrar_mensaje('✕ Error: ' + e.message, 'err')
  }
}

function editar_via_boton(via) {
  modo_formulario_via.value = 'editar'
  id_via_editando.value = via.id
  formulario_via.value = {
    nombre: via.nombre,
    tipo: via.tipo,
    modos_transporte: [...(via.modos_transporte || [])],
    tipo_terreno: via.tipo_terreno,
    desnivel_metros: via.desnivel_metros || 0.0,
    estado: via.estado,
    longitud_km: via.longitud_km || 0,
    descripcion: via.descripcion || ''
  }
  mostrar_formulario_via.value = true
}

async function eliminar_via_boton(id_via) {
  if (!confirm('¿Eliminar esta vía? Las paradas asociadas podrían verse afectadas.')) return
  try {
    await eliminar_via(id_via)
    mostrar_mensaje('✓ Vía eliminada.')
    await cargar_vias()
  } catch (e) {
    mostrar_mensaje('✕ Error: ' + e.message, 'err')
  }
}

// ---- PARADAS ----
const lista_paradas = ref([])
const cargando_paradas = ref(false)
const {
  searchQuery: busqueda_paradas,
  page: pagina_paradas,
  pageSize: tamano_paradas,
  totalItems: total_paradas,
  totalPages: total_paginas_paradas,
  startItem: inicio_paradas,
  endItem: fin_paradas,
  paginatedRows: paradas_paginadas,
  toggleSort: ordenar_paradas,
  sortIndicator: ind_paradas,
} = useDataTable(lista_paradas, {
  searchFields: ['codigo', 'nombre', 'modalidad', 'nombre_via', 'estado', 'accesibilidad'],
  initialSortKey: 'nombre',
  initialPageSize: 5,
})
const mostrar_formulario_parada = ref(false)
const modo_formulario_parada = ref('nuevo')
const id_parada_editando = ref(null)

const opciones_modalidad_parada = ['metro', 'autobús urbano', 'embarcadero', 'teleférico']
const opciones_equipamiento = ['Techo', 'Iluminación nocturna', 'Taquilla', 'Vigilancia', 'Estacionamiento', 'Resguardo de bicicletas']

const formulario_parada = ref({
  codigo: '',
  nombre: '',
  id_via: null,
  nombre_via: '',
  modalidad: 'autobús urbano',
  tarifa: 2.0,
  frecuencia_min: 10,
  aforo: 50,
  hora_apertura: '06:00',
  hora_cierre: '22:00',
  accesibilidad: 'Total',
  latitud: 10.50,
  longitud: -66.91,
  elevacion: 900.0,
  estado: 'activa', // 'activa', 'en mantenimiento', 'fuera de servicio'
  equipamiento: []
})

function color_estado_parada(estado) {
  const e = (estado || '').toLowerCase()
  if (e === 'activa') return 'g'
  if (e === 'fuera de servicio') return 'r'
  return 'y' // en mantenimiento
}

function resetear_formulario_parada() {
  formulario_parada.value = {
    codigo: '',
    nombre: '',
    id_via: null,
    nombre_via: '',
    modalidad: 'autobús urbano',
    tarifa: 2.0,
    frecuencia_min: 10,
    aforo: 50,
    hora_apertura: '06:00',
    hora_cierre: '22:00',
    accesibilidad: 'Total',
    latitud: 10.50,
    longitud: -66.91,
    elevacion: 900.0,
    estado: 'activa',
    equipamiento: []
  }
  mostrar_formulario_parada.value = false
  modo_formulario_parada.value = 'nuevo'
  id_parada_editando.value = null
}

function seleccionar_via_para_parada(via) {
  if (via.estado === 'cierre total') {
    mostrar_mensaje(`No se puede asignar una parada a la vía '${via.nombre}' porque presenta 'cierre total'.`, 'err')
    return
  }
  formulario_parada.value.id_via = via.id
  formulario_parada.value.nombre_via = via.nombre
}

async function cargar_paradas() {
  cargando_paradas.value = true
  try {
    lista_paradas.value = await obtener_paradas()
  } catch (e) {
    mostrar_mensaje('⚠ No se pudo cargar paradas: ' + e.message, 'err')
  } finally {
    cargando_paradas.value = false
  }
}

async function guardar_parada_boton() {
  if (!formulario_parada.value.nombre.trim()) {
    mostrar_mensaje('El nombre de la parada es obligatorio.', 'err')
    return
  }
  if (!formulario_parada.value.id_via) {
    mostrar_mensaje('Debes seleccionar una vía asociada activa.', 'err')
    return
  }
  if (formulario_parada.value.hora_apertura >= formulario_parada.value.hora_cierre) {
    mostrar_mensaje('La hora de apertura debe ser anterior a la hora de cierre.', 'err')
    return
  }
  if (formulario_parada.value.tarifa < 0) {
    mostrar_mensaje('La tarifa no puede ser negativa.', 'err')
    return
  }
  if (formulario_parada.value.aforo <= 0 || formulario_parada.value.frecuencia_min <= 0) {
    mostrar_mensaje('El aforo y la frecuencia mínima de paso deben ser mayores a cero.', 'err')
    return
  }

  try {
    if (modo_formulario_parada.value === 'editar') {
      await actualizar_parada(id_parada_editando.value, formulario_parada.value)
      mostrar_mensaje('✓ Parada actualizada con éxito.')
    } else {
      await crear_parada(formulario_parada.value)
      mostrar_mensaje('✓ Parada registrada con éxito.')
    }
    resetear_formulario_parada()
    await cargar_paradas()
  } catch (e) {
    mostrar_mensaje('✕ Error: ' + e.message, 'err')
  }
}

function editar_parada_boton(parada) {
  modo_formulario_parada.value = 'editar'
  id_parada_editando.value = parada.id
  formulario_parada.value = {
    codigo: parada.codigo,
    nombre: parada.nombre,
    id_via: parada.id_via,
    nombre_via: parada.nombre_via,
    modalidad: parada.modalidad,
    tarifa: parada.tarifa,
    frecuencia_min: parada.frecuencia_min,
    aforo: parada.aforo,
    hora_apertura: parada.hora_apertura || '06:00',
    hora_cierre: parada.hora_cierre || '22:00',
    accesibilidad: parada.accesibilidad,
    latitud: parada.latitud ?? 10.50,
    longitud: parada.longitud ?? -66.91,
    elevacion: parada.elevacion ?? 900.0,
    estado: parada.estado,
    equipamiento: [...(parada.equipamiento || [])]
  }
  mostrar_formulario_parada.value = true
}

async function eliminar_parada_boton(id_parada) {
  if (!confirm('¿Eliminar esta parada de transporte?')) return
  try {
    await eliminar_parada(id_parada)
    mostrar_mensaje('✓ Parada eliminada.')
    await cargar_paradas()
  } catch (e) {
    mostrar_mensaje('✕ Error: ' + e.message, 'err')
  }
}

function toggle_equipamiento(item) {
  const idx = formulario_parada.value.equipamiento.indexOf(item)
  if (idx >= 0) formulario_parada.value.equipamiento.splice(idx, 1)
  else formulario_parada.value.equipamiento.push(item)
}

function toggle_modo_transporte(modo) {
  const idx = formulario_via.value.modos_transporte.indexOf(modo)
  if (idx >= 0) formulario_via.value.modos_transporte.splice(idx, 1)
  else formulario_via.value.modos_transporte.push(modo)
}

function mostrar_mensaje(msg, tipo = 'ok') {
  mensaje_info.value = msg
  color_info.value = tipo
  setTimeout(() => mensaje_info.value = '', 4500)
}

onMounted(async () => {
  await cargar_vias()
  await cargar_paradas()
  await cargar_monitor_transbordo()
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="rutas"
    ceja_texto="INFRAESTRUCTURA"
    titulo_vista="Vías y paradas de transporte"
    subtitulo_vista="Gestión de infraestructura vial y paradas de transbordo multimodal."
    @navegar="(d) => emit('navegar', d)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div v-if="mensaje_info" :class="['ban', color_info === 'err' ? 'ban-err' : '']">
      {{ mensaje_info }}
    </div>

    <!-- Banner de Rol -->
    <div v-if="rol_normalizado !== 'institucion'" class="ban" style="margin-bottom: 16px; background: #fffdf5; border-color: #f7aa2b; color: #8a5a00;">
      ℹ <b>Modo Consulta ({{ rol_actual }}):</b> Puedes consultar vías operativas, horarios de paradas, equipamiento y elevación. El alta y modificación de infraestructura corresponde al Observatorio Institucional.
    </div>

    <!-- Monitor de Transbordo Seguro -->
    <div
      class="c"
      style="margin-bottom: 18px; padding: 14px 18px; border-left: 4px solid #c70d0e; background: #fff8f8;"
    >
      <div style="display: flex; justify-content: space-between; align-items: center; gap: 10px; flex-wrap: wrap;">
        <h3 style="margin: 0; font-size: 15px; color: #991b1b;">
          🛡 Monitor de Transbordo Seguro ({{ alertas_transbordo.length }} parada(s) bloqueada(s))
        </h3>
        <button class="btn o" style="padding: 4px 10px; font-size: 11px;" @click="cargar_monitor_transbordo">
          Actualizar monitor
        </button>
      </div>
      <p v-if="!alertas_transbordo.length" style="margin: 8px 0 0; font-size: 12.5px; color: #166534;">
        ✓ Todas las paradas asociadas a vías operativas están habilitadas para transbordo.
      </p>
      <div v-else style="margin-top: 10px; display: flex; flex-direction: column; gap: 8px;">
        <div
          v-for="alerta in alertas_transbordo"
          :key="alerta.codigo_parada"
          style="background: #ffffff; border: 1px solid #fecaca; border-radius: 8px; padding: 10px 12px; font-size: 12.5px;"
        >
          <b>{{ alerta.nombre_parada }}</b> ({{ alerta.codigo_parada }} · {{ alerta.modalidad }}) —
          Estado actual: <span class="chip r" style="font-size: 10px;">{{ alerta.estado_parada }}</span>
          por cierre total en <b>{{ alerta.nombre_via }}</b>.
          <div style="margin-top: 4px; color: #7f1d1d;">
            <b>Rutas afectadas:</b>
            {{ alerta.rutas_afectadas.length ? alerta.rutas_afectadas.join(' · ') : 'Ninguna ruta asignada actualmente' }}
          </div>
        </div>
      </div>
    </div>

    <!-- Pestañas Vías / Paradas -->
    <div class="row" style="gap: 8px; margin-bottom: 20px;">
      <button
        :class="['btn', pestana_activa_vp === 'vias' ? '' : 'o']"
        style="padding: 8px 20px;"
        @click="pestana_activa_vp = 'vias'"
      >🛣 Vías</button>
      <button
        :class="['btn', pestana_activa_vp === 'paradas' ? '' : 'o']"
        style="padding: 8px 20px;"
        @click="pestana_activa_vp = 'paradas'"
      >🚏 Paradas de transporte</button>
    </div>

    <!-- ===================== VÍAS ===================== -->
    <div v-if="pestana_activa_vp === 'vias'">
      <div :class="(mostrar_formulario_via && rol_normalizado === 'institucion') ? 'g2' : ''">
        <!-- Tabla Vías -->
        <div class="c" style="padding: 0; overflow-x: auto;">
          <div style="padding: 16px 20px 10px; display: flex; justify-content: space-between; align-items: center;">
            <h3 style="margin: 0;">Vías registradas</h3>
            <button
              v-if="rol_normalizado === 'institucion'"
              class="btn y"
              style="padding: 7px 12px; font-size: 12px;"
              @click="mostrar_formulario_via = !mostrar_formulario_via; modo_formulario_via = 'nuevo'"
            >
              {{ mostrar_formulario_via && modo_formulario_via === 'nuevo' ? '— Ocultar' : '+ Nueva vía' }}
            </button>
          </div>
          <div style="padding: 0 20px 10px;">
            <input
              v-model="busqueda_vias"
              type="text"
              placeholder="Buscar vía, tipo, terreno, modo..."
              style="width: 100%; padding: 7px 10px; font-size: 12px; border: 1px solid #d5c8b8; border-radius: 6px;"
            />
          </div>
          <table>
            <thead>
              <tr>
                <th style="cursor: pointer;" @click="ordenar_vias('nombre')">Nombre {{ ind_vias('nombre') }}</th>
                <th style="cursor: pointer;" @click="ordenar_vias('tipo')">Tipo {{ ind_vias('tipo') }}</th>
                <th>Modos de recorrido</th>
                <th style="cursor: pointer;" @click="ordenar_vias('estado')">Estado {{ ind_vias('estado') }}</th>
                <th v-if="rol_normalizado === 'institucion'" style="text-align: right; padding-right: 14px;">Acc.</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="v in vias_paginadas" :key="v.id">
                <td><b>{{ v.nombre }}</b><br><small style="color: #8a6a52;">{{ v.tipo_terreno }} · {{ v.longitud_km }} km · Desnivel: {{ v.desnivel_metros || 0 }}m</small></td>
                <td>{{ v.tipo }}</td>
                <td>
                  <span v-for="m in v.modos_transporte" :key="m" class="chip" style="font-size: 10px; margin: 1px;">{{ m }}</span>
                </td>
                <td><span :class="['chip', color_estado_via(v.estado)]">{{ v.estado }}</span></td>
                <td v-if="rol_normalizado === 'institucion'" style="text-align: right; padding-right: 14px;">
                  <span style="cursor: pointer; margin-right: 8px;" title="Editar" @click="editar_via_boton(v)">✎</span>
                  <span style="cursor: pointer; color: #C70D0E;" title="Eliminar" @click="eliminar_via_boton(v.id)">🗑</span>
                </td>
              </tr>
              <tr v-if="!cargando_vias && vias_paginadas.length === 0">
                <td :colspan="rol_normalizado === 'institucion' ? 5 : 4" style="text-align: center; color: #8a6a52; padding: 20px;">Sin vías registradas.</td>
              </tr>
            </tbody>
          </table>
          <TablePagination
            :page="pagina_vias"
            :pageSize="tamano_vias"
            :totalItems="total_vias"
            :totalPages="total_paginas_vias"
            :startItem="inicio_vias"
            :endItem="fin_vias"
            @update:page="(p) => (pagina_vias = p)"
            @update:pageSize="(s) => (tamano_vias = s)"
          />
        </div>

        <!-- Formulario Vía -->
        <div v-if="mostrar_formulario_via && rol_normalizado === 'institucion'" class="c">
          <h3>{{ modo_formulario_via === 'editar' ? `Editando vía #${id_via_editando}` : 'Nueva vía' }}</h3>
          <form @submit.prevent="guardar_via_boton">
            <div class="f">
              <div class="s2">
                <label>Nombre de la vía *</label>
                <input v-model="formulario_via.nombre" type="text" placeholder="Av. Urdaneta" required />
              </div>
              <div>
                <label>Tipo de vía</label>
                <select v-model="formulario_via.tipo">
                  <option>Avenida</option>
                  <option>Calle</option>
                  <option>Bulevar</option>
                  <option>Caminería</option>
                  <option>Sendero</option>
                  <option>Escalinata</option>
                  <option>Puente</option>
                </select>
              </div>
              <div>
                <label>Tipo de terreno</label>
                <select v-model="formulario_via.tipo_terreno">
                  <option>Asfalto</option>
                  <option>Tierra</option>
                  <option>Roca</option>
                  <option>Metal</option>
                  <option>Desnivel empinado</option>
                  <option>Mixto</option>
                </select>
              </div>
              <div>
                <label>Estado de Vía *</label>
                <select v-model="formulario_via.estado">
                  <option value="operativa">Operativa</option>
                  <option value="cierre total">Cierre total</option>
                </select>
              </div>
              <div>
                <label>Longitud (km) / Desnivel (m)</label>
                <div class="row" style="gap: 4px;">
                  <input v-model.number="formulario_via.longitud_km" type="number" step="0.1" min="0" placeholder="km" />
                  <input v-model.number="formulario_via.desnivel_metros" type="number" step="1" placeholder="Desnivel m" />
                </div>
              </div>
              <div class="s2">
                <label>Modos de recorrido permitidos *</label>
                <div class="row" style="flex-wrap: wrap; gap: 6px;">
                  <span
                    v-for="modo in opciones_modo_transporte"
                    :key="modo"
                    :class="['chip', formulario_via.modos_transporte.includes(modo) ? 'y' : '']"
                    style="cursor: pointer; user-select: none;"
                    @click="toggle_modo_transporte(modo)"
                  >{{ modo }} {{ formulario_via.modos_transporte.includes(modo) ? '✓' : '' }}</span>
                </div>
              </div>
              <div class="s2">
                <label>Descripción</label>
                <input v-model="formulario_via.descripcion" type="text" placeholder="Observaciones de infraestructura…" />
              </div>
            </div>
            <div class="row end" style="gap: 8px; margin-top: 12px;">
              <button type="button" class="btn o" @click="resetear_formulario_via">Cancelar</button>
              <button type="submit" class="btn r">
                {{ modo_formulario_via === 'editar' ? 'Actualizar vía' : 'Guardar vía' }}
              </button>
            </div>
          </form>
        </div>
      </div>
    </div>

    <!-- ===================== PARADAS ===================== -->
    <div v-if="pestana_activa_vp === 'paradas'">
      <div :class="(mostrar_formulario_parada && rol_normalizado === 'institucion') ? 'g2' : ''">
        <!-- Tabla Paradas -->
        <div class="c" style="padding: 0; overflow-x: auto;">
          <div style="padding: 16px 20px 10px; display: flex; justify-content: space-between; align-items: center;">
            <h3 style="margin: 0;">Paradas registradas</h3>
            <button
              v-if="rol_normalizado === 'institucion'"
              class="btn y"
              style="padding: 7px 12px; font-size: 12px;"
              @click="mostrar_formulario_parada = !mostrar_formulario_parada; modo_formulario_parada = 'nuevo'"
            >
              {{ mostrar_formulario_parada && modo_formulario_parada === 'nuevo' ? '— Ocultar' : '+ Nueva parada' }}
            </button>
          </div>
          <div style="padding: 0 20px 10px;">
            <input
              v-model="busqueda_paradas"
              type="text"
              placeholder="Buscar código, parada, modalidad, vía..."
              style="width: 100%; padding: 7px 10px; font-size: 12px; border: 1px solid #d5c8b8; border-radius: 6px;"
            />
          </div>
          <table>
            <thead>
              <tr>
                <th style="cursor: pointer;" @click="ordenar_paradas('nombre')">Código / Nombre {{ ind_paradas('nombre') }}</th>
                <th style="cursor: pointer;" @click="ordenar_paradas('modalidad')">Modalidad {{ ind_paradas('modalidad') }}</th>
                <th style="cursor: pointer;" @click="ordenar_paradas('nombre_via')">Vía / Ubicación {{ ind_paradas('nombre_via') }}</th>
                <th>Horario</th>
                <th style="cursor: pointer;" @click="ordenar_paradas('estado')">Estado {{ ind_paradas('estado') }}</th>
                <th v-if="rol_normalizado === 'institucion'" style="text-align: right; padding-right: 14px;">Acc.</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="p in paradas_paginadas" :key="p.id">
                <td>
                  <b>{{ p.codigo }}</b> · {{ p.nombre }}<br>
                  <small style="color: #8a6a52;">Bs. {{ p.tarifa.toFixed(2) }} · Frec: {{ p.frecuencia_min }}m · Aforo: {{ p.aforo }}</small>
                  <div v-if="p.equipamiento && p.equipamiento.length" style="display: flex; flex-wrap: wrap; gap: 2px; margin-top: 3px;">
                    <span v-for="eq in p.equipamiento" :key="eq" class="chip" style="font-size: 9px; padding: 1px 5px;">{{ eq }}</span>
                  </div>
                </td>
                <td><span class="chip">{{ p.modalidad }}</span></td>
                <td>
                  {{ p.nombre_via }}<br>
                  <small style="color: #8a6a52;">Elev: {{ p.elevacion ?? 900 }}m</small>
                </td>
                <td><small>{{ p.hora_apertura || '06:00' }} - {{ p.hora_cierre || '22:00' }}</small></td>
                <td><span :class="['chip', color_estado_parada(p.estado)]">{{ p.estado }}</span></td>
                <td v-if="rol_normalizado === 'institucion'" style="text-align: right; padding-right: 14px;">
                  <span style="cursor: pointer; margin-right: 8px;" title="Editar" @click="editar_parada_boton(p)">✎</span>
                  <span style="cursor: pointer; color: #C70D0E;" title="Eliminar" @click="eliminar_parada_boton(p.id)">🗑</span>
                </td>
              </tr>
              <tr v-if="!cargando_paradas && paradas_paginadas.length === 0">
                <td :colspan="rol_normalizado === 'institucion' ? 6 : 5" style="text-align: center; color: #8a6a52; padding: 20px;">Sin paradas registradas.</td>
              </tr>
            </tbody>
          </table>
          <TablePagination
            :page="pagina_paradas"
            :pageSize="tamano_paradas"
            :totalItems="total_paradas"
            :totalPages="total_paginas_paradas"
            :startItem="inicio_paradas"
            :endItem="fin_paradas"
            @update:page="(p) => (pagina_paradas = p)"
            @update:pageSize="(s) => (tamano_paradas = s)"
          />
        </div>

        <!-- Formulario Parada -->
        <div v-if="mostrar_formulario_parada && rol_normalizado === 'institucion'" class="c">
          <h3>{{ modo_formulario_parada === 'editar' ? `Editando parada #${id_parada_editando}` : 'Nueva parada de transporte' }}</h3>
          <form @submit.prevent="guardar_parada_boton">
            <div class="f">
              <div>
                <label>Código *</label>
                <input v-model="formulario_parada.codigo" type="text" placeholder="BUS-001" required />
              </div>
              <div>
                <label>Nombre *</label>
                <input v-model="formulario_parada.nombre" type="text" placeholder="Parada Central" required />
              </div>
              <div class="s2">
                <label>Vía asociada *</label>
                <div style="border: 1px solid #eadfcb; border-radius: 8px; padding: 8px; max-height: 110px; overflow-y: auto; background: #fbf4e6;">
                  <div
                    v-for="v in lista_vias"
                    :key="v.id"
                    :style="{
                      padding: '4px 8px',
                      cursor: v.estado === 'cierre total' ? 'not-allowed' : 'pointer',
                      borderRadius: '4px',
                      background: formulario_parada.id_via === v.id ? '#fde68a' : 'transparent',
                      opacity: v.estado === 'cierre total' ? 0.4 : 1
                    }"
                    @click="seleccionar_via_para_parada(v)"
                  >
                    <b>{{ v.nombre }}</b>
                    <span :class="['chip', color_estado_via(v.estado)]" style="margin-left: 6px; font-size: 10px;">{{ v.estado }}</span>
                    <span v-if="v.estado === 'cierre total'" style="color: #C70D0E; font-size: 10px; margin-left: 4px;">[Vía cerrada]</span>
                  </div>
                </div>
                <small v-if="formulario_parada.nombre_via" style="color: #0B54B8;">✓ Vía seleccionada: {{ formulario_parada.nombre_via }}</small>
              </div>

              <div>
                <label>Modalidad de transporte *</label>
                <select v-model="formulario_parada.modalidad">
                  <option v-for="mod in opciones_modalidad_parada" :key="mod" :value="mod">{{ mod }}</option>
                </select>
              </div>

              <div>
                <label>Estado de Parada *</label>
                <select v-model="formulario_parada.estado">
                  <option value="activa">Activa</option>
                  <option value="en mantenimiento">En mantenimiento</option>
                  <option value="fuera de servicio">Fuera de servicio</option>
                </select>
              </div>

              <div>
                <label>Hora de apertura *</label>
                <input v-model="formulario_parada.hora_apertura" type="time" required />
              </div>
              <div>
                <label>Hora de cierre *</label>
                <input v-model="formulario_parada.hora_cierre" type="time" required />
              </div>

              <div>
                <label>Tarifa en Bs. *</label>
                <input v-model.number="formulario_parada.tarifa" type="number" step="0.5" min="0" required />
              </div>
              <div>
                <label>Frecuencia de paso en min *</label>
                <input v-model.number="formulario_parada.frecuencia_min" type="number" min="1" required />
              </div>
              <div>
                <label>Aforo máximo *</label>
                <input v-model.number="formulario_parada.aforo" type="number" min="1" required />
              </div>
              <div>
                <label>Accesibilidad</label>
                <select v-model="formulario_parada.accesibilidad">
                  <option>Total</option>
                  <option>Parcial</option>
                  <option>No</option>
                </select>
              </div>

              <div>
                <label>Latitud</label>
                <input v-model.number="formulario_parada.latitud" type="number" step="0.0001" />
              </div>
              <div>
                <label>Longitud</label>
                <input v-model.number="formulario_parada.longitud" type="number" step="0.0001" />
              </div>
              <div>
                <label>Elevación (m.s.n.m.)</label>
                <input v-model.number="formulario_parada.elevacion" type="number" step="1" />
              </div>

              <div class="s2">
                <label>Equipamiento disponible</label>
                <div class="row" style="flex-wrap: wrap; gap: 6px;">
                  <span
                    v-for="eq in opciones_equipamiento"
                    :key="eq"
                    :class="['chip', formulario_parada.equipamiento.includes(eq) ? 'y' : '']"
                    style="cursor: pointer; user-select: none;"
                    @click="toggle_equipamiento(eq)"
                  >{{ eq }} {{ formulario_parada.equipamiento.includes(eq) ? '✓' : '' }}</span>
                </div>
              </div>
            </div>
            <div class="row end" style="gap: 8px; margin-top: 12px;">
              <button type="button" class="btn o" @click="resetear_formulario_parada">Cancelar</button>
              <button type="submit" class="btn r">
                {{ modo_formulario_parada === 'editar' ? 'Actualizar parada' : 'Guardar parada' }}
              </button>
            </div>
          </form>
        </div>
      </div>
    </div>
  </FrameShell>
</template>
