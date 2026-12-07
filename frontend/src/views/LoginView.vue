<script setup>
import { computed, ref } from 'vue'
import { getMe, login } from '../services/api.js'

const emit = defineEmits(['inicio_sesion_exitoso', 'navegar_registro'])

const ROLES_LOGIN = [
  { key: 'visitante', label: 'Visitante', color: '#0B54B8', text: '#fff' },
  { key: 'guia', label: 'Guía', color: '#C70D0E', text: '#fff' },
  { key: 'comercio', label: 'Comercio', color: '#F7AA2B', text: '#4A240A' },
  { key: 'institucion', label: 'Institución', color: '#0B54B8', text: '#fff', outline: true },
]

const rol_login = ref('visitante')

// Visitante
const vis_tipo = ref('V-')
const vis_num = ref('')

// Guía
const guia_rtn = ref('')
const guia_lic = ref('')
const guia_lic_ref = ref(null)

// Comercio
const com_cuerpo = ref('')
const com_dv = ref('')
const com_dv_ref = ref(null)

// Institución
const inst_cuerpo = ref('')
const inst_dv = ref('')
const inst_dv_ref = ref(null)

const campo_contrasena = ref('')
const mostrar_contrasena = ref(false)
const cargando_inicio_sesion = ref(false)
const mensaje_error = ref('')

function seleccionarRolLogin(clave) {
  rol_login.value = clave
  mensaje_error.value = ''
}

function sanitizarVisDoc() {
  if (vis_tipo.value === 'P-') {
    vis_num.value = vis_num.value.replace(/[^A-Za-z0-9]/g, '').toUpperCase().slice(0, 12)
  } else {
    vis_num.value = vis_num.value.replace(/\D/g, '').slice(0, 9)
  }
}

function sanitizarGuiaRtn() {
  guia_rtn.value = guia_rtn.value.replace(/\D/g, '').slice(0, 6)
  if (guia_rtn.value.length === 4 && guia_lic_ref.value) {
    guia_lic_ref.value.focus()
  }
}

function sanitizarGuiaLic() {
  guia_lic.value = guia_lic.value.replace(/\D/g, '').slice(0, 4)
}

function sanitizarRifLogin(cuerpoRef, dvInputRef) {
  cuerpoRef.value = cuerpoRef.value.replace(/\D/g, '').slice(0, 8)
  if (cuerpoRef.value.length === 8 && dvInputRef?.value) {
    dvInputRef.value.focus()
  }
}

function sanitizarDvLogin(dvRef) {
  dvRef.value = dvRef.value.replace(/\D/g, '').slice(0, 1)
}

const identificador_armado = computed(() => {
  if (rol_login.value === 'visitante') {
    return vis_num.value ? `${vis_tipo.value}${vis_num.value}` : ''
  }
  if (rol_login.value === 'guia') {
    return guia_rtn.value && guia_lic.value ? `RTN-${guia_rtn.value}LIC-${guia_lic.value}` : ''
  }
  if (rol_login.value === 'comercio') {
    return com_cuerpo.value && com_dv.value ? `J-${com_cuerpo.value}-${com_dv.value}` : ''
  }
  return inst_cuerpo.value && inst_dv.value ? `G-${inst_cuerpo.value}-${inst_dv.value}` : ''
})

async function iniciar_sesion_boton() {
  mensaje_error.value = ''
  const idFinal = identificador_armado.value.trim()
  if (!idFinal) {
    mensaje_error.value = 'Completa tu identificador antes de iniciar sesión.'
    return
  }

  cargando_inicio_sesion.value = true
  try {
    await login(idFinal, campo_contrasena.value)
    const me = await getMe()
    emit('inicio_sesion_exitoso', me)
  } catch (err) {
    mensaje_error.value = err.message || 'No se pudo iniciar sesión. Verifica tus credenciales.'
  } finally {
    cargando_inicio_sesion.value = false
  }
}
</script>

<template>
  <div class="login-page">
    <header class="bar">
      <div class="logo">
        <i>⇄</i>
        <span>RutasVenezuela</span>
      </div>
      <nav>
        <span class="active">Iniciar sesión</span>
        <span @click="emit('navegar_registro')">Registro</span>
      </nav>
      <div class="idioma_ayuda_texto">
        🌐 Español
      </div>
    </header>

    <div class="pg" style="padding-top: 60px;">
      <div class="g2" style="gap: 60px; align-items: center;">
        <div>
          <div class="eb">TERRITORIO, CULTURA Y TURISMO</div>
          <h2 style="font-size: 42px; line-height: 1.15; margin: 12px 0;">
            Un territorio por descubrir. Un lugar para conectar.
          </h2>
          <p class="sub" style="font-size: 15px; margin-bottom: 24px;">
            Gestiona los hitos, experiencias promocionales, credenciales digitales y valoraciones de Venezuela.
          </p>
          <div class="ph" style="height: 240px;">
            <span>Paisaje y Patrimonio Venezolano</span>
          </div>
        </div>

        <div class="c" style="padding: 36px;">
          <div class="icono_candado_caja">🔒</div>
          <h2 style="font-size: 32px; margin-bottom: 4px;">Iniciar sesión</h2>
          <p class="sub">Selecciona tu rol e ingresa tus credenciales para acceder.</p>

          <!-- Selector rápido de rol -->
          <div class="roles-login-grid">
            <button
              v-for="r in ROLES_LOGIN"
              :key="r.key"
              type="button"
              class="rol-login-btn"
              :class="{ activo: rol_login === r.key }"
              :style="
                rol_login === r.key
                  ? r.outline
                    ? { background: '#fff', color: '#0B54B8', borderColor: '#0B54B8' }
                    : { background: r.color, color: r.text, borderColor: r.color }
                  : {}
              "
              @click="seleccionarRolLogin(r.key)"
            >
              {{ r.label }}
            </button>
          </div>

          <div v-if="mensaje_error" class="alerta_error">
            {{ mensaje_error }}
          </div>

          <form @submit.prevent="iniciar_sesion_boton">
            <!-- VISITANTE -->
            <div v-if="rol_login === 'visitante'" style="margin-bottom: 14px;">
              <label>Documento de identidad</label>
              <div class="grupo-prefijo">
                <select v-model="vis_tipo" class="prefijo-select-mini" @change="sanitizarVisDoc">
                  <option value="V-">V-</option>
                  <option value="E-">E-</option>
                  <option value="P-">P-</option>
                </select>
                <input
                  v-model="vis_num"
                  type="text"
                  :inputmode="vis_tipo === 'P-' ? 'text' : 'numeric'"
                  :maxlength="vis_tipo === 'P-' ? 12 : 9"
                  :placeholder="vis_tipo === 'P-' ? 'COL773125' : '21456789'"
                  required
                  @input="sanitizarVisDoc"
                />
              </div>
              <p class="ayuda-login">
                Acceso: <strong>{{ identificador_armado || `${vis_tipo}...` }}</strong>
              </p>
            </div>

            <!-- GUÍA -->
            <div v-else-if="rol_login === 'guia'" style="margin-bottom: 14px;">
              <label>RTN y Licencia del Guía</label>
              <div class="grupo-guia-login">
                <div class="grupo-prefijo" style="flex: 1;">
                  <span class="prefijo-fijo">RTN-</span>
                  <input
                    v-model="guia_rtn"
                    type="text"
                    inputmode="numeric"
                    maxlength="6"
                    placeholder="1001"
                    required
                    @input="sanitizarGuiaRtn"
                  />
                </div>
                <div class="grupo-prefijo" style="flex: 1;">
                  <span class="prefijo-fijo">LIC-</span>
                  <input
                    ref="guia_lic_ref"
                    v-model="guia_lic"
                    type="text"
                    inputmode="numeric"
                    maxlength="4"
                    placeholder="01"
                    required
                    @input="sanitizarGuiaLic"
                  />
                </div>
              </div>
              <p class="ayuda-login">
                Acceso: <strong>{{ identificador_armado || 'RTN-XXXXLIC-XX' }}</strong>
              </p>
            </div>

            <!-- COMERCIO -->
            <div v-else-if="rol_login === 'comercio'" style="margin-bottom: 14px;">
              <label>RIF del Comercio</label>
              <div class="grupo-rif">
                <span class="prefijo-fijo">J-</span>
                <input
                  v-model="com_cuerpo"
                  type="text"
                  inputmode="numeric"
                  maxlength="8"
                  placeholder="40258913"
                  required
                  @input="sanitizarRifLogin(com_cuerpo, com_dv_ref)"
                />
                <span class="rif-guion">-</span>
                <input
                  ref="com_dv_ref"
                  v-model="com_dv"
                  type="text"
                  inputmode="numeric"
                  maxlength="1"
                  placeholder="4"
                  class="rif-dv-input"
                  required
                  @input="sanitizarDvLogin(com_dv)"
                />
              </div>
              <p class="ayuda-login">
                Acceso: <strong>{{ identificador_armado || 'J-XXXXXXXX-X' }}</strong>
              </p>
            </div>

            <!-- INSTITUCIÓN -->
            <div v-else style="margin-bottom: 14px;">
              <label>RIF Institucional</label>
              <div class="grupo-rif">
                <span class="prefijo-fijo">G-</span>
                <input
                  v-model="inst_cuerpo"
                  type="text"
                  inputmode="numeric"
                  maxlength="8"
                  placeholder="20001234"
                  required
                  @input="sanitizarRifLogin(inst_cuerpo, inst_dv_ref)"
                />
                <span class="rif-guion">-</span>
                <input
                  ref="inst_dv_ref"
                  v-model="inst_dv"
                  type="text"
                  inputmode="numeric"
                  maxlength="1"
                  placeholder="5"
                  class="rif-dv-input"
                  required
                  @input="sanitizarDvLogin(inst_dv)"
                />
              </div>
              <p class="ayuda-login">
                Acceso: <strong>{{ identificador_armado || 'G-XXXXXXXX-X' }}</strong>
              </p>
            </div>

            <div style="margin-bottom: 18px;">
              <label>Contraseña</label>
              <div class="campo-password">
                <input
                  v-model="campo_contrasena"
                  :type="mostrar_contrasena ? 'text' : 'password'"
                  placeholder="Ingresa tu contraseña"
                  required
                />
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

            <button
              type="submit"
              class="btn r"
              style="width: 100%; padding: 14px; font-size: 14px; cursor: pointer;"
              :disabled="cargando_inicio_sesion || !identificador_armado"
            >
              {{ cargando_inicio_sesion ? 'Ingresando...' : 'Iniciar sesión →' }}
            </button>

            <p style="text-align: center; font-size: 12px; color: #8a6a52; margin-top: 20px;">
              ¿Aún no tienes cuenta?
              <b style="color: #0B54B8; cursor: pointer;" @click="emit('navegar_registro')">
                Regístrate aquí
              </b>
            </p>
          </form>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.login-page {
  width: 100%;
  min-height: 100vh;
  background: #fff;
  display: flex;
  flex-direction: column;
}
.idioma_ayuda_texto {
  font-size: 13px;
  font-weight: 600;
  color: #4A240A;
}
.icono_candado_caja {
  width: 44px;
  height: 44px;
  border-radius: 10px;
  background: #F7AA2B;
  display: grid;
  place-items: center;
  font-size: 20px;
  margin-bottom: 12px;
}
.roles-login-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 8px;
  margin: 14px 0 18px;
}
@media (max-width: 520px) {
  .roles-login-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
.rol-login-btn {
  padding: 8px 6px;
  border-radius: 8px;
  border: 1.5px solid #dfd3c3;
  background: #faf6f0;
  color: #4A240A;
  font-size: 12px;
  font-weight: 700;
  cursor: pointer;
  transition: all 0.15s ease;
}
.rol-login-btn.activo {
  box-shadow: 0 2px 6px rgba(0, 0, 0, 0.1);
}
.grupo-prefijo {
  display: flex;
  align-items: stretch;
}
.grupo-prefijo > select,
.grupo-prefijo > .prefijo-fijo {
  border-top-right-radius: 0 !important;
  border-bottom-right-radius: 0 !important;
  border-right: none !important;
}
.grupo-prefijo > input {
  flex: 1;
  min-width: 0;
  border-top-left-radius: 0 !important;
  border-bottom-left-radius: 0 !important;
}
.prefijo-select-mini {
  width: 68px !important;
  flex-shrink: 0;
  background: #faf6f0;
  font-weight: 700;
}
.prefijo-fijo {
  display: inline-flex;
  align-items: center;
  padding: 0 11px;
  background: #f5efe6;
  border: 1px solid #d9cbb8;
  border-radius: 8px;
  font-size: 13px;
  font-weight: 800;
  color: #4A240A;
  flex-shrink: 0;
}
.grupo-guia-login {
  display: flex;
  gap: 8px;
}
.grupo-rif {
  display: flex;
  align-items: center;
  gap: 6px;
}
.grupo-rif > input {
  flex: 1;
  min-width: 0;
}
.rif-guion {
  font-weight: 800;
  color: #6b4e3d;
}
.rif-dv-input {
  width: 48px !important;
  flex: 0 0 48px !important;
  text-align: center;
  font-weight: 700;
}
.ayuda-login {
  margin: 5px 0 0;
  font-size: 12px;
  color: #8a6a52;
}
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
