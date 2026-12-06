<script setup>
import { computed } from 'vue'

const props = defineProps({
  page: { type: Number, required: true },
  pageSize: { type: Number, required: true },
  totalItems: { type: Number, required: true },
  totalPages: { type: Number, required: true },
  startItem: { type: Number, required: true },
  endItem: { type: Number, required: true },
  pageSizeOptions: { type: Array, default: () => [5, 10, 20] },
})

const emit = defineEmits(['update:page', 'update:pageSize'])

const paginasVisibles = computed(() => {
  const total = props.totalPages
  const actual = props.page
  if (total <= 7) {
    return Array.from({ length: total }, (_, i) => i + 1)
  }
  const rango = new Set([1, total, actual, actual - 1, actual + 1])
  const ordenadas = [...rango].filter((n) => n >= 1 && n <= total).sort((a, b) => a - b)
  const resultado = []
  for (let i = 0; i < ordenadas.length; i += 1) {
    if (i > 0 && ordenadas[i] - ordenadas[i - 1] > 1) {
      resultado.push('...')
    }
    resultado.push(ordenadas[i])
  }
  return resultado
})

function irAPagina(p) {
  if (typeof p !== 'number') return
  if (p < 1 || p > props.totalPages || p === props.page) return
  emit('update:page', p)
}

function cambiarTamano(event) {
  const nuevo = Number(event.target.value)
  if (!Number.isNaN(nuevo) && nuevo > 0) {
    emit('update:pageSize', nuevo)
  }
}
</script>

<template>
  <div class="tp-bar no-print">
    <div class="tp-resumen">
      <template v-if="totalItems > 0">
        Mostrando <strong>{{ startItem }}–{{ endItem }}</strong> de <strong>{{ totalItems }}</strong> registros
      </template>
      <template v-else>
        Mostrando <strong>0</strong> registros
      </template>
    </div>

    <div class="tp-controles">
      <label class="tp-size-label">
        <span>Filas:</span>
        <select class="tp-select" :value="pageSize" @change="cambiarTamano">
          <option v-for="opt in pageSizeOptions" :key="opt" :value="opt">{{ opt }}</option>
        </select>
      </label>

      <div class="tp-nav">
        <button
          type="button"
          class="tp-btn"
          :disabled="page <= 1"
          @click="irAPagina(page - 1)"
        >
          Anterior
        </button>

        <template v-for="(item, idx) in paginasVisibles" :key="`${item}-${idx}`">
          <span v-if="item === '...'" class="tp-ellipsis">…</span>
          <button
            v-else
            type="button"
            class="tp-btn tp-num"
            :class="{ active: item === page }"
            @click="irAPagina(item)"
          >
            {{ item }}
          </button>
        </template>

        <button
          type="button"
          class="tp-btn"
          :disabled="page >= totalPages"
          @click="irAPagina(page + 1)"
        >
          Siguiente
        </button>
      </div>
    </div>
  </div>
</template>

<style scoped>
.tp-bar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  flex-wrap: wrap;
  gap: 12px;
  padding: 12px 16px;
  border-top: 1px solid #efe7dc;
  background: #fcfaf6;
  font-size: 12px;
  color: #6b4e3d;
}
.tp-resumen strong {
  color: #4A240A;
}
.tp-controles {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 12px;
}
.tp-size-label {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  margin: 0;
  font-size: 12px;
  font-weight: 600;
  color: #6b4e3d;
}
.tp-select {
  width: auto !important;
  min-width: 58px;
  padding: 4px 8px !important;
  font-size: 12px !important;
  border: 1px solid #dccbb6;
  border-radius: 6px;
  background: #fff;
  color: #4A240A;
}
.tp-nav {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  flex-wrap: wrap;
}
.tp-btn {
  background: #fff;
  border: 1px solid #dccbb6;
  color: #4A240A;
  border-radius: 6px;
  padding: 5px 10px;
  font-size: 12px;
  font-weight: 600;
  cursor: pointer;
  transition: background 0.15s ease, border-color 0.15s ease;
}
.tp-btn:hover:not(:disabled) {
  background: #f5efe6;
  border-color: #bfa588;
}
.tp-btn:disabled {
  opacity: 0.45;
  cursor: not-allowed;
}
.tp-num {
  min-width: 30px;
  padding: 5px 8px;
}
.tp-btn.active {
  background: #0B54B8;
  border-color: #0B54B8;
  color: #fff;
}
.tp-ellipsis {
  padding: 0 4px;
  color: #8a6a52;
}
</style>
