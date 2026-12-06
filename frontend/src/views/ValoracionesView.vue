<script setup>
import { ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

function generar_estrellas_graficas(cantidad) {
  return '★'.repeat(cantidad) + '☆'.repeat(5 - cantidad)
}

const lista_resenas_comunidad = ref([
  { autor: 'María G.', estrellas: 5, comentario: 'Excelente guía, muy buena historia e indicaciones claras.' },
  { autor: 'Carlos R.', estrellas: 4, comentario: 'Bonito recorrido, algo de calor pero muy seguro de día.' },
  { autor: 'Ana P.', estrellas: 4, comentario: 'Excelente experiencia cultural en el centro histórico.' }
])

const distribucion_estrellas_barras = [
  { estrellas: 5, ancho_px: 210 },
  { estrellas: 4, ancho_px: 60 },
  { estrellas: 3, ancho_px: 18 },
  { estrellas: 2, ancho_px: 9 },
  { estrellas: 1, ancho_px: 3 }
]
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="comunidad"
    ceja_texto="COMUNIDAD"
    titulo_vista="Valoraciones · Ruta Colonial"
    subtitulo_vista="Calidad y seguridad percibida por los visitantes."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div class="row sp" style="margin-bottom: 20px;">
      <span style="font-size: 14px; color: #8a6a52;">Comunidad participativa de RutasVenezuela</span>
      <div class="row">
        <button class="btn y" @click="emit('navegar', 'evaluacion')">
          + Escribir reseña
        </button>
        <button class="btn r" @click="emit('navegar', 'incidencias')">
          ⚠ Reportar incidencia
        </button>
      </div>
    </div>

    <div class="g2 l2">
      <!-- Columna 1: Puntuaciones y Reseñas -->
      <div>
        <!-- Tarjeta Resumen -->
        <div class="c" style="margin-bottom: 16px;">
          <div class="row" style="gap: 40px;">
            <div>
              <div style="font-size: 48px; font-weight: 700; color: #0B54B8; line-height: 1;">
                4,5
              </div>
              <span class="star" style="display: block; margin-top: 4px;">{{ generar_estrellas_graficas(5) }}</span>
            </div>
            <div>
              <div style="font-size: 48px; font-weight: 700; color: #C70D0E; line-height: 1;">
                4,2
              </div>
              <small style="color: #8a6a52; font-weight: 600;">Seguridad percibida</small>
            </div>
          </div>
        </div>

        <!-- Lista de Reseñas -->
        <div v-for="r in lista_resenas_comunidad" :key="r.autor" class="c" style="margin-bottom: 10px;">
          <b>{{ r.autor }}</b> &nbsp;
          <span class="star">{{ generar_estrellas_graficas(r.estrellas) }}</span> &nbsp;
          <span class="chip g">Recorrido verificado</span>
          <p style="margin: 6px 0 0; line-height: 1.5;">{{ r.comentario }}</p>
        </div>
      </div>

      <!-- Columna 2: Gráfico de Distribución -->
      <div class="c">
        <h3>Distribución de calificaciones</h3>
        <div v-for="d in distribucion_estrellas_barras" :key="d.estrellas" class="row" style="margin: 12px 0;">
          <span style="width: 30px; font-weight: 600;">{{ d.estrellas }}★</span>
          <div style="flex: 1;">
            <div class="bx" :style="{ width: `${d.ancho_px}px` }"></div>
          </div>
        </div>
      </div>
    </div>
  </FrameShell>
</template>
