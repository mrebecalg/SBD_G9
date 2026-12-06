<script setup>
import { ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const calificacion_estrellas = ref(4)
const seguridad_percibida_estrellas = ref(5)
const opinion_comentario_texto = ref('')
const mensaje_notificacion_resena = ref('')

function generar_estrellas_graficas(cantidad) {
  return '★'.repeat(cantidad) + '☆'.repeat(5 - cantidad)
}

function publicar_resena_boton() {
  mensaje_notificacion_resena.value = '✓ ¡Gracias por tu reseña! Ha sido publicada y verificada por la comunidad.'
  setTimeout(() => {
    mensaje_notificacion_resena.value = ''
    emit('navegar', 'comunidad')
  }, 1200)
}
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="comunidad"
    ceja_texto="OPINIÓN"
    titulo_vista="Evalúa tu recorrido"
    subtitulo_vista="Tu reseña ayuda a la comunidad."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div style="margin-bottom: 16px;">
      <button class="btn o" style="padding: 6px 14px; font-size: 12px;" @click="emit('navegar', 'comunidad')">
        ← Volver a valoraciones
      </button>
    </div>

    <div class="ban">
      ✓ Recorrido completado el 28/10/2026. Reseña habilitada.
    </div>

    <div v-if="mensaje_notificacion_resena" class="ban" style="background: #eaf1fb; color: #0B54B8;">
      {{ mensaje_notificacion_resena }}
    </div>

    <div class="c" style="max-width: 760px;">
      <h3>Ruta Colonial · Libertador, Distrito Capital</h3>
      <form @submit.prevent="publicar_resena_boton">
        <div class="f">
          <div>
            <label>Calificación general</label>
            <div class="row">
              <span
                class="star"
                style="cursor: pointer; user-select: none;"
                @click="calificacion_estrellas = (calificacion_estrellas % 5) + 1"
              >
                {{ generar_estrellas_graficas(calificacion_estrellas) }}
              </span>
              <span style="font-weight: 700; color: #0B54B8;">({{ calificacion_estrellas }}/5)</span>
            </div>
          </div>

          <div>
            <label>Seguridad percibida</label>
            <div class="row">
              <span
                class="star"
                style="cursor: pointer; user-select: none;"
                @click="seguridad_percibida_estrellas = (seguridad_percibida_estrellas % 5) + 1"
              >
                {{ generar_estrellas_graficas(seguridad_percibida_estrellas) }}
              </span>
              <span style="font-weight: 700; color: #0B54B8;">({{ seguridad_percibida_estrellas }}/5)</span>
            </div>
          </div>

          <div class="s2">
            <label>Tu opinión</label>
            <textarea
              v-model="opinion_comentario_texto"
              rows="5"
              placeholder="Cuéntanos cómo fue tu experiencia, los puntos destacados, accesibilidad o sugerencias…"
              required
            ></textarea>
          </div>
        </div>

        <div class="row end">
          <button type="submit" class="btn">Publicar reseña</button>
        </div>
      </form>
    </div>
  </FrameShell>
</template>
