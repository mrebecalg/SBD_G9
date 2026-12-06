<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue'
import FrameShell from '../components/FrameShell.vue'
import {
  getMisInsignias,
  getZonas,
  registerComercio,
  registerGuia,
  registerInstitucion,
  registerVisitante,
  updateMe,
} from '../services/api.js'

const props = defineProps({
  rol_actual: { type: String, default: 'Visitante' },
  clave_rol_actual: { type: String, default: 'v' },
  usuario_autenticado: { type: Object, default: null },
})

const emit = defineEmits(['navegar', 'cerrar_sesion', 'perfil_actualizado'])

const esta_autenticado = computed(() => Boolean(props.usuario_autenticado))
const perfil = computed(() => props.usuario_autenticado?.perfil || {})
const rol_usuario = computed(() => props.usuario_autenticado?.rol || '')

const zonas_disponibles = ref([])
const MSG_CONTRASENA_SEGURA =
  'La contraseña debe tener al menos 6 caracteres e incluir al menos un carácter especial.'

function esContrasenaValida(clave) {
  return typeof clave === 'string' && clave.length >= 6 && /[^A-Za-z0-9\s]/.test(clave)
}

async function cargarZonas() {
  try {
    const resp = await getZonas()
    zonas_disponibles.value = resp.zonas || []
    if (zonas_disponibles.value.length > 0 && !form_guia.zona_asignada) {
      form_guia.zona_asignada = zonas_disponibles.value[0]
    }
  } catch {
    zonas_disponibles.value = []
  }
}

const insignias_data = ref(null)
const cargando_insignias = ref(false)
const error_insignias = ref('')

const ICONOS_INSIGNIAS = {
  PRIMER_PASO: '🧭',
  RUTA_DOMINADA: '🥾',
  VOZ_VERIFICADA: '✍️',
  CRONISTA_PATRIMONIAL: '📜',
  GUARDIA_RECORRIDO: '🛡️',
  VIAJERO_MULTIRREGIONAL: '🗺️',
}

async function cargarInsignias() {
  if (!esta_autenticado.value || rol_usuario.value !== 'visitante') {
    insignias_data.value = null
    return
  }
  cargando_insignias.value = true
  error_insignias.value = ''
  try {
    insignias_data.value = await getMisInsignias()
  } catch (err) {
    error_insignias.value = err.message || 'No se pudieron cargar tus insignias.'
  } finally {
    cargando_insignias.value = false
  }
}

onMounted(() => {
  cargarZonas()
  cargarInsignias()
})

watch(
  () => [esta_autenticado.value, rol_usuario.value, props.usuario_autenticado?.id_usuario],
  () => {
    cargarInsignias()
  }
)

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

// Estado de edicion de perfil (modo autenticado)
const editando = ref(false)
const guardando_perfil = ref(false)
const mostrar_nueva_contrasena = ref(false)
const mensaje_perfil_ok = ref('')
const mensaje_perfil_err = ref('')

const form_edit = reactive({
  nueva_contrasena: '',
  // visitante / guia
  nombre: '',
  segundo_nombre: '',
  apellido: '',
  segundo_apellido: '',
  pais_origen: '',
  idioma_origen: '',
  telefono_emergencia: '',
  grupo_sanguineo: 'O+',
  accesibilidades_texto: '',
  // guia
  acreditacion_oficial: '',
  anios_trayectoria: 0,
  tarifa_horaria: 0,
  zona_asignada: '',
  idiomas_texto: '',
  especialidades_texto: '',
  // comercio
  razon_social: '',
  aforo: 1,
  categoria_comercial: '',
  permiso_sanitario: '',
  cuenta_bancaria: '',
  hora_apertura: '08:00',
  hora_cierre: '18:00',
  // institucion
  denominacion_oficial: '',
  nivel_territorial: 'nacional',
  funcionario_enlace: '',
  decreto_adscripcion: '',
})

function iniciarEdicion() {
  mensaje_perfil_ok.value = ''
  mensaje_perfil_err.value = ''
  mostrar_nueva_contrasena.value = false
  form_edit.nueva_contrasena = ''

  const p = perfil.value
  if (rol_usuario.value === 'visitante') {
    form_edit.nombre = p.nombre || ''
    form_edit.segundo_nombre = p.segundo_nombre || ''
    form_edit.apellido = p.apellido || ''
    form_edit.segundo_apellido = p.segundo_apellido || ''
    form_edit.pais_origen = p.pais_origen || ''
    form_edit.idioma_origen = p.idioma_origen || ''
    form_edit.telefono_emergencia = p.telefono_emergencia || ''
    form_edit.grupo_sanguineo = p.grupo_sanguineo || 'O+'
    form_edit.accesibilidades_texto = Array.isArray(p.accesibilidades) ? p.accesibilidades.join(', ') : ''
  } else if (rol_usuario.value === 'guia') {
    form_edit.nombre = p.nombre || ''
    form_edit.apellido = p.apellido || ''
    form_edit.acreditacion_oficial = p.acreditacion_oficial || ''
    form_edit.anios_trayectoria = Number(p.anios_trayectoria ?? 0)
    form_edit.tarifa_horaria = Number(p.tarifa_horaria ?? 0)
    form_edit.zona_asignada = p.zona_asignada || ''
    form_edit.idiomas_texto = Array.isArray(p.idiomas) ? p.idiomas.join(', ') : ''
    form_edit.especialidades_texto = Array.isArray(p.especialidades) ? p.especialidades.join(', ') : ''
  } else if (rol_usuario.value === 'comercio') {
    form_edit.razon_social = p.razon_social || ''
    form_edit.aforo = Number(p.aforo ?? 1)
    form_edit.categoria_comercial = p.categoria_comercial || ''
    form_edit.permiso_sanitario = p.permiso_sanitario || ''
    form_edit.cuenta_bancaria = p.cuenta_bancaria || ''
    form_edit.hora_apertura = (p.hora_apertura || '08:00').slice(0, 5)
    form_edit.hora_cierre = (p.hora_cierre || '18:00').slice(0, 5)
  } else if (rol_usuario.value === 'institucion') {
    form_edit.denominacion_oficial = p.denominacion_oficial || ''
    form_edit.nivel_territorial = p.nivel_territorial || 'nacional'
    form_edit.funcionario_enlace = p.funcionario_enlace || ''
    form_edit.decreto_adscripcion = p.decreto_adscripcion || ''
  }

  editando.value = true
}

function cancelarEdicion() {
  editando.value = false
  mensaje_perfil_err.value = ''
  form_edit.nueva_contrasena = ''
}

async function guardarEdicionPerfil() {
  mensaje_perfil_ok.value = ''
  mensaje_perfil_err.value = ''

  if (form_edit.nueva_contrasena.trim() !== '' && !esContrasenaValida(form_edit.nueva_contrasena)) {
    mensaje_perfil_err.value = MSG_CONTRASENA_SEGURA
    return
  }

  guardando_perfil.value = true

  try {
    const payload = {}
    if (form_edit.nueva_contrasena.trim() !== '') {
      payload.nueva_contrasena = form_edit.nueva_contrasena
    }

    if (rol_usuario.value === 'visitante') {
      payload.nombre = form_edit.nombre.trim()
      payload.segundo_nombre = form_edit.segundo_nombre.trim() || null
      payload.apellido = form_edit.apellido.trim()
      payload.segundo_apellido = form_edit.segundo_apellido.trim() || null
      payload.pais_origen = form_edit.pais_origen.trim()
      payload.idioma_origen = form_edit.idioma_origen.trim()
      payload.telefono_emergencia = form_edit.telefono_emergencia.trim()
      payload.grupo_sanguineo = form_edit.grupo_sanguineo
      payload.accesibilidades = parsearLista(form_edit.accesibilidades_texto)
    } else if (rol_usuario.value === 'guia') {
      payload.nombre = form_edit.nombre.trim()
      payload.apellido = form_edit.apellido.trim()
      payload.acreditacion_oficial = form_edit.acreditacion_oficial.trim()
      payload.anios_trayectoria = Number(form_edit.anios_trayectoria)
      payload.tarifa_horaria = Number(form_edit.tarifa_horaria)
      payload.zona_asignada = form_edit.zona_asignada.trim()
      payload.idiomas = parsearLista(form_edit.idiomas_texto)
      payload.especialidades = parsearLista(form_edit.especialidades_texto)
    } else if (rol_usuario.value === 'comercio') {
      payload.razon_social = form_edit.razon_social.trim()
      payload.aforo = Number(form_edit.aforo)
      payload.categoria_comercial = form_edit.categoria_comercial.trim()
      payload.permiso_sanitario = form_edit.permiso_sanitario.trim()
      payload.cuenta_bancaria = form_edit.cuenta_bancaria.trim()
      payload.hora_apertura = form_edit.hora_apertura
      payload.hora_cierre = form_edit.hora_cierre
    } else if (rol_usuario.value === 'institucion') {
      payload.denominacion_oficial = form_edit.denominacion_oficial.trim()
      payload.nivel_territorial = form_edit.nivel_territorial
      payload.funcionario_enlace = form_edit.funcionario_enlace.trim()
      payload.decreto_adscripcion = form_edit.decreto_adscripcion.trim()
    }

    const actualizado = await updateMe(payload)
    emit('perfil_actualizado', actualizado)
    editando.value = false
    form_edit.nueva_contrasena = ''
    mensaje_perfil_ok.value = 'Perfil actualizado correctamente.'
  } catch (err) {
    mensaje_perfil_err.value = err.message || 'No se pudieron guardar los cambios.'
  } finally {
    guardando_perfil.value = false
  }
}

// Estado de registro (modo no autenticado)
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

  const claveActiva =
    rol_seleccionado.value === 'visitante'
      ? form_visitante.contrasena
      : rol_seleccionado.value === 'guia'
        ? form_guia.contrasena
        : rol_seleccionado.value === 'comercio'
          ? form_comercio.contrasena
          : form_institucion.contrasena

  if (!esContrasenaValida(claveActiva)) {
    mensaje_error.value = MSG_CONTRASENA_SEGURA
    return
  }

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
    <!-- MODO AUTENTICADO: VER Y EDITAR PERFIL REAL -->
    <div v-if="esta_autenticado" class="c" style="padding: 28px;">
      <div class="row" style="justify-content: space-between; align-items: center; margin-bottom: 20px; flex-wrap: wrap; gap: 12px;">
        <div>
          <div class="eb">CUENTA VERIFICADA</div>
          <h3 style="margin: 4px 0 0; font-size: 22px;">{{ usuario_autenticado.id_usuario }}</h3>
        </div>
        <div class="row" style="gap: 10px; align-items: center;">
          <span class="pill" :class="estilos_roles[rol_usuario]?.pill || 'blue'">
            {{ rol_actual }}
          </span>
          <button v-if="!editando" type="button" class="act" @click="iniciarEdicion">
            Editar perfil
          </button>
        </div>
      </div>

      <div v-if="mensaje_perfil_ok" class="ban" style="margin-bottom: 16px;">
        {{ mensaje_perfil_ok }}
      </div>
      <div v-if="mensaje_perfil_err" class="alerta_error">
        {{ mensaje_perfil_err }}
      </div>

      <!-- MODO SOLO LECTURA -->
      <template v-if="!editando">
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
      </template>

      <!-- MODO EDICIÓN -->
      <form v-else @submit.prevent="guardarEdicionPerfil">
        <!-- Editar Visitante -->
        <div v-if="rol_usuario === 'visitante'" class="f">
          <div>
            <label>Documento de identidad (no editable)</label>
            <input type="text" :value="perfil.documento_identidad" readonly style="background: #f7f7f7;" />
          </div>
          <div>
            <label>Nueva contraseña (opcional)</label>
            <div class="campo-password">
              <input
                v-model="form_edit.nueva_contrasena"
                :type="mostrar_nueva_contrasena ? 'text' : 'password'"
                placeholder="Déjalo vacío para mantener tu clave actual"
              />
              <button
                type="button"
                class="btn-ojo"
                :aria-label="mostrar_nueva_contrasena ? 'Ocultar contraseña' : 'Mostrar contraseña'"
                @click="mostrar_nueva_contrasena = !mostrar_nueva_contrasena"
              >
                <svg v-if="mostrar_nueva_contrasena" viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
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
            <p class="ayuda-campo">Mínimo 6 caracteres y 1 carácter especial.</p>
          </div>
          <div>
            <label>Primer nombre *</label>
            <input v-model="form_edit.nombre" type="text" required />
          </div>
          <div>
            <label>Segundo nombre</label>
            <input v-model="form_edit.segundo_nombre" type="text" />
          </div>
          <div>
            <label>Primer apellido *</label>
            <input v-model="form_edit.apellido" type="text" required />
          </div>
          <div>
            <label>Segundo apellido</label>
            <input v-model="form_edit.segundo_apellido" type="text" />
          </div>
          <div>
            <label>País de origen *</label>
            <input v-model="form_edit.pais_origen" type="text" required />
          </div>
          <div>
            <label>Idioma de origen *</label>
            <input v-model="form_edit.idioma_origen" type="text" required />
          </div>
          <div>
            <label>Teléfono de emergencia *</label>
            <input v-model="form_edit.telefono_emergencia" type="text" required />
          </div>
          <div>
            <label>Grupo sanguíneo *</label>
            <select v-model="form_edit.grupo_sanguineo" required>
              <option v-for="gs in ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']" :key="gs" :value="gs">{{ gs }}</option>
            </select>
          </div>
          <div class="s2">
            <label>Accesibilidades (separadas por coma)</label>
            <input v-model="form_edit.accesibilidades_texto" type="text" placeholder="Ej. Silla de ruedas, Audioguía / Baja visión" />
          </div>
        </div>

        <!-- Editar Guía -->
        <div v-else-if="rol_usuario === 'guia'" class="f">
          <div>
            <label>RTN / Licencia (no editables)</label>
            <input type="text" :value="`${perfil.rtn} · ${perfil.licencia}`" readonly style="background: #f7f7f7;" />
          </div>
          <div>
            <label>Nueva contraseña (opcional)</label>
            <div class="campo-password">
              <input
                v-model="form_edit.nueva_contrasena"
                :type="mostrar_nueva_contrasena ? 'text' : 'password'"
                placeholder="Déjalo vacío para mantener tu clave actual"
              />
              <button
                type="button"
                class="btn-ojo"
                :aria-label="mostrar_nueva_contrasena ? 'Ocultar contraseña' : 'Mostrar contraseña'"
                @click="mostrar_nueva_contrasena = !mostrar_nueva_contrasena"
              >
                <svg v-if="mostrar_nueva_contrasena" viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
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
            <p class="ayuda-campo">Mínimo 6 caracteres y 1 carácter especial.</p>
          </div>
          <div>
            <label>Nombre *</label>
            <input v-model="form_edit.nombre" type="text" required />
          </div>
          <div>
            <label>Apellido *</label>
            <input v-model="form_edit.apellido" type="text" required />
          </div>
          <div>
            <label>Acreditación oficial *</label>
            <input v-model="form_edit.acreditacion_oficial" type="text" required />
          </div>
          <div>
            <label>Zona asignada *</label>
            <select v-model="form_edit.zona_asignada" required>
              <option value="" disabled>Selecciona una zona</option>
              <option v-for="z in zonas_disponibles" :key="z" :value="z">{{ z }}</option>
            </select>
          </div>
          <div>
            <label>Años de trayectoria *</label>
            <input v-model="form_edit.anios_trayectoria" type="number" min="0" required />
          </div>
          <div>
            <label>Tarifa horaria ($) *</label>
            <input v-model="form_edit.tarifa_horaria" type="number" min="0" step="0.01" required />
          </div>
          <div>
            <label>Idiomas * (separados por coma)</label>
            <input v-model="form_edit.idiomas_texto" type="text" required />
          </div>
          <div>
            <label>Especialidades * (separadas por coma)</label>
            <input v-model="form_edit.especialidades_texto" type="text" required />
          </div>
        </div>

        <!-- Editar Comercio -->
        <div v-else-if="rol_usuario === 'comercio'" class="f">
          <div>
            <label>RIF (no editable)</label>
            <input type="text" :value="perfil.rif" readonly style="background: #f7f7f7;" />
          </div>
          <div>
            <label>Nueva contraseña (opcional)</label>
            <div class="campo-password">
              <input
                v-model="form_edit.nueva_contrasena"
                :type="mostrar_nueva_contrasena ? 'text' : 'password'"
                placeholder="Déjalo vacío para mantener tu clave actual"
              />
              <button
                type="button"
                class="btn-ojo"
                :aria-label="mostrar_nueva_contrasena ? 'Ocultar contraseña' : 'Mostrar contraseña'"
                @click="mostrar_nueva_contrasena = !mostrar_nueva_contrasena"
              >
                <svg v-if="mostrar_nueva_contrasena" viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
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
            <p class="ayuda-campo">Mínimo 6 caracteres y 1 carácter especial.</p>
          </div>
          <div class="s2">
            <label>Razón social *</label>
            <input v-model="form_edit.razon_social" type="text" required />
          </div>
          <div>
            <label>Categoría comercial *</label>
            <input v-model="form_edit.categoria_comercial" type="text" required />
          </div>
          <div>
            <label>Aforo máximo *</label>
            <input v-model="form_edit.aforo" type="number" min="1" required />
          </div>
          <div>
            <label>Permiso sanitario *</label>
            <input v-model="form_edit.permiso_sanitario" type="text" required />
          </div>
          <div>
            <label>Cuenta bancaria *</label>
            <input v-model="form_edit.cuenta_bancaria" type="text" required />
          </div>
          <div>
            <label>Hora de apertura *</label>
            <input v-model="form_edit.hora_apertura" type="time" required />
          </div>
          <div>
            <label>Hora de cierre *</label>
            <input v-model="form_edit.hora_cierre" type="time" required />
          </div>
        </div>

        <!-- Editar Institución -->
        <div v-else-if="rol_usuario === 'institucion'" class="f">
          <div>
            <label>RIF institucional (no editable)</label>
            <input type="text" :value="perfil.rif" readonly style="background: #f7f7f7;" />
          </div>
          <div>
            <label>Nueva contraseña (opcional)</label>
            <div class="campo-password">
              <input
                v-model="form_edit.nueva_contrasena"
                :type="mostrar_nueva_contrasena ? 'text' : 'password'"
                placeholder="Déjalo vacío para mantener tu clave actual"
              />
              <button
                type="button"
                class="btn-ojo"
                :aria-label="mostrar_nueva_contrasena ? 'Ocultar contraseña' : 'Mostrar contraseña'"
                @click="mostrar_nueva_contrasena = !mostrar_nueva_contrasena"
              >
                <svg v-if="mostrar_nueva_contrasena" viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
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
            <p class="ayuda-campo">Mínimo 6 caracteres y 1 carácter especial.</p>
          </div>
          <div class="s2">
            <label>Denominación oficial *</label>
            <input v-model="form_edit.denominacion_oficial" type="text" required />
          </div>
          <div>
            <label>Nivel territorial *</label>
            <select v-model="form_edit.nivel_territorial" required>
              <option value="nacional">Nacional</option>
              <option value="estadal">Estadal</option>
              <option value="municipal">Municipal</option>
            </select>
          </div>
          <div>
            <label>Funcionario de enlace *</label>
            <input v-model="form_edit.funcionario_enlace" type="text" required />
          </div>
          <div class="s2">
            <label>Decreto de adscripción *</label>
            <input v-model="form_edit.decreto_adscripcion" type="text" required />
          </div>
        </div>

        <div class="row end" style="margin-top: 20px; gap: 12px;">
          <button type="button" class="act" :disabled="guardando_perfil" @click="cancelarEdicion">
            Cancelar
          </button>
          <button type="submit" class="btn r" :disabled="guardando_perfil">
            {{ guardando_perfil ? 'Guardando...' : 'Guardar cambios' }}
          </button>
        </div>
      </form>
    </div>

    <!-- SECCIÓN DE GAMIFICACIÓN E INSIGNIAS (SOLO VISITANTE AUTENTICADO) -->
    <div v-if="esta_autenticado && rol_usuario === 'visitante' && !editando" class="c insignias-bloque">
      <div class="insignias-header">
        <div>
          <div class="eb">RECONOCIMIENTO AL EXPLORADOR</div>
          <h3 class="insignias-titulo">Mis Insignias y Título Honorífico</h3>
        </div>
        <div v-if="insignias_data" class="titulo-honorifico-badge">
          <svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
            <circle cx="12" cy="8" r="6" />
            <path d="M15.477 12.89 17 22l-5-3-5 3 1.523-9.11" />
          </svg>
          <span>{{ insignias_data.titulo_honorifico }}</span>
        </div>
      </div>

      <div v-if="cargando_insignias && !insignias_data" class="texto_vacio" style="padding: 12px 0;">
        Calculando tus logros e insignias...
      </div>
      <div v-else-if="error_insignias" class="alerta_error" style="margin-top: 12px;">
        {{ error_insignias }}
      </div>
      <template v-else-if="insignias_data">
        <!-- Resumen numérico -->
        <div class="insignias-stats">
          <div class="stat-box">
            <div class="stat-num">{{ insignias_data.recorridos_finalizados }}</div>
            <div class="stat-lbl">Recorridos finalizados</div>
          </div>
          <div class="stat-box">
            <div class="stat-num">{{ insignias_data.credenciales_canjeadas }}</div>
            <div class="stat-lbl">Visitas canjeadas</div>
          </div>
          <div class="stat-box">
            <div class="stat-num">{{ insignias_data.evaluaciones_verificadas }}</div>
            <div class="stat-lbl">Evaluaciones verificadas</div>
          </div>
          <div class="stat-box">
            <div class="stat-num">{{ insignias_data.estados_explorados }}</div>
            <div class="stat-lbl">Estados explorados</div>
          </div>
        </div>

        <!-- Barra de progreso hacia el siguiente título -->
        <div class="progreso-titulo-box">
          <div class="progreso-titulo-meta">
            <span>
              <strong>{{ insignias_data.puntos_actividad }}</strong> pts de actividad ·
              <strong>{{ insignias_data.insignias_desbloqueadas }} de {{ insignias_data.total_insignias }}</strong> insignias obtenidas
            </span>
            <span v-if="insignias_data.siguiente_titulo" class="progreso-siguiente">
              Siguiente nivel: <strong>{{ insignias_data.siguiente_titulo }}</strong> ({{ insignias_data.puntos_actividad }} / {{ insignias_data.meta_siguiente_titulo }} pts)
            </span>
            <span v-else class="progreso-maximo">
              ★ Nivel máximo alcanzado
            </span>
          </div>
          <div class="barra-track">
            <div
              class="barra-fill"
              :style="{ width: `${insignias_data.porcentaje_siguiente_titulo ?? 0}%` }"
            ></div>
          </div>
        </div>

        <!-- Grid responsivo de 6 insignias -->
        <div class="insignias-grid">
          <div
            v-for="ins in insignias_data.insignias || []"
            :key="ins.codigo"
            class="insignia-card"
            :class="ins.desbloqueada ? 'desbloqueada' : 'bloqueada'"
          >
            <div class="insignia-top">
              <div class="insignia-icono" :aria-hidden="true">
                {{ ICONOS_INSIGNIAS[ins.codigo] || '🏅' }}
              </div>
              <span v-if="ins.desbloqueada" class="sello-obtenida">Obtenida ✓</span>
              <span v-else class="sello-pendiente">{{ ins.actual }} / {{ ins.meta }}</span>
            </div>
            <h4 class="insignia-nombre">{{ ins.nombre }}</h4>
            <p class="insignia-desc">{{ ins.descripcion }}</p>
            <div v-if="!ins.desbloqueada" class="insignia-prog-wrap">
              <div class="barra-mini-track">
                <div class="barra-mini-fill" :style="{ width: `${ins.porcentaje}%` }"></div>
              </div>
              <span class="insignia-pct">{{ ins.porcentaje }}%</span>
            </div>
            <div v-else class="insignia-cumplida">
              Meta alcanzada ({{ ins.actual }}/{{ ins.meta }})
            </div>
          </div>
        </div>
      </template>
    </div>

    <!-- MODO NO AUTENTICADO: REGISTRO REAL DE 4 ACTORES -->
    <div
      v-if="!esta_autenticado"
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
            <label>Contraseña *</label>
            <div class="campo-password">
              <input v-model="form_visitante.contrasena" :type="mostrar_contrasena ? 'text' : 'password'" required />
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
            <p class="ayuda-campo">Mínimo 6 caracteres y 1 carácter especial.</p>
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
            <label>Contraseña *</label>
            <div class="campo-password">
              <input v-model="form_guia.contrasena" :type="mostrar_contrasena ? 'text' : 'password'" required />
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
            <p class="ayuda-campo">Mínimo 6 caracteres y 1 carácter especial.</p>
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
            <select v-model="form_guia.zona_asignada" required>
              <option value="" disabled>Selecciona una zona</option>
              <option v-for="z in zonas_disponibles" :key="z" :value="z">{{ z }}</option>
            </select>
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
            <label>Contraseña *</label>
            <div class="campo-password">
              <input v-model="form_comercio.contrasena" :type="mostrar_contrasena ? 'text' : 'password'" required />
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
            <p class="ayuda-campo">Mínimo 6 caracteres y 1 carácter especial.</p>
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
            <label>Contraseña *</label>
            <div class="campo-password">
              <input v-model="form_institucion.contrasena" :type="mostrar_contrasena ? 'text' : 'password'" required />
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
            <p class="ayuda-campo">Mínimo 6 caracteres y 1 carácter especial.</p>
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
.ayuda-campo {
  margin: 4px 0 0;
  font-size: 11px;
  color: #8a6a52;
}
.insignias-bloque {
  margin-top: 20px;
  padding: 26px 28px;
  border-top: 4px solid #0B54B8;
}
.insignias-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  flex-wrap: wrap;
  gap: 14px;
  margin-bottom: 18px;
}
.insignias-titulo {
  margin: 4px 0 0;
  font-size: 20px;
  color: #0B54B8;
}
.titulo-honorifico-badge {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  background: linear-gradient(135deg, #0B54B8 0%, #1668d6 100%);
  color: #fff;
  border: 2px solid #F7AA2B;
  border-radius: 999px;
  padding: 8px 16px;
  font-size: 14px;
  font-weight: 800;
  box-shadow: 0 3px 10px rgba(11, 84, 184, 0.18);
}
.titulo-honorifico-badge svg {
  color: #F7AA2B;
  flex-shrink: 0;
}
.insignias-stats {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 18px;
}
@media (max-width: 760px) {
  .insignias-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
.stat-box {
  background: #f4f8ff;
  border: 1px solid #d5e4ff;
  border-radius: 10px;
  padding: 12px 14px;
  text-align: center;
}
.stat-num {
  font-size: 22px;
  font-weight: 800;
  color: #0B54B8;
  line-height: 1.1;
}
.stat-lbl {
  font-size: 11px;
  font-weight: 600;
  color: #556987;
  margin-top: 4px;
}
.progreso-titulo-box {
  background: #fffaf0;
  border: 1px solid #f4d69c;
  border-radius: 10px;
  padding: 12px 16px;
  margin-bottom: 20px;
}
.progreso-titulo-meta {
  display: flex;
  justify-content: space-between;
  align-items: center;
  flex-wrap: wrap;
  gap: 8px;
  font-size: 12px;
  color: #4A240A;
  margin-bottom: 8px;
}
.progreso-siguiente {
  color: #0B54B8;
}
.progreso-maximo {
  color: #b46d00;
  font-weight: 800;
}
.barra-track {
  width: 100%;
  height: 10px;
  background: #efe3cc;
  border-radius: 999px;
  overflow: hidden;
}
.barra-fill {
  height: 100%;
  background: linear-gradient(90deg, #0B54B8 0%, #F7AA2B 100%);
  border-radius: 999px;
  transition: width 0.35s ease;
}
.insignias-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 14px;
}
@media (max-width: 900px) {
  .insignias-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
@media (max-width: 580px) {
  .insignias-grid {
    grid-template-columns: 1fr;
  }
}
.insignia-card {
  border-radius: 12px;
  padding: 16px;
  display: flex;
  flex-direction: column;
  gap: 8px;
  transition: transform 0.15s ease;
}
.insignia-card.desbloqueada {
  background: linear-gradient(180deg, #f5f9ff 0%, #fffbf2 100%);
  border: 1.5px solid #F7AA2B;
  box-shadow: 0 3px 10px rgba(11, 84, 184, 0.08);
}
.insignia-card.bloqueada {
  background: #f8f7f5;
  border: 1px dashed #d6cfc7;
  color: #7c7268;
}
.insignia-top {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
}
.insignia-icono {
  width: 40px;
  height: 40px;
  border-radius: 50%;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  font-size: 20px;
}
.insignia-card.desbloqueada .insignia-icono {
  background: #0B54B8;
  box-shadow: 0 0 0 2px #F7AA2B;
}
.insignia-card.bloqueada .insignia-icono {
  background: #e9e4de;
  filter: grayscale(1);
  opacity: 0.7;
}
.sello-obtenida {
  background: #fff3d6;
  color: #8a5300;
  border: 1px solid #F7AA2B;
  border-radius: 999px;
  padding: 3px 10px;
  font-size: 11px;
  font-weight: 800;
}
.sello-pendiente {
  background: #ece8e3;
  color: #6b6259;
  border-radius: 999px;
  padding: 3px 10px;
  font-size: 11px;
  font-weight: 700;
}
.insignia-nombre {
  margin: 2px 0 0;
  font-size: 15px;
  font-weight: 800;
  color: #0B54B8;
}
.insignia-card.bloqueada .insignia-nombre {
  color: #5c534b;
}
.insignia-desc {
  margin: 0;
  font-size: 12px;
  line-height: 1.45;
  color: #4A240A;
  flex: 1;
}
.insignia-card.bloqueada .insignia-desc {
  color: #7c7268;
}
.insignia-prog-wrap {
  display: flex;
  align-items: center;
  gap: 8px;
  margin-top: 4px;
}
.barra-mini-track {
  flex: 1;
  height: 6px;
  background: #e2dcd5;
  border-radius: 999px;
  overflow: hidden;
}
.barra-mini-fill {
  height: 100%;
  background: #0B54B8;
  border-radius: 999px;
}
.insignia-pct {
  font-size: 11px;
  font-weight: 700;
  color: #5c534b;
  min-width: 30px;
  text-align: right;
}
.insignia-cumplida {
  font-size: 11px;
  font-weight: 700;
  color: #0B54B8;
  margin-top: 2px;
}
</style>
