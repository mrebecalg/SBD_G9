<script setup>
import { ref } from 'vue'
import { getMe, login } from '../services/api.js'

const emit = defineEmits(['inicio_sesion_exitoso', 'navegar_registro'])

const campo_identificador = ref('')
const campo_contrasena = ref('')
const mostrar_contrasena = ref(false)
const cargando_inicio_sesion = ref(false)
const mensaje_error = ref('')

async function iniciar_sesion_boton() {
  mensaje_error.value = ''
  cargando_inicio_sesion.value = true
  try {
    await login(campo_identificador.value.trim(), campo_contrasena.value)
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
          <p class="sub">Ingresa tus credenciales para acceder a tu cuenta.</p>

          <div v-if="mensaje_error" class="alerta_error">
            {{ mensaje_error }}
          </div>

          <form @submit.prevent="iniciar_sesion_boton">
            <div style="margin-bottom: 14px;">
              <label>Identificador</label>
              <input
                v-model="campo_identificador"
                type="text"
                placeholder="Ej. V-28451203, RTN-1001LIC-01, J-40258913-4 o G-20001234-5"
                required
              />
              <p style="margin: 4px 0 0; font-size: 12px; color: #8a6a52;">
                Usa tu documento de identidad, RTN+Licencia o RIF registrado.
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
              :disabled="cargando_inicio_sesion"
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
