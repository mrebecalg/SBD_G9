<script setup>
import { ref, computed } from 'vue'
import FrameShell from '../components/FrameShell.vue'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const modo_formulario_actual = ref('reg') // 'reg' o 'edit'
const rol_seleccionado_clave = ref('visitante')
const mensaje_estado_perfil = ref('')

const configuracion_roles_registro = {
  visitante: {
    nombre: 'Visitante',
    color: '#0B54B8',
    text: '#fff',
    pill: 'blue',
    roleKey: 'v',
    fields: [
      { label: 'Tipo de documento', type: 'select', options: ['Cédula', 'Pasaporte'], val: 'Cédula' },
      { label: 'Número de documento', type: 'text', val: 'V-24.890.123' },
      { label: 'Nombres', type: 'text', val: 'María' },
      { label: 'Apellidos', type: 'text', val: 'González' },
      { label: 'País de origen', type: 'select', options: ['Venezuela', 'Colombia', 'Brasil', 'España', 'Otro'], val: 'Venezuela' },
      { label: 'Idioma nativo', type: 'select', options: ['Español', 'Inglés', 'Portugués'], val: 'Español' },
      { label: 'Número de emergencia', type: 'text', val: '+58 412 987-6543' },
      { label: 'Grupo sanguíneo', type: 'select', options: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'], val: 'O+' },
      { label: 'Accesibilidad', type: 'select', options: ['Ninguna', 'Movilidad reducida', 'Visual', 'Auditiva'], val: 'Ninguna' }
    ]
  },
  guia: {
    nombre: 'Guía',
    color: '#C70D0E',
    text: '#fff',
    pill: 'red',
    roleKey: 'g',
    fields: [
      { label: 'N.º Registro Turístico Nacional', type: 'text', val: 'RTN-9842-VEN' },
      { label: 'Código de licencia de guía', type: 'text', val: 'LIC-TUR-2024-08' },
      { label: 'Nombres', type: 'text', val: 'Carlos' },
      { label: 'Apellidos', type: 'text', val: 'Mendoza' },
      { label: 'Acreditación oficial', type: 'text', val: 'Ministerio de Turismo de Venezuela' },
      { label: 'Años de trayectoria', type: 'text', val: '7' },
      { label: 'Especialidades temáticas', type: 'text', val: 'Ecoturismo, Senderismo, Historia' },
      { label: 'Idiomas dominados', type: 'text', val: 'Español, Inglés, Francés' },
      { label: 'Tarifa horaria (Bs.)', type: 'text', val: '25.00' },
      { label: 'Zona geográfica', type: 'select', options: ['Distrito Capital', 'Miranda', 'Mérida', 'Bolívar', 'Falcón'], val: 'Distrito Capital' }
    ]
  },
  comercio: {
    nombre: 'Comercio',
    color: '#F7AA2B',
    text: '#4A240A',
    pill: 'yel',
    roleKey: 'c',
    fields: [
      { label: 'RIF (jurídico)', type: 'text', val: 'J-31049281-0' },
      { label: 'Razón social', type: 'text', val: 'Cacao Ancestral Barlovento, C.A.' },
      { label: 'Categoría comercial', type: 'select', options: ['Gastronómico', 'Sanitario', 'Alquiler de equipos', 'Artesanía'], val: 'Gastronómico' },
      { label: 'Aforo (personas)', type: 'text', val: '45' },
      { label: 'N.º de permiso sanitario', type: 'text', val: 'PS-MINSALUD-48201' },
      { label: 'Cuenta bancaria institucional', type: 'text', val: '0102-0001-2900-1234-5678' },
      { label: 'Hora de apertura', type: 'text', val: '08:00' },
      { label: 'Hora de cierre', type: 'text', val: '18:00' }
    ]
  },
  institucion: {
    nombre: 'Institución',
    color: '#fff',
    text: '#0B54B8',
    pill: 'w',
    roleKey: 'i',
    fields: [
      { label: 'RIF institucional', type: 'text', val: 'G-20004921-5' },
      { label: 'Denominación oficial', type: 'text', val: 'Instituto de Patrimonio Cultural (IPC)' },
      { label: 'Nivel territorial', type: 'select', options: ['Nacional', 'Estadal', 'Municipal', 'Parroquial'], val: 'Nacional' },
      { label: 'Funcionario de enlace', type: 'text', val: 'Lic. Andrés Bello' },
      { label: 'Decreto de adscripción patrimonial', type: 'text', val: 'Gaceta Oficial N° 36.210 de 1997', fullWidth: true }
    ]
  }
}

const rol_configuracion_actual = computed(() => configuracion_roles_registro[rol_seleccionado_clave.value])
const es_modo_edicion = computed(() => modo_formulario_actual.value === 'edit')
const campo_contrasena_registro = ref('')
const campo_nueva_contrasena = ref('')

function guardar_perfil_boton() {
  mensaje_estado_perfil.value = es_modo_edicion.value ? '¡Perfil actualizado con éxito!' : '¡Cuenta creada con éxito! Bienvenido a RutasVenezuela.'
  setTimeout(() => {
    mensaje_estado_perfil.value = ''
    emit('navegar', 'explorar')
  }, 1200)
}
</script>

<template>
  <FrameShell
    :rol_nombre="es_modo_edicion ? 'Hola, usuario' : '¿Ya tienes cuenta? Iniciar sesión'"
    :rol_clave="rol_configuracion_actual.roleKey"
    :estilo_pildora="rol_configuracion_actual.pill"
    pestana_activa="perfil"
    :ceja_texto="es_modo_edicion ? `MI CUENTA · ${rol_configuracion_actual.nombre.toUpperCase()}` : 'ÚNETE A RUTASVENEZUELA'"
    :titulo_vista="es_modo_edicion ? 'Editar perfil' : `Crea tu cuenta de ${rol_configuracion_actual.nombre.toLowerCase()}`"
    :subtitulo_vista="es_modo_edicion ? 'Actualiza los datos de tu perfil.' : 'Un espacio para descubrir, conectar y ser parte del turismo venezolano.'"
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div
      class="c"
      :style="{ borderTop: `8px solid ${rol_configuracion_actual.color === '#fff' ? '#0B54B8' : rol_configuracion_actual.color}` }"
    >
      <!-- Botones para Alternar Modo -->
      <div class="row" style="margin-bottom: 16px;">
        <button
          class="act"
          style="padding: 8px 18px;"
          :style="!es_modo_edicion ? 'border-color: #0B54B8; color: #0B54B8; font-weight: 700;' : ''"
          @click="modo_formulario_actual = 'reg'"
        >
          Registro
        </button>
        <button
          class="act"
          style="padding: 8px 18px;"
          :style="es_modo_edicion ? 'border-color: #0B54B8; color: #0B54B8; font-weight: 700;' : ''"
          @click="modo_formulario_actual = 'edit'"
        >
          Editar perfil
        </button>
      </div>

      <!-- Selector de Rol al Registrarse -->
      <div v-if="!es_modo_edicion" style="margin-bottom: 20px;">
        <label>¿Cómo quieres formar parte?</label>
        <div class="g4" style="margin-top: 8px;">
          <button
            v-for="(cfg, key) in configuracion_roles_registro"
            :key="key"
            type="button"
            class="act"
            :style="key === rol_seleccionado_clave ? {
              background: cfg.color,
              color: cfg.text,
              borderColor: key === 'institucion' ? '#0B54B8' : cfg.color,
              boxShadow: '0 2px 8px rgba(0,0,0,0.1)'
            } : {}"
            @click="rol_seleccionado_clave = key"
          >
            {{ cfg.nombre }} {{ key === rol_seleccionado_clave ? '✓' : '' }}
          </button>
        </div>
      </div>

      <div v-if="mensaje_estado_perfil" class="ban">
        {{ mensaje_estado_perfil }}
      </div>

      <!-- Formulario Dinámico -->
      <form @submit.prevent="guardar_perfil_boton">
        <div class="f">
          <div v-if="es_modo_edicion">
            <label>Identificador</label>
            <input type="text" value="Dato no editable" readonly style="background: #f7f7f7;" />
          </div>
          <div v-else>
            <label>Contraseña *</label>
            <input
              v-model="campo_contrasena_registro"
              type="password"
              placeholder="Mínimo 8 caracteres, una mayúscula y un número"
              required
            />
          </div>

          <div v-if="es_modo_edicion">
            <label>Nueva contraseña</label>
            <input
              v-model="campo_nueva_contrasena"
              type="password"
              placeholder="Opcional"
            />
          </div>

          <!-- Campos Específicos del Rol Seleccionado -->
          <div
            v-for="(fld, idx) in rol_configuracion_actual.fields"
            :key="idx"
            :class="{ s2: fld.fullWidth || fld.label.startsWith('Decreto') }"
          >
            <label>{{ fld.label }} *</label>
            <select v-if="fld.type === 'select'" v-model="fld.val">
              <option v-for="opt in fld.options" :key="opt" :value="opt">{{ opt }}</option>
            </select>
            <input
              v-else
              v-model="fld.val"
              :type="fld.type"
              :placeholder="`Ingresa ${fld.label.toLowerCase()}`"
              required
            />
          </div>
        </div>

        <div class="row end">
          <button
            type="submit"
            class="btn"
            :style="{
              background: rol_configuracion_actual.color,
              color: rol_configuracion_actual.text,
              border: rol_configuracion_actual.color === '#fff' ? '2px solid #0B54B8' : 'none'
            }"
          >
            {{ es_modo_edicion ? 'Guardar cambios →' : 'Crear cuenta →' }}
          </button>
        </div>
      </form>
    </div>
  </FrameShell>
</template>
