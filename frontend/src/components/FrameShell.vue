<script setup>
import { computed, inject, ref } from 'vue'

const props = defineProps({
  rol_nombre: {
    type: String,
    default: 'Visitante',
  },
  rol_clave: {
    type: String,
    default: 'v',
  },
  ceja_texto: {
    type: String,
    default: '',
  },
  titulo_vista: {
    type: String,
    default: '',
  },
  subtitulo_vista: {
    type: String,
    default: '',
  },
  estilo_pildora: {
    type: String,
    default: '',
  },
  pestana_activa: {
    type: String,
    default: 'perfil',
  },
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const sesion_usuario = inject('sesion_usuario', ref(null))

const MENU_POR_ROL = {
  visitante: [
    { id: 'perfil', label: 'Mi Perfil' },
    { id: 'experiencias', label: 'Experiencias Promocionales' },
    { id: 'credenciales', label: 'Mis Credenciales' },
    { id: 'evaluacion', label: 'Emitir Evaluación' },
    { id: 'comunidad', label: 'Valoraciones' },
    { id: 'reportes', label: 'Reportes' },
  ],
  guia: [
    { id: 'perfil', label: 'Mi Perfil' },
    { id: 'experiencias', label: 'Experiencias Promocionales' },
    { id: 'credenciales', label: 'Validar/Canjear Credenciales' },
    { id: 'comunidad', label: 'Valoraciones' },
    { id: 'reportes', label: 'Reportes' },
  ],
  comercio: [
    { id: 'perfil', label: 'Mi Perfil' },
    { id: 'experiencias', label: 'Experiencias Promocionales' },
    { id: 'credenciales', label: 'Validar/Canjear Credenciales' },
    { id: 'comunidad', label: 'Valoraciones' },
    { id: 'reportes', label: 'Reportes' },
  ],
  institucion: [
    { id: 'perfil', label: 'Mi Perfil' },
    { id: 'experiencias', label: 'Experiencias Promocionales' },
    { id: 'credenciales', label: 'Credenciales (consulta)' },
    { id: 'comunidad', label: 'Valoraciones' },
    { id: 'reportes', label: 'Reportes' },
  ],
}

const ETIQUETAS_ROL = {
  visitante: { nombre: 'Visitante', pill: 'blue' },
  guia: { nombre: 'Guía', pill: 'red' },
  comercio: { nombre: 'Comercio', pill: 'yel' },
  institucion: { nombre: 'Institución', pill: 'w' },
}

const esta_autenticado = computed(() => Boolean(sesion_usuario?.value))
const rol_real = computed(() => sesion_usuario?.value?.rol || '')
const id_usuario_real = computed(() => sesion_usuario?.value?.id_usuario || '')

const items_menu = computed(() => {
  if (!esta_autenticado.value) {
    return [
      { id: 'login', label: 'Login' },
      { id: 'registro', label: 'Registro' },
    ]
  }
  return MENU_POR_ROL[rol_real.value] || MENU_POR_ROL.visitante
})

const nombre_rol_mostrar = computed(() => {
  if (esta_autenticado.value && ETIQUETAS_ROL[rol_real.value]) {
    return ETIQUETAS_ROL[rol_real.value].nombre
  }
  return props.rol_nombre
})

const clase_pildora_rol = computed(() => {
  if (esta_autenticado.value && ETIQUETAS_ROL[rol_real.value]) {
    return ETIQUETAS_ROL[rol_real.value].pill
  }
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
    <header class="bar">
      <div class="logo" @click="emit('navegar', esta_autenticado ? 'perfil' : 'login')">
        <i>⇄</i>
        <span>RutasVenezuela</span>
      </div>

      <nav class="nav-rol">
        <span
          v-for="item in items_menu"
          :key="item.id"
          :class="{ active: pestana_activa === item.id }"
          @click="emit('navegar', item.id)"
        >
          {{ item.label }}
        </span>
      </nav>

      <div class="row" style="gap: 10px; align-items: center;">
        <template v-if="esta_autenticado">
          <span class="usuario_id_badge" :title="`Sesión activa: ${id_usuario_real}`">
            {{ id_usuario_real }}
          </span>
          <span :class="['pill', clase_pildora_rol]" style="cursor: default;">
            {{ nombre_rol_mostrar }}
          </span>
          <button
            type="button"
            class="btn-salir"
            @click="emit('cerrar_sesion')"
          >
            Cerrar sesión
          </button>
        </template>
        <template v-else>
          <span
            style="cursor: pointer; font-size: 13px; font-weight: 600; color: #0B54B8;"
            @click="emit('navegar', 'login')"
          >
            Iniciar sesión
          </span>
        </template>
      </div>
    </header>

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
.nav-rol {
  display: flex;
  flex-wrap: wrap;
  gap: 14px;
}
.usuario_id_badge {
  font-size: 12px;
  font-weight: 700;
  color: #4A240A;
  background: #f5efe6;
  padding: 4px 10px;
  border-radius: 999px;
}
.btn-salir {
  background: transparent;
  border: 1px solid #C70D0E;
  color: #C70D0E;
  font-size: 12px;
  font-weight: 700;
  padding: 5px 12px;
  border-radius: 999px;
  cursor: pointer;
}
.btn-salir:hover {
  background: #C70D0E;
  color: #fff;
}
</style>
