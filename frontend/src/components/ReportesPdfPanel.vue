<script setup>
// Reportes de Jaspersoft en PDF (Andrés). Pide al backend la lista de reportes
// que el rol puede descargar, arma los filtros de cada uno y baja el PDF.
// Para sumar un reporte basta agregarlo en backend/modulo1/reportes_pdf.py.
import { onBeforeUnmount, onMounted, reactive, ref } from 'vue'
import { listar_reportes_pdf, obtener_estados, obtener_reporte_pdf } from '../services/modulo1_api.js'

const reportes = ref([])
const estados = ref([])
const filtros = reactive({}) // clave del reporte -> { P_X: valor }
const generando = ref('') // clave del reporte que se está generando
const accion = ref('') // 'ver' o 'descargar', para el texto del botón
const visor = ref(null) // { url, titulo, nombre } del PDF abierto en pantalla
const mensaje_error = ref('')

onMounted(async () => {
  try {
    const [lista, lista_estados] = await Promise.all([listar_reportes_pdf(), obtener_estados()])
    reportes.value = lista
    estados.value = lista_estados.map((e) => e.nombre_estado)
    for (const r of lista) {
      filtros[r.clave] = Object.fromEntries(r.filtros.map((f) => [f.nombre, f.tipo === 'booleano' ? false : '']))
    }
  } catch (e) {
    mensaje_error.value = `No se pudieron cargar los reportes PDF: ${e.message}`
  }
})

function limpiar(reporte) {
  for (const f of reporte.filtros) {
    filtros[reporte.clave][f.nombre] = f.tipo === 'booleano' ? false : ''
  }
}

function valores_para_enviar(reporte) {
  const valores = { ...filtros[reporte.clave] }
  for (const f of reporte.filtros) {
    if (f.tipo === 'booleano') valores[f.nombre] = valores[f.nombre] ? 'true' : ''
  }
  return valores
}

function nombre_archivo(reporte) {
  const hoy = new Date().toLocaleDateString('en-CA') // AAAA-MM-DD
  return `${reporte.clave} ${reporte.titulo} ${hoy}.pdf`
}

function guardar(url, nombre) {
  const enlace = document.createElement('a')
  enlace.href = url
  enlace.download = nombre
  document.body.appendChild(enlace)
  enlace.click()
  enlace.remove()
}

function cerrar_visor() {
  if (visor.value) URL.revokeObjectURL(visor.value.url)
  visor.value = null
}

// tipo: 'ver' abre el PDF en la pantalla; 'descargar' lo guarda directo
async function generar(reporte, tipo) {
  mensaje_error.value = ''
  generando.value = reporte.clave
  accion.value = tipo
  try {
    const archivo = await obtener_reporte_pdf(reporte.clave, valores_para_enviar(reporte))
    const url = URL.createObjectURL(archivo)
    if (tipo === 'ver') {
      cerrar_visor()
      visor.value = { url, titulo: `${reporte.clave} · ${reporte.titulo}`, nombre: nombre_archivo(reporte) }
    } else {
      guardar(url, nombre_archivo(reporte))
      setTimeout(() => URL.revokeObjectURL(url), 1000)
    }
  } catch (e) {
    mensaje_error.value = `${reporte.titulo}: ${e.message}`
  } finally {
    generando.value = ''
  }
}

onBeforeUnmount(cerrar_visor)
</script>

<template>
  <section v-if="reportes.length || mensaje_error" class="c no-print reportes-pdf">
    <h3>Reportes en PDF</h3>
    <p class="sub-pdf">Generados con Jaspersoft. Los filtros vacíos incluyen todo.</p>

    <div v-if="mensaje_error" class="error-pdf">{{ mensaje_error }}</div>

    <div class="lista-pdf">
      <form
        v-for="r in reportes"
        :key="r.clave"
        class="reporte-pdf"
        @submit.prevent="generar(r, 'descargar')"
      >
        <div class="cabecera-pdf">
          <span class="clave-pdf">{{ r.clave }}</span>
          <div>
            <strong>{{ r.titulo }}</strong>
            <div class="desc-pdf">{{ r.descripcion }}</div>
          </div>
        </div>

        <div class="filtros-pdf">
          <div v-for="f in r.filtros" :key="f.nombre" :class="{ 'filtro-check': f.tipo === 'booleano' }">
            <template v-if="f.tipo === 'booleano'">
              <label class="check-pdf">
                <input v-model="filtros[r.clave][f.nombre]" type="checkbox" />
                {{ f.etiqueta }}
              </label>
            </template>
            <template v-else>
              <label>{{ f.etiqueta }}</label>
              <input v-if="f.tipo === 'fecha'" v-model="filtros[r.clave][f.nombre]" type="date" />
              <select v-else-if="f.tipo === 'estado'" v-model="filtros[r.clave][f.nombre]">
                <option value="">Todos</option>
                <option v-for="e in estados" :key="e" :value="e">{{ e }}</option>
              </select>
              <select v-else-if="f.tipo === 'opciones'" v-model="filtros[r.clave][f.nombre]">
                <option value="">Todos</option>
                <option v-for="o in f.opciones" :key="o" :value="o">{{ o.charAt(0).toUpperCase() + o.slice(1) }}</option>
              </select>
              <input v-else v-model="filtros[r.clave][f.nombre]" type="text" placeholder="Todos" maxlength="100" />
            </template>
          </div>
        </div>

        <div class="acciones-pdf">
          <button type="button" class="act" :disabled="generando === r.clave" @click="limpiar(r)">Limpiar</button>
          <button type="button" class="btn o" :disabled="!!generando" @click="generar(r, 'ver')">
            {{ generando === r.clave && accion === 'ver' ? 'Generando PDF…' : '👁 Ver' }}
          </button>
          <button type="submit" class="btn r" :disabled="!!generando">
            {{ generando === r.clave && accion === 'descargar' ? 'Generando PDF…' : '⬇ Descargar PDF' }}
          </button>
        </div>
      </form>
    </div>
  </section>

  <!-- Visor del PDF dentro de la app -->
  <Teleport to="body">
    <div v-if="visor" class="visor-fondo" @click.self="cerrar_visor">
      <div class="visor-caja">
        <div class="visor-barra">
          <strong>{{ visor.titulo }}</strong>
          <div class="visor-botones">
            <button type="button" class="btn r" @click="guardar(visor.url, visor.nombre)">⬇ Descargar</button>
            <button type="button" class="act" @click="cerrar_visor">✕ Cerrar</button>
          </div>
        </div>
        <iframe :src="visor.url" :title="visor.titulo" class="visor-pdf"></iframe>
      </div>
    </div>
  </Teleport>
</template>

<style scoped>
.reportes-pdf {
  padding: 18px;
  margin-bottom: 20px;
}
.sub-pdf {
  margin: 2px 0 14px;
  font-size: 13px;
  color: #7c6a58;
}
.lista-pdf {
  display: flex;
  flex-direction: column;
  gap: 14px;
}
.reporte-pdf {
  border: 1px solid #ece4d8;
  border-radius: 10px;
  padding: 14px;
  background: #fffdf9;
}
.cabecera-pdf {
  display: flex;
  gap: 12px;
  align-items: flex-start;
  margin-bottom: 12px;
}
.clave-pdf {
  background: #0b54b8;
  color: #fff;
  font-weight: 800;
  font-size: 12px;
  padding: 4px 8px;
  border-radius: 6px;
}
.desc-pdf {
  font-size: 12.5px;
  color: #7c6a58;
  margin-top: 2px;
}
.filtros-pdf {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(170px, 1fr));
  gap: 12px;
  align-items: end;
}
.filtro-check {
  padding-bottom: 8px;
}
.check-pdf {
  display: flex;
  align-items: center;
  gap: 8px;
  cursor: pointer;
}
.check-pdf input {
  width: auto;
}
.acciones-pdf {
  display: flex;
  justify-content: flex-end;
  gap: 8px;
  margin-top: 12px;
}
.visor-fondo {
  position: fixed;
  inset: 0;
  background: rgba(20, 14, 8, 0.55);
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 24px;
  z-index: 1000;
}
.visor-caja {
  background: #fff;
  border-radius: 12px;
  width: min(1200px, 100%);
  height: 100%;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  box-shadow: 0 12px 40px rgba(0, 0, 0, 0.3);
}
.visor-barra {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 12px;
  padding: 12px 16px;
  border-bottom: 1px solid #ece4d8;
}
.visor-botones {
  display: flex;
  gap: 8px;
}
.visor-pdf {
  flex: 1;
  width: 100%;
  border: none;
}
.error-pdf {
  background: #fdecec;
  border: 1px solid #f5b5b5;
  color: #9e1c1c;
  padding: 10px 14px;
  border-radius: 8px;
  font-size: 13px;
  margin-bottom: 12px;
}
</style>
