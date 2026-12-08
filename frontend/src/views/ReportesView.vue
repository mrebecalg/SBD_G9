<script setup>
import FrameShell from '../components/FrameShell.vue'
import ReportesPdfPanel from '../components/ReportesPdfPanel.vue'

defineProps({
  rol_actual: { type: String, default: 'Institución' },
  clave_rol_actual: { type: String, default: 'i' },
})

const emit = defineEmits(['navegar', 'cerrar_sesion'])
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="reportes"
    ceja_texto="DOCUMENTOS Y DESCARGAS"
    titulo_vista="Reportes"
    @navegar="(destino) => emit('navegar', destino)"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <ReportesPdfPanel />
  </FrameShell>
</template>
