<script setup>
import { ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'

const experiencias = ref([
  { id: 1, titulo: 'Sabores del Cacao', precio: 'Bs. 480', cupo: '12', desc: '15%', vence: '30/12/2026' },
  { id: 2, titulo: 'Caracas Colonial + Almuerzo', precio: 'Bs. 350', cupo: '20', desc: '10%', vence: '15/01/2027' },
  { id: 3, titulo: 'Atardecer en el Ávila', precio: 'Bs. 600', cupo: '8', desc: '20%', vence: '28/02/2027' }
])

const form = ref({
  titulo: 'Sabores del Cacao',
  descripcion: 'Experiencia inmersiva gastronómica y cata de chocolate venezolano con maestro chocolatero.',
  activacion: '2026-11-27',
  vencimiento: '2026-12-30',
  precio: 480,
  cupo: 12,
  descuento: 15,
  codigo: 'CACAO15',
  ruta: 'Ruta del Cacao',
  guia: 'M. Rojas'
})

const alertMsg = ref('')

function publicar() {
  experiencias.value.push({
    id: experiencias.value.length + 1,
    titulo: form.value.titulo,
    precio: `Bs. ${form.value.precio}`,
    cupo: String(form.value.cupo),
    desc: `${form.value.descuento}%`,
    vence: form.value.vencimiento
  })
  alertMsg.value = '✓ Paquete promocional publicado con éxito.'
  setTimeout(() => alertMsg.value = '', 3000)
}
</script>

<template>
  <FrameShell
    role="Comercio"
    roleKey="c"
    pillStyle="yel"
    eyebrow="PROMOCIONES"
    title="Experiencias promocionales"
    subtitle="Crea y edita paquetes con descuento."
  >
    <div v-if="alertMsg" class="ban">
      {{ alertMsg }}
    </div>

    <div class="g2 l2">
      <!-- Left: Lista de Experiencias -->
      <div class="c" style="padding: 0; overflow: hidden;">
        <table>
          <thead>
            <tr>
              <th>Título</th>
              <th>Precio</th>
              <th>Cupo</th>
              <th>Desc.</th>
              <th>Vence</th>
              <th style="text-align: right; padding-right: 14px;">Acc.</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="e in experiencias" :key="e.id">
              <td><b>{{ e.titulo }}</b></td>
              <td>{{ e.precio }}</td>
              <td>{{ e.cupo }}</td>
              <td><span class="chip y">{{ e.desc }}</span></td>
              <td>{{ e.vence }}</td>
              <td style="text-align: right; padding-right: 14px;">
                <span style="cursor: pointer; margin-right: 8px;">✎</span>
                <span style="cursor: pointer; color: #C70D0E;" @click="experiencias = experiencias.filter(i => i.id !== e.id)">🗑</span>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <!-- Right: Formulario Nueva Experiencia -->
      <div class="c">
        <h3>Nueva experiencia</h3>
        <form @submit.prevent="publicar">
          <div class="f">
            <div class="s2">
              <label>Título *</label>
              <input v-model="form.titulo" type="text" placeholder="Sabores del Cacao" required />
            </div>

            <div class="s2">
              <label>Descripción</label>
              <textarea v-model="form.descripcion" rows="3"></textarea>
            </div>

            <div>
              <label>Fecha de activación *</label>
              <input v-model="form.activacion" type="date" required />
            </div>

            <div>
              <label>Fecha de vencimiento *</label>
              <input v-model="form.vencimiento" type="date" required />
            </div>

            <div>
              <label>Precio total (Bs.)</label>
              <input v-model.number="form.precio" type="number" />
            </div>

            <div>
              <label>Cupo máximo (≥1)</label>
              <input v-model.number="form.cupo" type="number" min="1" />
            </div>

            <div>
              <label>Descuento (%)</label>
              <input v-model.number="form.descuento" type="number" />
            </div>

            <div>
              <label>Código promocional</label>
              <input v-model="form.codigo" type="text" placeholder="CACAO15" />
            </div>

            <div>
              <label>Ruta</label>
              <select v-model="form.ruta">
                <option>Ruta del Cacao</option>
                <option>Ruta Colonial</option>
                <option>Camino Ávila</option>
              </select>
            </div>

            <div>
              <label>Guía</label>
              <select v-model="form.guia">
                <option>M. Rojas</option>
                <option>L. Pérez</option>
                <option>A. Díaz</option>
              </select>
            </div>
          </div>

          <p style="font-size: 12px; color: #8a6a52; margin-top: 8px;">
            Vencimiento posterior a la activación.
          </p>

          <div class="row end">
            <button type="submit" class="btn y">Publicar</button>
          </div>
        </form>
      </div>
    </div>
  </FrameShell>
</template>
