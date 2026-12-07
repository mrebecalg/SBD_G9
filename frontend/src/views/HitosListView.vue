<script setup>
import { ref, computed } from 'vue'
import FrameShell from '../components/FrameShell.vue'

const props = defineProps({
  rol_actual: { type: String, default: 'Institución' },
  clave_rol_actual: { type: String, default: 'i' }
})

const emit = defineEmits(['navegar', 'seleccionar_hito', 'cambiar_rol', 'cerrar_sesion'])

const lista_hitos = ref([
  { id: 1, nombre: "Panteón Nacional", categoria: "Monumento histórico", ubicacion: "Dist. Capital · Libertador · Altagracia", estado_operativo: "Disponible", elevacion: 925 },
  { id: 2, nombre: "Plaza Bolívar de Caracas", categoria: "Plaza", ubicacion: "Dist. Capital · Libertador · Catedral", estado_operativo: "Disponible", elevacion: 920 },
  { id: 3, nombre: "Casa Natal del Libertador", categoria: "Museo", ubicacion: "Dist. Capital · Libertador · Catedral", estado_operativo: "En restauración", elevacion: 918 },
  { id: 4, nombre: "Teleférico Warairarepano", categoria: "Mirador", ubicacion: "Dist. Capital · Libertador · San José", estado_operativo: "Cierre temporal", elevacion: 1000 },
  { id: 5, nombre: "Mural de Cruz-Diez", categoria: "Arte urbano", ubicacion: "Miranda · Sucre · Petare", estado_operativo: "Disponible", elevacion: 870 },
  { id: 6, nombre: "Mercado Principal de Chacao", categoria: "Mercado tradicional", ubicacion: "Miranda · Chacao · Chacao", estado_operativo: "Disponible", elevacion: 905 },
  { id: 7, nombre: "Casco Colonial de Coro", categoria: "Patrimonio", ubicacion: "Falcón · Miranda · San Antonio", estado_operativo: "Disponible", elevacion: 16 },
  { id: 8, nombre: "Parque Nacional Canaima", categoria: "Parque natural", ubicacion: "Bolívar · Gran Sabana · Canaima", estado_operativo: "Disponible", elevacion: 1020 }
])

const busqueda_texto_filtro = ref('')
const categoria_seleccionada_filtro = ref('Todas')
const estado_operativo_filtro = ref('Todos')
const region_seleccionada_filtro = ref('Todos')

const colores_estado_hitos = {
  "Disponible": "g",
  "En restauración": "y",
  "Cierre temporal": "r",
  "Cerrado": "d"
}

const hitos_filtrados_lista = computed(() => {
  return lista_hitos.value.filter(h => {
    const coincide_busqueda = !busqueda_texto_filtro.value || h.nombre.toLowerCase().includes(busqueda_texto_filtro.value.toLowerCase()) || h.ubicacion.toLowerCase().includes(busqueda_texto_filtro.value.toLowerCase())
    const coincide_categoria = categoria_seleccionada_filtro.value === 'Todas' || h.categoria.includes(categoria_seleccionada_filtro.value)
    const coincide_operatividad = estado_operativo_filtro.value === 'Todos' || h.estado_operativo === estado_operativo_filtro.value
    const coincide_region = region_seleccionada_filtro.value === 'Todos' || h.ubicacion.includes(region_seleccionada_filtro.value)
    return coincide_busqueda && coincide_categoria && coincide_operatividad && coincide_region
  })
})

function limpiar_filtros_boton() {
  busqueda_texto_filtro.value = ''
  categoria_seleccionada_filtro.value = 'Todas'
  estado_operativo_filtro.value = 'Todos'
  region_seleccionada_filtro.value = 'Todos'
}
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="explorar"
    ceja_texto="CATÁLOGO"
    titulo_vista="Hitos turísticos"
    subtitulo_vista="Busca, ordena y administra los puntos de interés de Venezuela."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <!-- Tarjeta de Filtros -->
    <div class="c" style="margin-bottom: 20px;">
      <div class="g4">
        <div>
          <label>Búsqueda</label>
          <input
            v-model="busqueda_texto_filtro"
            type="text"
            placeholder="Nombre del hito…"
          />
        </div>
        <div>
          <label>Categoría</label>
          <select v-model="categoria_seleccionada_filtro">
            <option>Todas</option>
            <option>Museo</option>
            <option>Plaza</option>
            <option>Parque natural</option>
            <option>Monumento histórico</option>
            <option>Arte urbano</option>
            <option>Mercado tradicional</option>
            <option>Patrimonio</option>
          </select>
        </div>
        <div>
          <label>Estado operativo</label>
          <select v-model="estado_operativo_filtro">
            <option>Todos</option>
            <option>Disponible</option>
            <option>En restauración</option>
            <option>Cierre temporal</option>
            <option>Cerrado</option>
          </select>
        </div>
        <div>
          <label>Estado / Municipio</label>
          <select v-model="region_seleccionada_filtro">
            <option>Todos</option>
            <option>Distrito Capital</option>
            <option>Miranda</option>
            <option>Falcón</option>
            <option>Bolívar</option>
          </select>
        </div>
      </div>

      <div class="row end">
        <button class="btn o" @click="limpiar_filtros_boton">Limpiar</button>
        <button class="btn y" @click="emit('navegar', 'hito-form')">+ Nuevo hito</button>
      </div>
    </div>

    <!-- Tabla de Datos -->
    <div class="c" style="padding: 0; overflow: hidden;">
      <table>
        <thead>
          <tr>
            <th>Nombre ⇅</th>
            <th>Categoría ⇅</th>
            <th>Estado · Municipio · Parroquia ⇅</th>
            <th>Estado operativo ⇅</th>
            <th>Elev. (m) ⇅</th>
            <th style="text-align: right; padding-right: 20px;">Acciones</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="h in hitos_filtrados_lista" :key="h.id">
            <td>
              <b style="cursor: pointer; color: #0B54B8;" @click="emit('seleccionar_hito', h.id); emit('navegar', 'hito-detalle')">
                {{ h.nombre }}
              </b>
            </td>
            <td>{{ h.categoria }}</td>
            <td>{{ h.ubicacion }}</td>
            <td>
              <span :class="['chip', colores_estado_hitos[h.estado_operativo] || '']">
                {{ h.estado_operativo }}
              </span>
            </td>
            <td>{{ h.elevacion }}</td>
            <td style="text-align: right; padding-right: 20px;">
              <span
                style="cursor: pointer; margin-right: 12px; font-size: 15px;"
                title="Ver detalle"
                @click="emit('seleccionar_hito', h.id); emit('navegar', 'hito-detalle')"
              >👁️</span>
              <span
                style="cursor: pointer; margin-right: 12px; font-size: 15px;"
                title="Editar"
                @click="emit('navegar', 'hito-form')"
              >✎</span>
              <span
                style="cursor: pointer; color: #C70D0E; font-size: 15px;"
                title="Eliminar"
                @click="lista_hitos = lista_hitos.filter(item => item.id !== h.id)"
              >🗑</span>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Paginación informativa -->
    <div class="row sp" style="margin-top: 16px;">
      <span>Mostrando {{ hitos_filtrados_lista.length }} de {{ lista_hitos.length }} hitos</span>
      <span class="row" style="gap: 4px;">
        <span class="chip" style="cursor: pointer;">‹</span>
        <span class="chip y" style="cursor: pointer;">1</span>
        <span class="chip" style="cursor: pointer;">2</span>
        <span class="chip" style="cursor: default;">…</span>
        <span class="chip" style="cursor: pointer;">›</span>
      </span>
    </div>
  </FrameShell>
</template>
