<script setup>
import { ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
  hito_id: { type: Number, default: 1 }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const datos_detalle_hito = ref({
  nombre: 'Panteón Nacional',
  subtitulo: 'Caracas · Libertador · Altagracia',
  descripcion: 'Mausoleo nacional donde reposan los restos del Libertador Simón Bolívar y otros insignes próceres de la historia patria venezolana.',
  coordenadas: '10.5061, -66.9146 · 925 m',
  horario: 'Mar–Dom, 9:00–16:00',
  rating: '4,7 (86 reseñas)',
  categorias: ['Monumento', 'Patrimonio'],
  estado_operativo: 'Disponible',
  rutas: [
    'Ruta Colonial · fija',
    'Caminos del Libertador · fija',
    'Mi paseo del sábado · dinámica'
  ]
})
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="explorar"
    ceja_texto="FICHA TÉCNICA"
    :titulo_vista="datos_detalle_hito.nombre"
    :subtitulo_vista="datos_detalle_hito.subtitulo"
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div style="margin-bottom: 16px;">
      <button class="btn o" style="padding: 6px 14px; font-size: 12px;" @click="emit('navegar', 'explorar')">
        ← Volver al catálogo
      </button>
    </div>

    <div class="g2 l2">
      <!-- Columna 1: Fotografía y Descripción -->
      <div>
        <div class="ph" style="height: 260px;">
          <span>Fotografía Patrimonial · Panteón Nacional</span>
        </div>
        <div class="c" style="margin-top: 16px;">
          <h3>Descripción</h3>
          <p style="line-height: 1.6;">{{ datos_detalle_hito.descripcion }}</p>
          <div style="margin-top: 14px;">
            <span v-for="cat in datos_detalle_hito.categorias" :key="cat" class="chip">
              {{ cat }}
            </span>
            <span class="chip g">{{ datos_detalle_hito.estado_operativo }}</span>
          </div>
        </div>
      </div>

      <!-- Columna 2: Datos y Rutas -->
      <div>
        <div class="c" style="margin-bottom: 16px;">
          <h3>Datos y Ubicación</h3>
          <p style="line-height: 1.8; margin: 0;">
            📍 {{ datos_detalle_hito.coordenadas }}<br>
            🕒 {{ datos_detalle_hito.horario }}<br>
            ⭐ {{ datos_detalle_hito.rating }}
          </p>
        </div>

        <div class="c">
          <h3>Rutas que lo incluyen</h3>
          <div v-for="(r, idx) in datos_detalle_hito.rutas" :key="r" class="it">
            <span class="n">{{ idx + 1 }}</span>
            <span style="font-weight: 600; flex: 1;">{{ r }}</span>
            <button class="btn o" style="padding: 4px 10px; font-size: 11px;" @click="emit('navegar', 'rutas')">
              Ver ruta
            </button>
          </div>
        </div>
      </div>
    </div>
  </FrameShell>
</template>
