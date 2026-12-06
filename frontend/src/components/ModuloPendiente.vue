<script setup>
import FrameShell from './FrameShell.vue'

defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
  titulo_modulo: { type: String, default: 'Módulo en integración' },
  descripcion_modulo: {
    type: String,
    default: 'Esta sección pertenece a otro módulo del equipo y se habilitará al integrar sus ramas.'
  },
  pestana_activa: { type: String, default: 'perfil' }
})

const emit = defineEmits(['navegar', 'cerrar_sesion'])
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    :pestana_activa="pestana_activa"
    ceja_texto="INTEGRACIÓN DE EQUIPO"
    :titulo_vista="titulo_modulo"
    :subtitulo_vista="descripcion_modulo"
    @navegar="(destino) => emit('navegar', destino)"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div class="c" style="padding: 32px; text-align: center;">
      <p style="font-size: 15px; color: #5c4033; margin-bottom: 20px;">
        Módulo en integración. Puedes continuar usando las vistas activas de tu módulo.
      </p>
      <div class="row" style="justify-content: center; gap: 12px;">
        <button type="button" class="btn r" @click="emit('navegar', 'perfil')">
          Ir a Mi Perfil
        </button>
        <button type="button" class="act" @click="emit('navegar', 'experiencias')">
          Ver Experiencias Promocionales
        </button>
      </div>
    </div>
  </FrameShell>
</template>
