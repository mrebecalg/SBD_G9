<script setup>
import { computed, reactive, ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import {
  registerComercio,
  registerGuia,
  registerInstitucion,
  registerVisitante,
} from '../services/api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
  usuario_autenticado: { type: Object, default: null },
})

const emit = defineEmits(['navegar', 'cerrar_sesion'])

const esta_autenticado = computed(() => Boolean(props.usuario_autenticado))
const perfil = computed(() => props.usuario_autenticado?.perfil || {})
const rol_usuario = computed(() => props.usuario_autenticado?.rol || '')

const saludo_usuario = computed(() => {
  const rol = rol_usuario.value
  let nombreMostrar = ''
  if (rol === 'visitante' || rol === 'guia') {
    nombreMostrar = perfil.value.nombre || ''
  } else if (rol === 'comercio') {
    nombreMostrar = perfil.value.razon_social || ''
  } else if (rol === 'institucion') {
    nombreMostrar = perfil.value.denominacion_oficial || ''
  }
  const fallback = props.usuario_autenticado?.id_usuario || ''
  return `Hola, ${nombreMostrar || fallback}`
})

const rol_seleccionado = ref('visitante')
const mostrar_contrasena = ref(false)
const enviando = ref(false)
const mensaje_exito = ref('')
const mensaje_error = ref('')

const estilos_roles = {
  visitante: { nombre: 'Visitante', color: '#0B54B8', text: '#fff', pill: 'blue', roleKey: 'v' },
  guia: { nombre: 'Guía', color: '#C70D0E', text: '#fff', pill: 'red', roleKey: 'g' },
  comercio: { nombre: 'Comercio', color: '#F7AA2B', text: '#4A240A', pill: 'yel', roleKey: 'c' },
  institucion: { nombre: 'Institución', color: '#fff', text: '#0B54B8', pill: 'w', roleKey: 'i' },
}

const rol_cfg = computed(() => estilos_roles[rol_seleccionado.value])

const form_visitante = reactive({
  documento_identidad: '',
  contrasena: '',
  nombre: '',
  segundo_nombre: '',
  apellido: '',
  segundo_apellido: '',
  pais_origen: 'Venezuela',
  idioma_origen: 'Español',
  telefono_emergencia: '',
  grupo_sanguineo: 'O+',
  accesibilidades_texto: '',
})

const form_guia = reactive({
  rtn: '',
  licencia: '',
  contrasena: '',
  nombre: '',
  apellido: '',
  acreditacion_oficial: '',
  anios_trayectoria: 1,
  tarifa_horaria: 20,
  zona_asignada: '',
  idiomas_texto: 'Español',
  especialidades_texto: '',
})

const form_comercio = reactive({
  rif: '',
  contrasena: '',
  razon_social: '',
  aforo: 20,
  categoria_comercial: 'Cafetería Patrimonial',
  permiso_sanitario: '',
  cuenta_bancaria: '',
  hora_apertura: '08:00',
  hora_cierre: '18:00',
})

const form_institucion = reactive({
  rif: '',
  contrasena: '',
  denominacion_oficial: '',
  nivel_territorial: 'nacional',
  funcionario_enlace: '',
  decreto_adscripcion: '',
})

function parsearLista(texto) {
  return texto
    .split(',')
    .map((item) => item.trim())
    .filter((item) => item.length > 0)
}

function seleccionarRol(clave) {
  rol_seleccionado.value = clave
  mensaje_error.value = ''
  mensaje_exito.value = ''
}

async function registrarCuenta() {
  mensaje_error.value = ''
  mensaje_exito.value = ''
  enviando.value = true

  try {
    let resp
    if (rol_seleccionado.value === 'visitante') {
      const acc = parsearLista(form_visitante.accesibilidades_texto)
      resp = await registerVisitante({
        documento_identidad: form_visitante.documento_identidad.trim(),
        contrasena: form_visitante.contrasena,
        nombre: form_visitante.nombre.trim(),
        segundo_nombre: form_visitante.segundo_nombre.trim() || null,
        apellido: form_visitante.apellido.trim(),
        segundo_apellido: form_visitante.segundo_apellido.trim() || null,
        pais_origen: form_visitante.pais_origen.trim(),
        idioma_origen: form_visitante.idioma_origen.trim(),
        telefono_emergencia: form_visitante.telefono_emergencia.trim(),
        grupo_sanguineo: form_visitante.grupo_sanguineo,
        accesibilidades: acc.length > 0 ? acc : null,
      })
    } else if (rol_seleccionado.value === 'guia') {
      resp = await registerGuia({
        rtn: form_guia.rtn.trim(),
        licencia: form_guia.licencia.trim(),
        contrasena: form_guia.contrasena,
        nombre: form_guia.nombre.trim(),
        apellido: form_guia.apellido.trim(),
        acreditacion_oficial: form_guia.acreditacion_oficial.trim(),
        anios_trayectoria: Number(form_guia.anios_trayectoria),
        tarifa_horaria: Number(form_guia.tarifa_horaria),
        zona_asignada: form_guia.zona_asignada.trim(),
        idiomas: parsearLista(form_guia.idiomas_texto),
        especialidades: parsearLista(form_guia.especialidades_texto),
      })
    } else if (rol_seleccionado.value === 'comercio') {
      resp = await registerComercio({
        rif: form_comercio.rif.trim(),
        contrasena: form_comercio.contrasena,
        razon_social: form_comercio.razon_social.trim(),
        aforo: Number(form_comercio.aforo),
        categoria_comercial: form_comercio.categoria_comercial.trim(),
        permiso_sanitario: form_comercio.permiso_sanitario.trim(),
        cuenta_bancaria: form_comercio.cuenta_bancaria.trim(),
        hora_apertura: form_comercio.hora_apertura,
        hora_cierre: form_comercio.hora_cierre,
      })
    } else {
      resp = await registerInstitucion({
        rif: form_institucion.rif.trim(),
        contrasena: form_institucion.contrasena,
        denominacion_oficial: form_institucion.denominacion_oficial.trim(),
        nivel_territorial: form_institucion.nivel_territorial,
        funcionario_enlace: form_institucion.funcionario_enlace.trim(),
        decreto_adscripcion: form_institucion.decreto_adscripcion.trim(),
      })
    }

    mensaje_exito.value = `${resp.mensaje} Tu identificador de acceso es: ${resp.id_usuario}. Ya puedes iniciar sesión.`
  } catch (err) {
    mensaje_error.value = err.message || 'No se pudo completar el registro.'
  } finally {
    enviando.value = false
  }
}
</script>

<template>
  <FrameShell
    :rol_nombre="esta_autenticado ? rol_actual : 'Registro'"
    :rol_clave="esta_autenticado ? clave_rol_actual : rol_cfg.roleKey"
    :pestana_activa="esta_autenticado ? 'perfil' : 'registro'"
    :ceja_texto="esta_autenticado ? `MI PERFIL · ${rol_actual.toUpperCase()}` : 'ÚNETE A RUTASVENEZUELA'"
    :titulo_vista="esta_autenticado ? saludo_usuario : `Crea tu cuenta de ${rol_cfg.nombre.toLowerCase()}`"
    :subtitulo_vista="
      esta_autenticado
        ? ''
        : 'Selecciona tu tipo de actor y completa tus datos para registrarte.'
    "
    @navegar="(destino) => emit('navegar', destino)"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <!-- MODO AUTENTICADO: PERFIL REAL DE GET /api/auth/me -->
    <div v-if="esta_autenticado" class="c" style="padding: 28px;">
      <div class="row" style="justify-content: space-between; align-items: center; margin-bottom: 20px;">
        <div>
          <div class="eb">CUENTA VERIFICADA</div>
          <h3 style="margin: 4px 0 0; font-size: 22px;">{{ usuario_autenticado.id_usuario }}</h3>
        </div>
        <span class="pill" :class="estilos_roles[rol_usuario]?.pill || 'blue'">
          {{ rol_actual }}
        </span>
      </div>

      <!-- Perfil Visitante -->
      <div v-if="rol_usuario === 'visitante'" class="f">
        <div>
          <label>Documento de identidad</label>
          <input type="text" :value="perfil.documento_identidad" readonly />
        </div>
        <div>
          <label>Nombre completo</label>
          <input
            type="text"
            :value="[perfil.nombre, perfil.segundo_nombre, perfil.apellido, perfil.segundo_apellido].filter(Boolean).join(' ')"
            readonly
          />
        </div>
        <div>
          <label>País de origen</label>
          <input type="text" :value="perfil.pais_origen" readonly />
        </div>
        <div>
          <label>Idioma de origen</label>
          <input type="text" :value="perfil.idioma_origen" readonly />
        </div>
        <div>
          <label>Teléfono de emergencia</label>
          <input type="text" :value="perfil.telefono_emergencia" readonly />
        </div>
        <div>
          <label>Grupo sanguíneo</label>
          <input type="text" :value="perfil.grupo_sanguineo" readonly />
        </div>
        <div class="s2">
          <label>Accesibilidades registradas</label>
          <div v-if="perfil.accesibilidades && perfil.accesibilidades.length" class="chips_lista">
            <span v-for="acc in perfil.accesibilidades" :key="acc" class="chip_item">
              {{ acc }}
            </span>
          </div>
          <p v-else class="texto_vacio">Sin necesidades de accesibilidad registradas.</p>
        </div>
      </div>

      <!-- Perfil Guía -->
      <div v-else-if="rol_usuario === 'guia'" class="f">
        <div>
          <label>Nombre</label>
          <input type="text" :value="perfil.nombre" readonly />
        </div>
        <div>
          <label>Apellido</label>
          <input type="text" :value="perfil.apellido" readonly />
        </div>
        <div>
          <label>RTN</label>
          <input type="text" :value="perfil.rtn" readonly />
        </div>
        <div>
          <label>Licencia</label>
          <input type="text" :value="perfil.licencia" readonly />
        </div>
        <div>
          <label>Acreditación oficial</label>
          <input type="text" :value="perfil.acreditacion_oficial" readonly />
        </div>
        <div>
          <label>Zona asignada</label>
          <input type="text" :value="perfil.zona_asignada" readonly />
        </div>
        <div>
          <label>Años de trayectoria</label>
          <input type="text" :value="perfil.anios_trayectoria" readonly />
        </div>
        <div>
          <label>Tarifa horaria</label>
          <input type="text" :value="`$ ${Number(perfil.tarifa_horaria || 0).toFixed(2)}`" readonly />
        </div>
        <div>
          <label>Idiomas dominados</label>
          <div class="chips_lista">
            <span v-for="idi in perfil.idiomas || []" :key="idi" class="chip_item">
              {{ idi }}
            </span>
          </div>
        </div>
        <div>
          <label>Especialidades temáticas</label>
          <div class="chips_lista">
            <span v-for="esp in perfil.especialidades || []" :key="esp" class="chip_item">
              {{ esp }}
            </span>
          </div>
        </div>
      </div>

      <!-- Perfil Comercio -->
      <div v-else-if="rol_usuario === 'comercio'" class="f">
        <div>
          <label>RIF</label>
          <input type="text" :value="perfil.rif" readonly />
        </div>
        <div>
          <label>Razón social</label>
          <input type="text" :value="perfil.razon_social" readonly />
        </div>
        <div>
          <label>Categoría comercial</label>
          <input type="text" :value="perfil.categoria_comercial" readonly />
        </div>
        <div>
          <label>Aforo máximo</label>
          <input type="text" :value="`${perfil.aforo} personas`" readonly />
        </div>
        <div>
          <label>Permiso sanitario</label>
          <input type="text" :value="perfil.permiso_sanitario" readonly />
        </div>
        <div>
          <label>Cuenta bancaria</label>
          <input type="text" :value="perfil.cuenta_bancaria" readonly />
        </div>
        <div>
          <label>Hora de apertura</label>
          <input type="text" :value="perfil.hora_apertura" readonly />
        </div>
        <div>
          <label>Hora de cierre</label>
          <input type="text" :value="perfil.hora_cierre" readonly />
        </div>
      </div>

      <!-- Perfil Institución -->
      <div v-else-if="rol_usuario === 'institucion'" class="f">
        <div>
          <label>RIF institucional</label>
          <input type="text" :value="perfil.rif" readonly />
        </div>
        <div>
          <label>Nivel territorial</label>
          <input type="text" :value="perfil.nivel_territorial" readonly />
        </div>
        <div class="s2">
          <label>Denominación oficial</label>
          <input type="text" :value="perfil.denominacion_oficial" readonly />
        </div>
        <div>
          <label>Funcionario de enlace</label>
          <input type="text" :value="perfil.funcionario_enlace" readonly />
        </div>
        <div>
          <label>Decreto de adscripción</label>
          <input type="text" :value="perfil.decreto_adscripcion" readonly />
        </div>
      </div>
    </div>

    <!-- MODO NO AUTENTICADO: REGISTRO REAL DE 4 ACTORES -->
    <div
      v-else
      class="c"
      :style="{ borderTop: `8px solid ${rol_cfg.color === '#fff' ? '#0B54B8' : rol_cfg.color}` }"
    >
      <div style="margin-bottom: 20px;">
        <label>¿Cómo quieres registrarte?</label>
        <div class="g4" style="margin-top: 8px;">
          <button
            v-for="(cfg, key) in estilos_roles"
            :key="key"
            type="button"
            class="act"
            :style="
              key === rol_seleccionado
                ? {
                    background: cfg.color,
                    color: cfg.text,
                    borderColor: key === 'institucion' ? '#0B54B8' : cfg.color,
                    boxShadow: '0 2px 8px rgba(0,0,0,0.1)',
                  }
                : {}
            "
            @click="seleccionarRol(key)"
          >
            {{ cfg.nombre }} {{ key === rol_seleccionado ? '✓' : '' }}
          </button>
        </div>
      </div>

      <div v-if="mensaje_error" class="alerta_error">
        {{ mensaje_error }}
      </div>

      <div v-if="mensaje_exito" class="ban" style="margin-bottom: 16px;">
        {{ mensaje_exito }}
        <div style="margin-top: 10px;">
          <button type="button" class="btn r" @click="emit('navegar', 'login')">
            Ir a Iniciar sesión →
          </button>
        </div>
      </div>

      <form @submit.prevent="registrarCuenta">
        <!-- FORM VISITANTE -->
        <div v-if="rol_seleccionado === 'visitante'" class="f">
          <div>
            <label>Documento de identidad *</label>
            <input v-model="form_visitante.documento_identidad" type="text" placeholder="Ej. V-29123456 o P-ESP123456" required />
          </div>
          <div>
            <label>Contraseña * (mín. 6 caracteres)</label>
            <div class="campo-password">
              <input v-model="form_visitante.contrasena" :type="mostrar_contrasena ? 'text' : 'password'" minlength="6" required />
              <button
                type="button"
                class="btn-ojo"
                :aria-label="mostrar_contrasena ? 'Ocultar contraseña' : 'Mostrar contraseña'"
                @click="mostrar_contrasena = !mostrar_contrasena"
              >
                <svg v-if="mostrar_contrasena" viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                  <path d="M17.94 17.94A10.94 10.94 0 0 1 12 20C7 20 2.73 16.89 1 12c.73-2.06 2.02-3.85 3.69-5.17" />
                  <path d="M9.9 4.24A10.94 10.94 0 0 1 12 4c5 0 9.27 3.11 11 8a11.05 11.05 0 0 1-2.16 3.19" />
                  <path d="M14.12 14.12a3 3 0 1 1-4.24-4.24" />
                  <line x1="1" y1="1" x2="23" y2="23" />
                </svg>
                <svg v-else viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                  <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z" />
                  <circle cx="12" cy="12" r="3" />
                </svg>
              </button>
            </div>
          </div>
          <div>
            <label>Primer nombre *</label>
            <input v-model="form_visitante.nombre" type="text" required />
          </div>
          <div>
            <label>Segundo nombre (opcional)</label>
            <input v-model="form_visitante.segundo_nombre" type="text" />
          </div>
          <div>
            <label>Primer apellido *</label>
            <input v-model="form_visitante.apellido" type="text" required />
          </div>
          <div>
            <label>Segundo apellido (opcional)</label>
            <input v-model="form_visitante.segundo_apellido" type="text" />
          </div>
          <div>
            <label>País de origen *</label>
            <input v-model="form_visitante.pais_origen" type="text" required />
          </div>
          <div>
            <label>Idioma de origen *</label>
            <input v-model="form_visitante.idioma_origen" type="text" required />
          </div>
          <div>
            <label>Teléfono de emergencia *</label>
            <input v-model="form_visitante.telefono_emergencia" type="text" placeholder="+58-414-1234567" required />
          </div>
          <div>
            <label>Grupo sanguíneo *</label>
            <select v-model="form_visitante.grupo_sanguineo" required>
              <option v-for="gs in ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']" :key="gs" :value="gs">{{ gs }}</option>
            </select>
          </div>
          <div class="s2">
            <label>Accesibilidades (opcional, separadas por coma)</label>
            <input v-model="form_visitante.accesibilidades_texto" type="text" placeholder="Ej. Silla de ruedas, Audioguía / Baja visión" />
          </div>
        </div>

        <!-- FORM GUÍA -->
        <div v-else-if="rol_seleccionado === 'guia'" class="f">
          <div>
            <label>Nombre *</label>
            <input v-model="form_guia.nombre" type="text" placeholder="Ej. Rafael" required />
          </div>
          <div>
            <label>Apellido *</label>
            <input v-model="form_guia.apellido" type="text" placeholder="Ej. Contreras" required />
          </div>
          <div>
            <label>RTN *</label>
            <input v-model="form_guia.rtn" type="text" placeholder="Ej. RTN-3001" required />
          </div>
          <div>
            <label>Licencia *</label>
            <input v-model="form_guia.licencia" type="text" placeholder="Ej. LIC-31" required />
          </div>
          <div>
            <label>Contraseña * (mín. 6 caracteres)</label>
            <div class="campo-password">
              <input v-model="form_guia.contrasena" :type="mostrar_contrasena ? 'text' : 'password'" minlength="6" required />
              <button
                type="button"
                class="btn-ojo"
                :aria-label="mostrar_contrasena ? 'Ocultar contraseña' : 'Mostrar contraseña'"
                @click="mostrar_contrasena = !mostrar_contrasena"
              >
                <svg v-if="mostrar_contrasena" viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                  <path d="M17.94 17.94A10.94 10.94 0 0 1 12 20C7 20 2.73 16.89 1 12c.73-2.06 2.02-3.85 3.69-5.17" />
                  <path d="M9.9 4.24A10.94 10.94 0 0 1 12 4c5 0 9.27 3.11 11 8a11.05 11.05 0 0 1-2.16 3.19" />
                  <path d="M14.12 14.12a3 3 0 1 1-4.24-4.24" />
                  <line x1="1" y1="1" x2="23" y2="23" />
                </svg>
                <svg v-else viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                  <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z" />
                  <circle cx="12" cy="12" r="3" />
                </svg>
              </button>
            </div>
          </div>
          <div>
            <label>Acreditación oficial *</label>
            <input v-model="form_guia.acreditacion_oficial" type="text" placeholder="Ej. MINTUR-ACRED-2026-001" required />
          </div>
          <div>
            <label>Años de trayectoria *</label>
            <input v-model="form_guia.anios_trayectoria" type="number" min="0" required />
          </div>
          <div>
            <label>Tarifa horaria ($) *</label>
            <input v-model="form_guia.tarifa_horaria" type="number" min="0" step="0.01" required />
          </div>
          <div class="s2">
            <label>Zona asignada *</label>
            <input v-model="form_guia.zona_asignada" type="text" placeholder="Ej. Casco Histórico de Caracas" required />
          </div>
          <div>
            <label>Idiomas * (separados por coma)</label>
            <input v-model="form_guia.idiomas_texto" type="text" placeholder="Español, Inglés" required />
          </div>
          <div>
            <label>Especialidades * (separadas por coma)</label>
            <input v-model="form_guia.especialidades_texto" type="text" placeholder="Patrimonio Colonial, Ecoturismo" required />
          </div>
        </div>

        <!-- FORM COMERCIO -->
        <div v-else-if="rol_seleccionado === 'comercio'" class="f">
          <div>
            <label>RIF jurídico * (J-12345678-9)</label>
            <input v-model="form_comercio.rif" type="text" placeholder="J-30123456-7" required />
          </div>
          <div>
            <label>Contraseña * (mín. 6 caracteres)</label>
            <div class="campo-password">
              <input v-model="form_comercio.contrasena" :type="mostrar_contrasena ? 'text' : 'password'" minlength="6" required />
              <button
                type="button"
                class="btn-ojo"
                :aria-label="mostrar_contrasena ? 'Ocultar contraseña' : 'Mostrar contraseña'"
                @click="mostrar_contrasena = !mostrar_contrasena"
              >
                <svg v-if="mostrar_contrasena" viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                  <path d="M17.94 17.94A10.94 10.94 0 0 1 12 20C7 20 2.73 16.89 1 12c.73-2.06 2.02-3.85 3.69-5.17" />
                  <path d="M9.9 4.24A10.94 10.94 0 0 1 12 4c5 0 9.27 3.11 11 8a11.05 11.05 0 0 1-2.16 3.19" />
                  <path d="M14.12 14.12a3 3 0 1 1-4.24-4.24" />
                  <line x1="1" y1="1" x2="23" y2="23" />
                </svg>
                <svg v-else viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                  <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z" />
                  <circle cx="12" cy="12" r="3" />
                </svg>
              </button>
            </div>
          </div>
          <div class="s2">
            <label>Razón social *</label>
            <input v-model="form_comercio.razon_social" type="text" required />
          </div>
          <div>
            <label>Categoría comercial *</label>
            <input v-model="form_comercio.categoria_comercial" type="text" required />
          </div>
          <div>
            <label>Aforo máximo *</label>
            <input v-model="form_comercio.aforo" type="number" min="1" required />
          </div>
          <div>
            <label>Permiso sanitario *</label>
            <input v-model="form_comercio.permiso_sanitario" type="text" required />
          </div>
          <div>
            <label>Cuenta bancaria *</label>
            <input v-model="form_comercio.cuenta_bancaria" type="text" required />
          </div>
          <div>
            <label>Hora de apertura *</label>
            <input v-model="form_comercio.hora_apertura" type="time" required />
          </div>
          <div>
            <label>Hora de cierre *</label>
            <input v-model="form_comercio.hora_cierre" type="time" required />
          </div>
        </div>

        <!-- FORM INSTITUCIÓN -->
        <div v-else class="f">
          <div>
            <label>RIF institucional *</label>
            <input v-model="form_institucion.rif" type="text" placeholder="G-20001234-9" required />
          </div>
          <div>
            <label>Contraseña * (mín. 6 caracteres)</label>
            <div class="campo-password">
              <input v-model="form_institucion.contrasena" :type="mostrar_contrasena ? 'text' : 'password'" minlength="6" required />
              <button
                type="button"
                class="btn-ojo"
                :aria-label="mostrar_contrasena ? 'Ocultar contraseña' : 'Mostrar contraseña'"
                @click="mostrar_contrasena = !mostrar_contrasena"
              >
                <svg v-if="mostrar_contrasena" viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                  <path d="M17.94 17.94A10.94 10.94 0 0 1 12 20C7 20 2.73 16.89 1 12c.73-2.06 2.02-3.85 3.69-5.17" />
                  <path d="M9.9 4.24A10.94 10.94 0 0 1 12 4c5 0 9.27 3.11 11 8a11.05 11.05 0 0 1-2.16 3.19" />
                  <path d="M14.12 14.12a3 3 0 1 1-4.24-4.24" />
                  <line x1="1" y1="1" x2="23" y2="23" />
                </svg>
                <svg v-else viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                  <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z" />
                  <circle cx="12" cy="12" r="3" />
                </svg>
              </button>
            </div>
          </div>
          <div class="s2">
            <label>Denominación oficial *</label>
            <input v-model="form_institucion.denominacion_oficial" type="text" required />
          </div>
          <div>
            <label>Nivel territorial *</label>
            <select v-model="form_institucion.nivel_territorial" required>
              <option value="nacional">Nacional</option>
              <option value="estadal">Estadal</option>
              <option value="municipal">Municipal</option>
            </select>
          </div>
          <div>
            <label>Funcionario de enlace *</label>
            <input v-model="form_institucion.funcionario_enlace" type="text" required />
          </div>
          <div class="s2">
            <label>Decreto de adscripción *</label>
            <input v-model="form_institucion.decreto_adscripcion" type="text" required />
          </div>
        </div>

        <div class="row end" style="margin-top: 18px; gap: 12px;">
          <button type="button" class="act" @click="emit('navegar', 'login')">
            Volver al Login
          </button>
          <button
            type="submit"
            class="btn"
            :disabled="enviando"
            :style="{
              background: rol_cfg.color,
              color: rol_cfg.text,
              border: rol_cfg.color === '#fff' ? '2px solid #0B54B8' : 'none',
            }"
          >
            {{ enviando ? 'Registrando...' : `Crear cuenta de ${rol_cfg.nombre.toLowerCase()} →` }}
          </button>
        </div>
      </form>
    </div>
  </FrameShell>
</template>

<style scoped>
.alerta_error {
  background: #fdecec;
  border: 1px solid #f5b5b5;
  color: #9e1c1c;
  padding: 10px 14px;
  border-radius: 8px;
  font-size: 13px;
  font-weight: 600;
  margin-bottom: 14px;
}
.chips_lista {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-top: 6px;
}
.chip_item {
  background: #eef4ff;
  color: #0B54B8;
  border: 1px solid #c9ddff;
  border-radius: 999px;
  padding: 4px 12px;
  font-size: 12px;
  font-weight: 600;
}
.texto_vacio {
  margin: 6px 0 0;
  font-size: 13px;
  color: #8a6a52;
}
.campo-password {
  position: relative;
  display: flex;
  align-items: center;
}
.campo-password input {
  width: 100%;
  padding-right: 42px;
}
.btn-ojo {
  position: absolute;
  right: 10px;
  background: transparent;
  border: none;
  padding: 4px;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  color: #6b4e3d;
  cursor: pointer;
}
.btn-ojo:hover {
  color: #4A240A;
}
</style>
