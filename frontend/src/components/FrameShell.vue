<script setup>
import { computed } from 'vue'

const props = defineProps({
  rol_nombre: {
    type: String,
    default: 'Visitante'
  },
  rol_clave: {
    type: String,
    default: 'v' // 'v', 'g', 'c', 'i'
  },
  ceja_texto: {
    type: String,
    default: ''
  },
  titulo_vista: {
    type: String,
    default: ''
  },
  subtitulo_vista: {
    type: String,
    default: ''
  },
  estilo_pildora: {
    type: String,
    default: ''
  },
  pestana_activa: {
    type: String,
    default: 'explorar'
  }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const clase_pildora_rol = computed(() => {
  if (props.estilo_pildora) return props.estilo_pildora
  if (props.rol_clave === 'v') return 'blue'
  if (props.rol_clave === 'g') return 'red'
  if (props.rol_clave === 'c') return 'yel'
  if (props.rol_clave === 'i') return 'w'
  return 'blue'
})
</script>

<template>
  <div class="shell-wrapper">
    <!-- Barra superior principal de navegacion -->
    <header class="bar">
      <div class="logo" @click="emit('navegar', 'explorar')">
        <i>⇄</i>
        <span>RutasVenezuela</span>
      </div>

      <nav>
        <span
          :class="{ active: pestana_activa === 'explorar' }"
          @click="emit('navegar', 'explorar')"
        >
          Explorar
        </span>
        <span
          :class="{ active: pestana_activa === 'rutas' }"
          @click="emit('navegar', 'rutas')"
        >
          Rutas
        </span>
        <span
          :class="{ active: pestana_activa === 'comunidad' }"
          @click="emit('navegar', 'comunidad')"
        >
          La comunidad
        </span>
        <span
          :class="{ active: pestana_activa === 'reportes' }"
          @click="emit('navegar', 'reportes')"
        >
          Reportes
        </span>
      </nav>

      <div class="row" style="gap: 12px;">
        <!-- Pildora selectora de rol -->
        <span
          :class="['pill', clase_pildora_rol]"
          title="Haz clic para alternar el rol de usuario"
          @click="emit('cambiar_rol')"
        >
          {{ rol_nombre }}
        </span>

        <span
          style="cursor: pointer; font-size: 13px; font-weight: 600; opacity: 0.85;"
          title="Mi perfil de usuario"
          @click="emit('navegar', 'perfil')"
        >
          Mi cuenta
        </span>

        <span
          style="cursor: pointer; font-size: 13px; font-weight: 600; opacity: 0.85;"
          title="Cerrar sesion"
          @click="emit('cerrar_sesion')"
        >
          Salir
        </span>
      </div>
    </header>

    <!-- Contenedor del cuerpo de la pagina -->
    <div class="pg">
      <div v-if="titulo_vista" style="margin-bottom: 24px;">
        <div v-if="ceja_texto" class="eb">{{ ceja_texto }}</div>
        <h2>{{ titulo_vista }}</h2>
        <p v-if="subtitulo_vista" class="sub">{{ subtitulo_vista }}</p>
      </div>

      <slot />
    </div>
  </div>
</template>

<style scoped>
.shell-wrapper {
  width: 100%;
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  background: #fff;
}
</style>
