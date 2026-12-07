<script setup>
import { ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'

const latitud = ref(10.5061)
const longitud = ref(-66.9146)
const elevacion = ref(925)

const hitosCercanos = ref([
  { hito: 'Panteón Nacional', dist: '120 m', recurso: 'pantheon_recon.glb', estado: 'En alcance', color: 'g' },
  { hito: 'Casa Natal', dist: '210 m', recurso: 'casa_colonial_v2.glb', estado: 'Fuera', color: 'd' },
  { hito: 'Plaza Bolívar', dist: '340 m', recurso: 'estatua_bolivar.glb', estado: 'Fuera', color: 'd' }
])
</script>

<template>
  <FrameShell
    role="Visitante"
    roleKey="v"
    pillStyle="blue"
    eyebrow="REALIDAD AUMENTADA"
    title="Visor patrimonial"
    subtitle="Hitos cercanos a tu posición."
  >
    <div class="g2" style="grid-template-columns: 360px 1fr;">
      <!-- Mobile Viewfinder Simulation -->
      <div>
        <div style="width: 340px; height: 600px; border: 10px solid #4A240A; border-radius: 36px; background: linear-gradient(180deg, #9fc4ea, #c9b48a 60%, #4a6b3a); position: relative; overflow: hidden; box-shadow: 0 10px 30px rgba(0,0,0,0.15);">
          <!-- Top indicator / AR Target -->
          <div style="position: absolute; left: 24px; top: 120px; background: rgba(255,255,255,0.95); border-radius: 12px; padding: 12px; font-weight: 600; box-shadow: 0 4px 12px rgba(0,0,0,0.1);">
            🏛 Panteón Nacional<br>
            <small style="color: #0B54B8; font-weight: 700;">120 m · Ver reconstrucción 3D</small>
          </div>

          <!-- 3D AR Bounding Box Target -->
          <div style="position: absolute; left: 85px; top: 280px; width: 170px; height: 150px; border: 3px dashed #F7AA2B; border-radius: 14px; display: grid; place-items: center; background: rgba(255, 255, 255, 0.4); font-weight: 700; color: #4A240A;">
            <span>[ Modelo 3D ]</span>
          </div>

          <!-- Bottom Pill -->
          <div style="position: absolute; bottom: 25px; left: 0; right: 0; text-align: center;">
            <span class="pill blue" style="box-shadow: 0 4px 12px rgba(0,0,0,0.2);">
              Radio de activación: 30 m
            </span>
          </div>
        </div>
      </div>

      <!-- Right: GPS and Nearby landmarks -->
      <div>
        <div class="c" style="margin-bottom: 16px;">
          <h3>Posición de origen</h3>
          <div class="g3">
            <div>
              <label>Latitud</label>
              <input v-model.number="latitud" type="number" step="any" />
            </div>
            <div>
              <label>Longitud</label>
              <input v-model.number="longitud" type="number" step="any" />
            </div>
            <div>
              <label>Elevación (m)</label>
              <input v-model.number="elevacion" type="number" />
            </div>
          </div>
        </div>

        <div class="c" style="padding: 0; overflow: hidden;">
          <div style="padding: 20px 20px 10px;">
            <h3 style="margin: 0;">Hitos cercanos</h3>
          </div>
          <table>
            <thead>
              <tr>
                <th>Hito</th>
                <th>Distancia</th>
                <th>Recurso 3D</th>
                <th>Radio</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="h in hitosCercanos" :key="h.hito">
                <td><b>{{ h.hito }}</b></td>
                <td>{{ h.dist }}</td>
                <td><code>{{ h.recurso }}</code></td>
                <td><span :class="['chip', h.color]">{{ h.estado }}</span></td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>
  </FrameShell>
</template>
