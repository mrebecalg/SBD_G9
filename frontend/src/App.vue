<script setup>
import { ref, computed } from 'vue'
import LoginView from './views/LoginView.vue'
import RegisterProfileView from './views/RegisterProfileView.vue'
import HitosListView from './views/HitosListView.vue'
import HitoFormView from './views/HitoFormView.vue'
import HitoDetailView from './views/HitoDetailView.vue'
import RutasExplorarView from './views/RutasExplorarView.vue'
import RouteBuilderView from './views/RouteBuilderView.vue'
import RutasFijasView from './views/RutasFijasView.vue'
import RecorridosView from './views/RecorridosView.vue'
import ViasParadasView from './views/ViasParadasView.vue'
import ServiciosEtaView from './views/ServiciosEtaView.vue'
import ValoracionesView from './views/ValoracionesView.vue'
import EvaluacionView from './views/EvaluacionView.vue'
import IncidenciasView from './views/IncidenciasView.vue'
import ReportesView from './views/ReportesView.vue'

// Estado reactivo de pantalla actual: inicia en 'login'
const pantalla_actual = ref('login')
const hito_seleccionado_id = ref(1)

// Sistema de roles dinámicos de usuario
const lista_roles = [
  { clave: 'v', nombre: 'Visitante', estilo: 'blue' },
  { clave: 'g', nombre: 'Guía', estilo: 'red' },
  { clave: 'c', nombre: 'Comercio', estilo: 'yel' },
  { clave: 'i', nombre: 'Institución', estilo: 'w' }
]
const indice_rol_activo = ref(0)
const rol_activo = computed(() => lista_roles[indice_rol_activo.value])

function cambiar_rol_boton() {
  indice_rol_activo.value = (indice_rol_activo.value + 1) % lista_roles.length
}

function navegar_a_pantalla(destino_nombre) {
  pantalla_actual.value = destino_nombre
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

function cerrar_sesion_usuario_boton() {
  pantalla_actual.value = 'login'
  window.scrollTo({ top: 0, behavior: 'smooth' })
}
</script>

<template>
  <div class="app-root" :class="{ br: pantalla_actual !== 'login' }" :data-r="rol_activo.clave">
    <!-- 1. Pantalla de Inicio de Sesión -->
    <LoginView
      v-if="pantalla_actual === 'login'"
      @inicio_sesion_exitoso="navegar_a_pantalla('explorar')"
      @navegar_registro="navegar_a_pantalla('registro')"
    />

    <!-- 2. Registro / Perfil -->
    <RegisterProfileView
      v-else-if="pantalla_actual === 'registro' || pantalla_actual === 'perfil'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 3. Catálogo de Hitos (Explorar) -->
    <HitosListView
      v-else-if="pantalla_actual === 'explorar'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @seleccionar_hito="(id) => hito_seleccionado_id = id"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 4. Formulario de Hito -->
    <HitoFormView
      v-else-if="pantalla_actual === 'hito-form'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 5. Ficha de Detalle de Hito -->
    <HitoDetailView
      v-else-if="pantalla_actual === 'hito-detalle'"
      :hito_id="hito_seleccionado_id"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 6. Explorador de Rutas -->
    <RutasExplorarView
      v-else-if="pantalla_actual === 'rutas'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 7. Constructor de Ruta Dinámica -->
    <RouteBuilderView
      v-else-if="pantalla_actual === 'ruta-builder'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 8. Gestión de Rutas Fijas -->
    <RutasFijasView
      v-else-if="pantalla_actual === 'rutas-fijas'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 9. Recorridos -->
    <RecorridosView
      v-else-if="pantalla_actual === 'recorridos'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 10. Vías y Paradas -->
    <ViasParadasView
      v-else-if="pantalla_actual === 'vias-paradas'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 11. Servicios y ETA en Ruta -->
    <ServiciosEtaView
      v-else-if="pantalla_actual === 'servicios-eta'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 12. Comunidad y Valoraciones -->
    <ValoracionesView
      v-else-if="pantalla_actual === 'comunidad'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 13. Evaluación / Reseña -->
    <EvaluacionView
      v-else-if="pantalla_actual === 'evaluacion'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 14. Reporte de Incidencias -->
    <IncidenciasView
      v-else-if="pantalla_actual === 'incidencias'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />

    <!-- 15. Panel de Reportes Estadísticos -->
    <ReportesView
      v-else-if="pantalla_actual === 'reportes'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cambiar_rol="cambiar_rol_boton"
      @cerrar_sesion="cerrar_sesion_usuario_boton"
    />
  </div>
</template>

<style scoped>
.app-root {
  width: 100%;
  min-height: 100vh;
  background: #fff;
  display: flex;
  flex-direction: column;
}
</style>
