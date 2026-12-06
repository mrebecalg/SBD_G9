<script setup>
import { ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'

const anclajes = ref([
  { id: 1, hito: 'Panteón Nacional', recurso: 'pantheon_recon.glb', radio: '30 m', escala: '1,0' },
  { id: 2, hito: 'Casa Natal', recurso: 'casa_colonial_v2.glb', radio: '20 m', escala: '1,5' },
  { id: 3, hito: 'Plaza Bolívar', recurso: 'estatua_bolivar.glb', radio: '25 m', escala: '0,8' },
  { id: 4, hito: 'Casco de Coro', recurso: 'coro_1700.glb', radio: '50 m', escala: '2,0' }
])

const form = ref({
  hito: 'Panteón Nacional',
  latitud: 10.5061,
  longitud: -66.9146,
  altitud: 1.5,
  escala: 1.0,
  azimut: 90,
  inclinacion: 0,
  rotacion: 0,
  radio: 30,
  recurso: 'pantheon_recon.glb'
})

const msg = ref('')

function guardarAnclaje() {
  anclajes.value.push({
    id: anclajes.value.length + 1,
    hito: form.value.hito,
    recurso: form.value.recurso,
    radio: `${form.value.radio} m`,
    escala: String(form.value.escala)
  })
  msg.value = '✓ Punto de anclaje de Realidad Aumentada configurado con éxito.'
  setTimeout(() => msg.value = '', 3000)
}
</script>

<template>
  <FrameShell
    role="Institución"
    roleKey="i"
    pillStyle="w"
    eyebrow="REALIDAD AUMENTADA"
    title="Puntos de anclaje"
    subtitle="Configura dónde y cómo se proyectan los recursos 3D."
  >
    <div v-if="msg" class="ban">
      {{ msg }}
    </div>

    <div class="g2 l2">
      <!-- Left: Lista de Anclajes -->
      <div class="c" style="padding: 0; overflow: hidden;">
        <table>
          <thead>
            <tr>
              <th>Hito</th>
              <th>Recurso 3D</th>
              <th>Radio</th>
              <th>Escala</th>
              <th style="text-align: right; padding-right: 14px;">Acc.</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="a in anclajes" :key="a.id">
              <td><b>{{ a.hito }}</b></td>
              <td><code>{{ a.recurso }}</code></td>
              <td>{{ a.radio }}</td>
              <td>{{ a.escala }}</td>
              <td style="text-align: right; padding-right: 14px;">
                <span style="cursor: pointer; margin-right: 8px;">✎</span>
                <span style="cursor: pointer; color: #C70D0E;" @click="anclajes = anclajes.filter(i => i.id !== a.id)">🗑</span>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <!-- Right: Formulario Anclaje -->
      <div class="c">
        <h3>Nuevo anclaje</h3>
        <form @submit.prevent="guardarAnclaje">
          <div class="f">
            <div class="s2">
              <label>Hito *</label>
              <select v-model="form.hito">
                <option>Panteón Nacional</option>
                <option>Casa Natal</option>
                <option>Plaza Bolívar</option>
                <option>Casco de Coro</option>
              </select>
            </div>
            <div>
              <label>Latitud</label>
              <input v-model.number="form.latitud" type="number" step="any" />
            </div>
            <div>
              <label>Longitud</label>
              <input v-model.number="form.longitud" type="number" step="any" />
            </div>
            <div>
              <label>Altitud sobre el suelo (m)</label>
              <input v-model.number="form.altitud" type="number" step="any" />
            </div>
            <div>
              <label>Escala</label>
              <input v-model.number="form.escala" type="number" step="any" />
            </div>
            <div>
              <label>Azimut (°)</label>
              <input v-model.number="form.azimut" type="number" />
            </div>
            <div>
              <label>Inclinación (°)</label>
              <input v-model.number="form.inclinacion" type="number" />
            </div>
            <div>
              <label>Rotación (°)</label>
              <input v-model.number="form.rotacion" type="number" />
            </div>
            <div>
              <label>Radio de activación (m)</label>
              <input v-model.number="form.radio" type="number" />
            </div>
            <div class="s2">
              <label>Identificador recurso 3D</label>
              <input v-model="form.recurso" type="text" placeholder="modelo.glb" />
            </div>
          </div>
          <div class="row end">
            <button type="submit" class="btn">Guardar anclaje</button>
          </div>
        </form>
      </div>
    </div>
  </FrameShell>
</template>
