<script setup>
import { ref } from 'vue'

const emit = defineEmits(['inicio_sesion_exitoso', 'navegar_registro'])
const campo_identificador = ref('V-24890123')
const campo_contrasena = ref('••••••••')
const cargando_inicio_sesion = ref(false)

function iniciar_sesion_boton() {
  cargando_inicio_sesion.value = true
  setTimeout(() => {
    cargando_inicio_sesion.value = false
    emit('inicio_sesion_exitoso')
  }, 250)
}
</script>

<template>
  <div class="login-page">
    <!-- Barra superior idéntica a la referencia -->
    <header class="bar">
      <div class="logo">
        <i>⇄</i>
        <span>RutasVenezuela</span>
      </div>
      <div class="idioma_ayuda_texto">
        🌐 Español &nbsp; · &nbsp; Centro de ayuda
      </div>
    </header>

    <!-- Cuerpo de inicio de sesión -->
    <div class="pg" style="padding-top: 60px;">
      <div class="g2" style="gap: 60px; align-items: center;">
        <!-- Hero Izquierdo -->
        <div>
          <div class="eb">TERRITORIO, CULTURA Y TURISMO</div>
          <h2 style="font-size: 42px; line-height: 1.15; margin: 12px 0;">
            Un territorio por descubrir. Un lugar para conectar.
          </h2>
          <p class="sub" style="font-size: 15px; margin-bottom: 24px;">
            Gestiona los hitos y las rutas que ponen en valor la riqueza natural y cultural de Venezuela.
          </p>
          <div class="ph" style="height: 240px;">
            <span>Paisaje y Patrimonio Venezolano</span>
          </div>
        </div>

        <!-- Tarjeta Derecha de Formulario -->
        <div class="c" style="padding: 36px;">
          <div class="icono_candado_caja">
            🔒
          </div>
          <h2 style="font-size: 32px; margin-bottom: 4px;">Iniciar sesión</h2>
          <p class="sub">Ingresa tus credenciales para acceder.</p>

          <form @submit.prevent="iniciar_sesion_boton">
            <div style="margin-bottom: 14px;">
              <label>Identificador</label>
              <input
                v-model="campo_identificador"
                type="text"
                placeholder="Cédula, RIF o Registro Turístico"
                required
              />
              <p style="margin: 4px 0 0; font-size: 12px; color: #8a6a52;">
                Utiliza el identificador asignado a tu cuenta.
              </p>
            </div>

            <div style="margin-bottom: 14px;">
              <label>Contraseña</label>
              <input
                v-model="campo_contrasena"
                type="password"
                placeholder="Ingresa tu contraseña"
                required
              />
              <p style="text-align: right; color: #C70D0E; font-weight: 600; font-size: 12px; margin-top: 6px; cursor: pointer;">
                ¿Olvidaste tu contraseña?
              </p>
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
              ¿Necesitas acceso? <b style="color: #0B54B8; cursor: pointer;" @click="emit('navegar_registro')">Contacta al administrador</b>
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
</style>
