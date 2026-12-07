<script setup>
import { computed, onMounted, provide, ref } from 'vue'
import ModuloPendiente from './components/ModuloPendiente.vue'
import CredencialesView from './views/CredencialesView.vue'
import EvaluacionView from './views/EvaluacionView.vue'
import ExperienciasView from './views/ExperienciasView.vue'
import GuiasView from './views/GuiasView.vue'
import IncidenciasView from './views/IncidenciasView.vue'
import LoginView from './views/LoginView.vue'
import RecorridosView from './views/RecorridosView.vue'
import RegisterProfileView from './views/RegisterProfileView.vue'
import ReportesView from './views/ReportesView.vue'
import RouteBuilderView from './views/RouteBuilderView.vue'
import RutasExplorarView from './views/RutasExplorarView.vue'
import RutasFijasView from './views/RutasFijasView.vue'
import ServiciosEtaView from './views/ServiciosEtaView.vue'
import ValoracionesView from './views/ValoracionesView.vue'
import ViasParadasView from './views/ViasParadasView.vue'
import { getMe, getSession, logout, setOnUnauthorized } from './services/api.js'

const pantalla_actual = ref('login')
const usuario_autenticado = ref(null)
const verificando_sesion = ref(true)
const guia_preseleccionado_exp = ref('')

provide('sesion_usuario', usuario_autenticado)

const MAPA_ROLES = {
  visitante: { clave: 'v', nombre: 'Visitante', estilo: 'blue' },
  guia: { clave: 'g', nombre: 'Guía', estilo: 'red' },
  comercio: { clave: 'c', nombre: 'Comercio', estilo: 'yel' },
  institucion: { clave: 'i', nombre: 'Institución', estilo: 'w' },
}

const PANTALLAS_PERMITIDAS_POR_ROL = {
  visitante: new Set(['perfil', 'guias', 'experiencias', 'credenciales', 'evaluacion', 'comunidad', 'reportes']),
  guia: new Set(['perfil', 'experiencias', 'credenciales', 'comunidad', 'reportes']),
  comercio: new Set(['perfil', 'guias', 'experiencias', 'credenciales', 'comunidad', 'reportes']),
  institucion: new Set(['perfil', 'guias', 'experiencias', 'credenciales', 'comunidad', 'reportes']),
}

const PANTALLAS_INTEGRACION = new Set([
  'explorar',
  'hito-form',
  'hito-detalle',
  'rutas',
  'ruta-builder',
  'rutas-fijas',
  'recorridos',
  'vias-paradas',
  'servicios-eta',
  'incidencias',
])

const rol_activo = computed(() => {
  const rol = usuario_autenticado.value?.rol
  return MAPA_ROLES[rol] || MAPA_ROLES.visitante
})

function cerrar_sesion_usuario() {
  logout()
  usuario_autenticado.value = null
  pantalla_actual.value = 'login'
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

function manejar_login_exitoso(datos_me) {
  usuario_autenticado.value = datos_me
  pantalla_actual.value = 'perfil'
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

function ir_a_experiencias_con_guia(idGuia) {
  guia_preseleccionado_exp.value = idGuia || ''
  navegar_a_pantalla('experiencias')
}

function navegar_a_pantalla(destino_nombre) {
  if (!usuario_autenticado.value) {
    pantalla_actual.value = destino_nombre === 'registro' ? 'registro' : 'login'
    window.scrollTo({ top: 0, behavior: 'smooth' })
    return
  }

  if (destino_nombre === 'login' || destino_nombre === 'registro') {
    pantalla_actual.value = 'perfil'
    return
  }

  if (destino_nombre === 'guias' && usuario_autenticado.value.rol === 'guia') {
    pantalla_actual.value = 'experiencias'
    window.scrollTo({ top: 0, behavior: 'smooth' })
    return
  }

  const permitidas = PANTALLAS_PERMITIDAS_POR_ROL[usuario_autenticado.value.rol]
  if (permitidas && (permitidas.has(destino_nombre) || PANTALLAS_INTEGRACION.has(destino_nombre))) {
    pantalla_actual.value = destino_nombre
  } else {
    pantalla_actual.value = 'perfil'
  }
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

onMounted(async () => {
  setOnUnauthorized(() => {
    usuario_autenticado.value = null
    pantalla_actual.value = 'login'
  })

  const sesion = getSession()
  if (sesion) {
    try {
      const me = await getMe()
      usuario_autenticado.value = me
      pantalla_actual.value = 'perfil'
    } catch {
      logout()
      usuario_autenticado.value = null
      pantalla_actual.value = 'login'
    }
  }
  verificando_sesion.value = false
})
</script>

<template>
  <div class="app-root" :class="{ br: pantalla_actual !== 'login' }" :data-r="rol_activo.clave">
    <div v-if="verificando_sesion" class="pantalla-cargando">
      Verificando sesión...
    </div>

    <!-- 1. Inicio de Sesión -->
    <LoginView
      v-else-if="pantalla_actual === 'login'"
      @inicio_sesion_exitoso="manejar_login_exitoso"
      @navegar_registro="navegar_a_pantalla('registro')"
    />

    <!-- 2. Registro / Mi Perfil -->
    <RegisterProfileView
      v-else-if="pantalla_actual === 'registro' || pantalla_actual === 'perfil'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      :usuario_autenticado="usuario_autenticado"
      @navegar="navegar_a_pantalla"
      @perfil_actualizado="(datos) => (usuario_autenticado = datos)"
      @cerrar_sesion="cerrar_sesion_usuario"
    />

    <!-- 2.5 Directorio / Padrón de Guías -->
    <GuiasView
      v-else-if="pantalla_actual === 'guias'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @ir_a_experiencias="ir_a_experiencias_con_guia"
      @cerrar_sesion="cerrar_sesion_usuario"
    />

    <!-- 3. Experiencias Promocionales -->
    <ExperienciasView
      v-else-if="pantalla_actual === 'experiencias'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      :guia_preseleccionado="guia_preseleccionado_exp"
      @limpiar_guia_preseleccionado="guia_preseleccionado_exp = ''"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
    />

    <!-- 4. Credenciales Digitales -->
    <CredencialesView
      v-else-if="pantalla_actual === 'credenciales'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
    />

    <!-- 5. Emitir Evaluación (solo visitante) -->
    <EvaluacionView
      v-else-if="pantalla_actual === 'evaluacion'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
    />

    <!-- 6. Comunidad y Valoraciones -->
    <ValoracionesView
      v-else-if="pantalla_actual === 'comunidad'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
    />

    <!-- 7. Reportes -->
    <ReportesView
      v-else-if="pantalla_actual === 'reportes'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
    />

    <!-- 8. Vistas de Módulo 2 (Movilidad) -->
    <RutasExplorarView
      v-else-if="pantalla_actual === 'explorar'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
    />
    <RouteBuilderView
      v-else-if="pantalla_actual === 'rutas' || pantalla_actual === 'ruta-builder'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
    />
    <RutasFijasView
      v-else-if="pantalla_actual === 'rutas-fijas'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
    />
    <RecorridosView
      v-else-if="pantalla_actual === 'recorridos'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
    />
    <ViasParadasView
      v-else-if="pantalla_actual === 'vias-paradas'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
    />
    <ServiciosEtaView
      v-else-if="pantalla_actual === 'servicios-eta'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
    />
    <IncidenciasView
      v-else-if="pantalla_actual === 'incidencias'"
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
    />

    <!-- 9. Placeholders de Módulo 1 en integración -->
    <ModuloPendiente
      v-else
      :rol_actual="rol_activo.nombre"
      :clave_rol_actual="rol_activo.clave"
      :pestana_activa="pantalla_actual"
      titulo_modulo="Módulo en integración"
      @navegar="navegar_a_pantalla"
      @cerrar_sesion="cerrar_sesion_usuario"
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
.pantalla-cargando {
  min-height: 100vh;
  display: grid;
  place-items: center;
  font-size: 15px;
  font-weight: 600;
  color: #4A240A;
}
</style>
