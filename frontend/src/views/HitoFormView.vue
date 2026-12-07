<script setup>
import { ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'

const props = defineProps({
  rol_actual: { type: String, default: 'Institución' },
  clave_rol_actual: { type: String, default: 'i' }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const formulario_hito = ref({
  nombre: 'Panteón Nacional',
  estado: 'Distrito Capital',
  municipio: 'Libertador',
  parroquia: 'Altagracia',
  estado_operativo: 'Disponible',
  descripcion: 'Mausoleo histórico de la nación consagrado a los libertadores de América.',
  acceso: 'Con horario',
  apertura: '09:00',
  cierre: '16:00',
  latitud: 10.5061,
  longitud: -66.9146,
  elevacion: 925
})

const lista_categorias_hito = ref([
  { nombre: 'Monumento', seleccionada: true },
  { nombre: 'Museo', seleccionada: true },
  { nombre: 'Plaza', seleccionada: false },
  { nombre: 'Arte urbano', seleccionada: false },
  { nombre: 'Mercado', seleccionada: false },
  { nombre: 'Árbol centenario', seleccionada: false }
])

const mensaje_alerta_formulario = ref('')

function alternar_categoria_hito(cat) {
  cat.seleccionada = !cat.seleccionada
}

function guardar_hito_boton() {
  mensaje_alerta_formulario.value = '✓ Hito guardado con éxito en el catálogo.'
  setTimeout(() => {
    emit('navegar', 'explorar')
  }, 1000)
}
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="explorar"
    ceja_texto="HITOS"
    titulo_vista="Crear / editar hito"
    subtitulo_vista="Registra datos, ubicación, estado y categorías."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <div style="margin-bottom: 16px;">
      <button class="btn o" style="padding: 6px 14px; font-size: 12px;" @click="emit('navegar', 'explorar')">
        ← Volver al catálogo de hitos
      </button>
    </div>

    <div v-if="mensaje_alerta_formulario" class="ban">
      {{ mensaje_alerta_formulario }}
    </div>

    <form @submit.prevent="guardar_hito_boton">
      <div class="g2 l2">
        <!-- Izquierda: Datos Generales -->
        <div class="c">
          <h3>Datos generales</h3>
          <div class="f">
            <div class="s2">
              <label>Nombre del hito *</label>
              <input v-model="formulario_hito.nombre" type="text" placeholder="Panteón Nacional" required />
            </div>

            <div>
              <label>Estado *</label>
              <select v-model="formulario_hito.estado">
                <option>Distrito Capital</option>
                <option>Miranda</option>
                <option>Falcón</option>
                <option>Bolívar</option>
              </select>
            </div>

            <div>
              <label>Municipio *</label>
              <select v-model="formulario_hito.municipio">
                <option>Libertador</option>
                <option>Sucre</option>
                <option>Chacao</option>
                <option>Gran Sabana</option>
              </select>
            </div>

            <div>
              <label>Parroquia *</label>
              <select v-model="formulario_hito.parroquia">
                <option>Altagracia</option>
                <option>Catedral</option>
                <option>San José</option>
                <option>Petare</option>
              </select>
            </div>

            <div>
              <label>Estado operativo *</label>
              <select v-model="formulario_hito.estado_operativo">
                <option>Disponible</option>
                <option>En restauración</option>
                <option>Cierre temporal</option>
                <option>Cerrado permanente</option>
              </select>
            </div>

            <div class="s2">
              <label>Descripción histórica</label>
              <textarea
                v-model="formulario_hito.descripcion"
                rows="4"
                placeholder="Contexto histórico y cultural…"
              ></textarea>
            </div>

            <div class="s2">
              <label>Categorías * (una o varias)</label>
              <div>
                <span
                  v-for="cat in lista_categorias_hito"
                  :key="cat.nombre"
                  :class="['chip', cat.seleccionada ? 'y' : '']"
                  style="cursor: pointer; user-select: none; font-size: 12px; padding: 6px 12px;"
                  @click="alternar_categoria_hito(cat)"
                >
                  {{ cat.nombre }} {{ cat.seleccionada ? '✓' : '' }}
                </span>
              </div>
            </div>
          </div>
        </div>

        <!-- Derecha: Acceso y Ubicación -->
        <div>
          <!-- Acceso -->
          <div class="c" style="margin-bottom: 16px;">
            <h3>Acceso</h3>
            <div class="row">
              <label style="cursor: pointer; display: flex; align-items: center; gap: 6px;">
                <input
                  type="radio"
                  name="acceso"
                  value="Libre acceso"
                  v-model="formulario_hito.acceso"
                  style="width: auto;"
                />
                Libre acceso
              </label>
              <label style="cursor: pointer; display: flex; align-items: center; gap: 6px;">
                <input
                  type="radio"
                  name="acceso"
                  value="Con horario"
                  v-model="formulario_hito.acceso"
                  style="width: auto;"
                />
                Con horario
              </label>
            </div>
            <div class="f" style="margin-top: 12px;">
              <div>
                <label>Apertura</label>
                <input v-model="formulario_hito.apertura" type="time" :disabled="formulario_hito.acceso === 'Libre acceso'" />
              </div>
              <div>
                <label>Cierre</label>
                <input v-model="formulario_hito.cierre" type="time" :disabled="formulario_hito.acceso === 'Libre acceso'" />
              </div>
            </div>
          </div>

          <!-- Ubicación -->
          <div class="c">
            <h3>Ubicación</h3>
            <div class="f">
              <div>
                <label>Latitud *</label>
                <input v-model.number="formulario_hito.latitud" type="number" step="any" placeholder="10.5061" required />
              </div>
              <div>
                <label>Longitud *</label>
                <input v-model.number="formulario_hito.longitud" type="number" step="any" placeholder="-66.9146" required />
              </div>
              <div class="s2">
                <label>Elevación (m) *</label>
                <input v-model.number="formulario_hito.elevacion" type="number" placeholder="925" required />
              </div>
            </div>
            <p style="font-size: 12px; color: #8a6a52; margin-top: 8px;">
              Dos hitos pueden compartir coordenadas.
            </p>
          </div>
        </div>
      </div>

      <!-- Botones de Acción -->
      <div class="row end">
        <button type="button" class="btn o" @click="emit('navegar', 'explorar')">
          Cancelar
        </button>
        <button type="submit" class="btn">
          Guardar hito
        </button>
      </div>
    </form>
  </FrameShell>
</template>
