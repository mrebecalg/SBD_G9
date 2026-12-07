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
    { id: 'hitos', label: 'Hitos Turísticos' },
    { id: 'abiertos-ahora', label: 'Abiertos Ahora' },
    { id: 'visor-ra', label: 'Visor RA' },
    { id: 'calculadora-ruta', label: 'Calculadora de Ruta' },
    { id: 'explorar', label: 'Explorar Rutas' },
    { id: 'rutas-fijas', label: 'Rutas Fijas' },
    { id: 'ruta-builder', label: 'Mi Ruta' },
    { id: 'recorridos', label: 'Recorridos' },
    { id: 'vias-paradas', label: 'Vías y Paradas' },
    { id: 'incidencias', label: 'Incidencias' },
    { id: 'guias', label: 'Guías' },
    { id: 'experiencias', label: 'Experiencias Promocionales' },
    { id: 'credenciales', label: 'Mis Credenciales' },
    { id: 'evaluacion', label: 'Emitir Evaluación' },
    { id: 'comunidad', label: 'Valoraciones' },
  ],
  guia: [
    { id: 'perfil', label: 'Mi Perfil' },
    { id: 'hitos', label: 'Hitos Turísticos' },
    { id: 'abiertos-ahora', label: 'Abiertos Ahora' },
    { id: 'visor-ra', label: 'Visor RA' },
    { id: 'calculadora-ruta', label: 'Calculadora de Ruta' },
    { id: 'explorar', label: 'Explorar Rutas' },
    { id: 'rutas-fijas', label: 'Rutas Fijas' },
    { id: 'vias-paradas', label: 'Vías y Paradas' },
    { id: 'incidencias', label: 'Incidencias' },
    { id: 'experiencias', label: 'Experiencias Promocionales' },
    { id: 'credenciales', label: 'Validar Credenciales' },
    { id: 'comunidad', label: 'Valoraciones' },
    { id: 'resumen', label: 'Resumen' },
    { id: 'reportes', label: 'Reportes' },
  ],
  comercio: [
    { id: 'perfil', label: 'Mi Perfil' },
    { id: 'hitos', label: 'Hitos Turísticos' },
    { id: 'abiertos-ahora', label: 'Abiertos Ahora' },
    { id: 'visor-ra', label: 'Visor RA' },
    { id: 'calculadora-ruta', label: 'Calculadora de Ruta' },
    { id: 'explorar', label: 'Explorar Rutas' },
    { id: 'rutas-fijas', label: 'Rutas Fijas' },
    { id: 'guias', label: 'Guías Aliados' },
    { id: 'experiencias', label: 'Experiencias Promocionales' },
    { id: 'credenciales', label: 'Validar Credenciales' },
    { id: 'comunidad', label: 'Valoraciones' },
    { id: 'resumen', label: 'Resumen' },
    { id: 'reportes', label: 'Reportes' },
  ],
  institucion: [
    { id: 'perfil', label: 'Mi Perfil' },
    { id: 'hitos', label: 'Hitos Turísticos' },
    { id: 'territorio', label: 'Territorio' },
    { id: 'categorias', label: 'Categorías de Hitos' },
    { id: 'abiertos-ahora', label: 'Abiertos Ahora' },
    { id: 'visor-ra', label: 'Visor RA' },
    { id: 'calculadora-ruta', label: 'Calculadora de Ruta' },
    { id: 'explorar', label: 'Explorar Rutas' },
    { id: 'rutas-fijas', label: 'Rutas Fijas' },
    { id: 'vias-paradas', label: 'Vías y Paradas' },
    { id: 'incidencias', label: 'Incidencias' },
    { id: 'guias', label: 'Padrón de Guías' },
    { id: 'experiencias', label: 'Experiencias Promocionales' },
    { id: 'credenciales', label: 'Credenciales' },
    { id: 'comunidad', label: 'Valoraciones' },
    { id: 'resumen', label: 'Resumen' },
    { id: 'reportes', label: 'Reportes' },
  ],
}

const ETIQUETAS_ROL = {
  visitante: { nombre: 'Visitante', pill: 'blue', colorTexto: '#0B54B8' },
  guia: { nombre: 'Guía', pill: 'red', colorTexto: '#C70D0E' },
  comercio: { nombre: 'Comercio', pill: 'yel', colorTexto: '#7A4A00' },
  institucion: { nombre: 'Institución', pill: 'w', colorTexto: '#0B54B8' },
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

const color_texto_salir = computed(() => {
  if (esta_autenticado.value && ETIQUETAS_ROL[rol_real.value]) {
    return ETIQUETAS_ROL[rol_real.value].colorTexto
  }
  return '#0B54B8'
})
</script>

<template>
  <div class="shell-wrapper">
    <header class="bar">
      <div class="logo" @click="emit('navegar', esta_autenticado ? 'perfil' : 'login')">
        <i>⇄</i>
        <span>RutasVenezuela</span>
      </div>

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
            :style="{ color: color_texto_salir, borderColor: color_texto_salir }"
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

    <div class="shell-body">
      <aside class="sidebar">
        <div class="sidebar-head">Menú · {{ nombre_rol_mostrar }}</div>
        <nav class="nav-lateral">
          <button
            v-for="item in items_menu"
            :key="item.id"
            type="button"
            class="nav-item"
            :class="{ active: pestana_activa === item.id }"
            @click="emit('navegar', item.id)"
          >
            <span class="nav-dot" aria-hidden="true"></span>
            <span>{{ item.label }}</span>
          </button>
        </nav>
      </aside>

      <div class="pg shell-main">
        <div v-if="titulo_vista" style="margin-bottom: 24px;">
          <div v-if="ceja_texto" class="eb">{{ ceja_texto }}</div>
          <h2>{{ titulo_vista }}</h2>
          <p v-if="subtitulo_vista" class="sub">{{ subtitulo_vista }}</p>
        </div>

        <slot />
      </div>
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
.shell-body {
  display: flex;
  flex: 1;
  min-height: 0;
  background: #fafbfc;
}
.sidebar {
  width: 224px;
  flex-shrink: 0;
  background: #ffffff;
  border-right: 1px solid #e6dfd3;
  padding: 18px 12px;
}
.sidebar-head {
  font-size: 11px;
  font-weight: 800;
  text-transform: uppercase;
  letter-spacing: 0.06em;
  color: #7c6a58;
  padding: 0 12px 10px;
  margin-bottom: 8px;
  border-bottom: 1px solid #f1ebe0;
}
.nav-lateral {
  display: flex;
  flex-direction: column;
  gap: 4px;
}
.nav-item {
  width: 100%;
  display: flex;
  align-items: center;
  gap: 10px;
  text-align: left;
  background: transparent;
  border: 1px solid transparent;
  border-radius: 10px;
  padding: 9px 12px;
  font-size: 13.5px;
  font-weight: 600;
  color: #3d2c1e;
  cursor: pointer;
  transition: background 0.15s, color 0.15s, border-color 0.15s;
}
.nav-dot {
  width: 7px;
  height: 7px;
  border-radius: 999px;
  background: #cbd5e1;
  flex-shrink: 0;
  transition: background 0.15s, transform 0.15s;
}
.nav-item:hover {
  background: #f5efe6;
  color: #1f140b;
}
.nav-item:hover .nav-dot {
  background: var(--ac, #0b54b8);
}
.nav-item.active {
  background: var(--ac, #0b54b8);
  color: var(--on, #ffffff);
  box-shadow: 0 2px 8px rgba(11, 84, 184, 0.18);
}
.nav-item.active .nav-dot {
  background: var(--bd, #facc15);
  transform: scale(1.2);
}
.shell-main {
  flex: 1;
  min-width: 0;
  max-width: none;
  padding: 24px 28px 40px;
}
@media (max-width: 820px) {
  .shell-body {
    flex-direction: column;
  }
  .sidebar {
    width: 100%;
    border-right: none;
    border-bottom: 1px solid #e2e8f0;
  }
  .nav-lateral {
    flex-direction: row;
    flex-wrap: wrap;
  }
  .nav-item {
    width: auto;
  }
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
  background: #ffffff;
  border: 1.5px solid currentColor;
  font-size: 12px;
  font-weight: 700;
  padding: 6px 14px;
  border-radius: 999px;
  cursor: pointer;
  transition: background-color 0.15s ease, box-shadow 0.15s ease, transform 0.1s ease;
}
.btn-salir:hover {
  background: #f5f7fa;
  box-shadow: 0 2px 6px rgba(0, 0, 0, 0.14);
}
</style>
