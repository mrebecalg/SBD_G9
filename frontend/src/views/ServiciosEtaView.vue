<script setup>
import { ref, computed } from 'vue'
import FrameShell from '../components/FrameShell.vue'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const filtro_tipo_servicio = ref('Todos')
const activar_posicion_gps = ref(false)

const lista_servicios_ruta = ref([
  { hito: 'Plaza Bolívar', etaBase: 0, servicio: 'Café El Samán', tipo: 'Restaurante' },
  { hito: 'Casa Natal', etaBase: 12, servicio: 'Baños públicos', tipo: 'Baños' },
  { hito: 'Catedral', etaBase: 20, servicio: 'Restaurante Colonial', tipo: 'Restaurante' },
  { hito: 'Panteón Nacional', etaBase: 35, servicio: 'Alquiler de bicicletas', tipo: 'Alquiler' }
])

const servicios_con_eta_calculado = computed(() => {
  let resultado = lista_servicios_ruta.value
  if (filtro_tipo_servicio.value !== 'Todos') {
    resultado = resultado.filter(s => s.tipo === filtro_tipo_servicio.value)
  }
  return resultado.map(s => ({
    ...s,
    eta_mostrar: activar_posicion_gps.value ? `${s.etaBase + 5} min` : `${s.etaBase} min`
  }))
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="rutas"
    ceja_texto="EN RUTA"
    titulo_vista="Ruta Colonial · Servicios y tiempos de llegada"
    subtitulo_vista="Tiempo estimado desde el inicio o tu posición satelital."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div style="margin-bottom: 16px;">
      <button class="btn o" style="padding: 6px 14px; font-size: 12px;" @click="emit('navegar', 'rutas')">
        ← Volver a explorar rutas
      </button>
    </div>

    <div class="row sp" style="margin-bottom: 20px;">
      <div class="row">
        <div>
          <label>Tipo de servicio</label>
          <select v-model="filtro_tipo_servicio">
            <option>Todos</option>
            <option>Restaurante</option>
            <option>Baños</option>
            <option>Alquiler</option>
          </select>
        </div>
        <div style="padding-top: 18px;">
          <button
            class="btn o"
            :style="activar_posicion_gps ? 'background: #0B54B8; color: #fff;' : ''"
            @click="activar_posicion_gps = !activar_posicion_gps"
          >
            📍 Desde mi posición {{ activar_posicion_gps ? '(GPS Activo)' : '' }}
          </button>
        </div>
      </div>

      <div style="padding-top: 18px; display: flex; gap: 8px;">
        <button class="btn" @click="emit('navegar', 'comunidad')">
          Ver valoraciones y opiniones
        </button>
      </div>
    </div>

    <div class="c">
      <div v-for="(s, idx) in servicios_con_eta_calculado" :key="s.hito" class="it">
        <span class="n">{{ idx + 1 }}</span>
        <b style="width: 200px;">{{ s.hito }}</b>
        <span class="chip y">ETA {{ s.eta_mostrar }}</span>
        <span class="chip">{{ s.servicio }}</span>
      </div>
    </div>
  </FrameShell>
</template>
