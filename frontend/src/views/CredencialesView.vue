<script setup>
import { ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'

const props = defineProps({
  role: { type: String, default: 'Visitante' },
  roleKey: { type: String, default: 'v' }
})

const emit = defineEmits(['navigate', 'change-role', 'logout'])

const compra = ref({
  hito: 'Panteón Nacional',
  fecha: '',
  beneficiarios: 2,
  precioUnitario: 20
})

const activeCredencial = ref({
  codigo: 'RV-8K42-PQ7X',
  hito: 'Panteón Nacional',
  beneficiarios: 2,
  estado: 'Emitido'
})

const codigoCanje = ref('RV-8K42-PQ7X')
const validacionMsg = ref('✓ Credencial auténtica · 2 beneficiarios')
const validacionSuccess = ref(true)

function comprar() {
  const code = `RV-${Math.floor(10 + Math.random() * 89)}K${Math.floor(10 + Math.random() * 89)}-PQ${Math.floor(10 + Math.random() * 89)}`
  activeCredencial.value = {
    codigo: code,
    hito: compra.value.hito,
    beneficiarios: compra.value.beneficiarios,
    estado: 'Emitido'
  }
  codigoCanje.value = code
  validacionMsg.value = ''
}

function canjear() {
  if (codigoCanje.value.trim().toUpperCase() === activeCredencial.value.codigo) {
    activeCredencial.value.estado = 'Canjeado'
    validacionMsg.value = `✓ Credencial auténtica · ${activeCredencial.value.beneficiarios} beneficiarios autorizados.`
    validacionSuccess.value = true
  } else {
    validacionMsg.value = '✕ Código de credencial no encontrado o inválido.'
    validacionSuccess.value = false
  }
}
</script>

<template>
  <FrameShell
    :role="role"
    :roleKey="roleKey"
    currentTab="servicios"
    eyebrow="ACCESOS DIGITALES"
    title="Credenciales digitales"
    subtitle="Compra, consulta tu código y canjea tu pase."
    @navigate="(target) => emit('navigate', target)"
    @change-role="emit('change-role')"
    @logout="emit('logout')"
  >
    <div class="g3">
      <!-- Col 1: Comprar -->
      <div class="c">
        <h3>Comprar</h3>
        <div style="margin-bottom: 12px;">
          <label>Hito o servicio</label>
          <select v-model="compra.hito">
            <option>Panteón Nacional</option>
            <option>Parque Canaima</option>
            <option>Teleférico Warairarepano</option>
          </select>
        </div>
        <div style="margin-bottom: 12px;">
          <label>Fecha y hora</label>
          <input v-model="compra.fecha" type="datetime-local" />
        </div>
        <div style="margin-bottom: 12px;">
          <label>Beneficiarios</label>
          <input v-model.number="compra.beneficiarios" type="number" min="1" />
        </div>
        <p style="font-size: 15px; margin: 16px 0;">
          <b>Monto:</b> Bs. {{ (compra.beneficiarios * compra.precioUnitario).toFixed(2) }}
        </p>
        <button class="btn" style="width: 100%;" @click="comprar">Pagar y emitir</button>
      </div>

      <!-- Col 2: Mi credencial -->
      <div class="c" style="text-align: center;">
        <h3>Mi credencial</h3>
        <div
          style="width: 150px; height: 150px; margin: 0 auto 12px; background: repeating-conic-gradient(#4A240A 0 25%, #fff 0 50%) 0 0/20px 20px; border-radius: 8px; border: 2px solid #eadfcb;"
        ></div>
        <b style="font-size: 18px; letter-spacing: .1em; display: block; margin-bottom: 4px;">
          {{ activeCredencial.codigo }}
        </b>
        <p style="color: #8a6a52; margin: 4px 0 10px;">
          {{ activeCredencial.hito }} · {{ activeCredencial.beneficiarios }} personas
        </p>
        <span :class="['chip', activeCredencial.estado === 'Emitido' ? 'g' : 'd']">
          {{ activeCredencial.estado }}
        </span>
      </div>

      <!-- Col 3: Validador (canje) -->
      <div class="c">
        <h3>Validador (canje)</h3>
        <div style="margin-bottom: 12px;">
          <label>Código</label>
          <input v-model="codigoCanje" type="text" placeholder="RV-XXXX-XXXX" />
        </div>
        <div class="ban y" style="font-size: 12px;">
          Válido solo una vez y en el horario autorizado.
        </div>
        <button class="btn y" style="width: 100%; margin-bottom: 14px;" @click="canjear">
          Canjear
        </button>
        <p
          v-if="validacionMsg"
          :style="{ color: validacionSuccess ? '#1e7a3a' : '#C70D0E', fontWeight: 600, fontSize: '13px' }"
        >
          {{ validacionMsg }}
        </p>
      </div>
    </div>
  </FrameShell>
</template>
