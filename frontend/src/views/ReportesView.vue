<script setup>
import { ref } from 'vue'
import FrameShell from '../components/FrameShell.vue'

const props = defineProps({
  rol_actual: { type: String, default: 'Institución' },
  clave_rol_actual: { type: String, default: 'i' }
})

const emit = defineEmits(['navegar', 'cambiar_rol', 'cerrar_sesion'])

const reporte_seleccionado_id = ref('r1')

const lista_reportes_disponibles = [
  { id: 'r1', etiqueta: 'R1 · Visitas' },
  { id: 'r2', etiqueta: 'R2 · Transporte' },
  { id: 'r3', etiqueta: 'R3 · Incidencias' },
  { id: 'r4', etiqueta: 'R4 · Guías' },
  { id: 'r5', etiqueta: 'R5 · Evaluaciones' },
  { id: 'r6', etiqueta: 'R6 · Comercios' },
  { id: 'r7', etiqueta: 'R7 · Actividad' }
]

function exportar_reporte_pdf_boton() {
  alert('Generando y descargando PDF del reporte...')
}

function imprimir_reporte_boton() {
  window.print()
}
</script>

<template>
  <FrameShell
    :rol_nombre="rol_actual"
    :rol_clave="clave_rol_actual"
    pestana_activa="reportes"
    ceja_texto="PANEL ANALÍTICO"
    titulo_vista="Reportes estadísticos e institucionales"
    subtitulo_vista="Monitoreo de afluencia, estado operativo e indicadores turísticos."
    @navegar="(destino) => emit('navegar', destino)"
    @cambiar_rol="emit('cambiar_rol')"
    @cerrar_sesion="emit('cerrar_sesion')"
  >
    <!-- Sub-pestañas para los 7 Reportes -->
    <div class="row" style="margin-bottom: 24px; border-bottom: 1.5px solid #eadfcb; padding-bottom: 12px; gap: 8px; flex-wrap: wrap;">
      <button
        v-for="rep in lista_reportes_disponibles"
        :key="rep.id"
        class="act"
        :style="reporte_seleccionado_id === rep.id ? 'background: #0B54B8; color: #fff; border-color: #0B54B8;' : 'padding: 8px 16px; font-size: 12.5px;'"
        @click="reporte_seleccionado_id = rep.id"
      >
        {{ rep.etiqueta }}
      </button>
    </div>

    <!-- R1: Resumen de visitas -->
    <div v-if="reporte_seleccionado_id === 'r1'">
      <div class="c" style="margin-bottom: 16px;">
        <div class="g4">
          <div><label>Desde</label><input type="date" /></div>
          <div><label>Hasta</label><input type="date" /></div>
          <div>
            <label>Institución</label>
            <select>
              <option>Fundación Patrimonio</option>
              <option>Alcaldía de Libertador</option>
            </select>
          </div>
          <div style="padding-top: 19px;">
            <button class="btn" style="width: 100%;">Generar reporte</button>
          </div>
        </div>
      </div>

      <div class="g4" style="margin-bottom: 16px;">
        <div class="c"><small>Recorridos realizados</small><div style="font-size: 30px; font-weight: 700; color: #0B54B8;">12.480</div></div>
        <div class="c"><small>Credenciales usadas</small><div style="font-size: 30px; font-weight: 700; color: #0B54B8;">7.215</div></div>
        <div class="c"><small>Tasa de canje</small><div style="font-size: 30px; font-weight: 700; color: #0B54B8;">58 %</div></div>
        <div class="c"><small>Hito más visitado</small><div style="font-size: 30px; font-weight: 700; color: #0B54B8;">Panteón</div></div>
      </div>

      <div class="g2">
        <div class="c" style="padding: 0; overflow: hidden;">
          <div style="padding: 16px 20px 8px;"><h3 style="margin: 0;">Detalle por hito</h3></div>
          <table>
            <thead><tr><th>Hito</th><th>Recorridos</th><th>Credenciales usadas</th></tr></thead>
            <tbody>
              <tr><td><b>Panteón Nacional</b></td><td>4.120</td><td>2.980</td></tr>
              <tr><td><b>Casa Natal</b></td><td>3.050</td><td>1.900</td></tr>
              <tr><td><b>Plaza Bolívar</b></td><td>2.870</td><td>1.450</td></tr>
              <tr><td><b>Teleférico Warairarepano</b></td><td>1.540</td><td>620</td></tr>
              <tr><td><b>Mercado de Chacao</b></td><td>900</td><td>265</td></tr>
            </tbody>
          </table>
        </div>

        <div class="c">
          <h3>Recorridos por hito</h3>
          <div class="row" style="margin: 12px 0;">
            <span style="width: 170px;">Panteón Nacional</span>
            <div style="flex: 1;"><div class="bx" style="width: 100%; height: 14px;"></div></div>
            <b style="width: 50px; text-align: right;">4.120</b>
          </div>
          <div class="row" style="margin: 12px 0;">
            <span style="width: 170px;">Casa Natal</span>
            <div style="flex: 1;"><div class="bx" style="width: 74%; height: 14px;"></div></div>
            <b style="width: 50px; text-align: right;">3.050</b>
          </div>
          <div class="row" style="margin: 12px 0;">
            <span style="width: 170px;">Plaza Bolívar</span>
            <div style="flex: 1;"><div class="bx" style="width: 70%; height: 14px;"></div></div>
            <b style="width: 50px; text-align: right;">2.870</b>
          </div>
          <div class="row" style="margin: 12px 0;">
            <span style="width: 170px;">Teleférico</span>
            <div style="flex: 1;"><div class="bx" style="width: 37%; height: 14px;"></div></div>
            <b style="width: 50px; text-align: right;">1.540</b>
          </div>
          <div class="row" style="margin: 12px 0;">
            <span style="width: 170px;">Mercado Chacao</span>
            <div style="flex: 1;"><div class="bx" style="width: 22%; height: 14px;"></div></div>
            <b style="width: 50px; text-align: right;">900</b>
          </div>
        </div>
      </div>
    </div>

    <!-- R2: Paradas y transporte -->
    <div v-else-if="reporte_seleccionado_id === 'r2'">
      <div class="c" style="margin-bottom: 16px;">
        <div class="g4">
          <div><label>Modalidad</label><select><option>Todas</option><option>Metro</option><option>Autobús</option><option>Teleférico</option></select></div>
          <div><label>Estado</label><select><option>Todos</option><option>Activa</option><option>Mantenimiento</option></select></div>
          <div><label>Estado federal</label><select><option>Todos</option><option>Dist. Capital</option><option>Miranda</option></select></div>
          <div style="padding-top: 19px;"><button class="btn" style="width: 100%;">Generar reporte</button></div>
        </div>
      </div>

      <div class="g4" style="margin-bottom: 16px;">
        <div class="c"><small>Activas</small><div style="font-size: 30px; font-weight: 700; color: #1e7a3a;">38</div></div>
        <div class="c"><small>En mantenimiento</small><div style="font-size: 30px; font-weight: 700; color: #8a5a00;">6</div></div>
        <div class="c"><small>Fuera de servicio</small><div style="font-size: 30px; font-weight: 700; color: #C70D0E;">4</div></div>
        <div class="c"><small>Con vía cerrada</small><div style="font-size: 30px; font-weight: 700; color: #C70D0E;">3</div></div>
      </div>

      <div class="c" style="padding: 0; overflow: hidden;">
        <table>
          <thead><tr><th>Código</th><th>Parada</th><th>Modalidad</th><th>Estado</th><th>Frec.</th><th>Equipamiento</th><th>Vía · estado</th></tr></thead>
          <tbody>
            <tr><td><b>MTR-014</b></td><td>Metro Capitolio</td><td>Metro</td><td><span class="chip g">Activa</span></td><td>5 min</td><td><span class="chip">Techo</span><span class="chip">Taquilla</span><span class="chip">Vigilancia</span></td><td>Av. Urdaneta <span class="chip g">Operativa</span></td></tr>
            <tr><td><b>BUS-221</b></td><td>Parada Altamira</td><td>Autobús</td><td><span class="chip g">Activa</span></td><td>10 min</td><td><span class="chip">Techo</span><span class="chip">Iluminación</span></td><td>Av. Luis Roche <span class="chip g">Operativa</span></td></tr>
            <tr><td><b>TLF-002</b></td><td>Teleférico Mariperez</td><td>Cable</td><td><span class="chip y">Mantenim.</span></td><td>15 min</td><td><span class="chip">Taquilla</span><span class="chip">Estacionamiento</span></td><td>Av. Boyacá <span class="chip g">Operativa</span></td></tr>
            <tr><td><b>EMB-007</b></td><td>Embarcadero Mochima</td><td>Lacustre</td><td><span class="chip r">Fuera serv.</span></td><td>30 min</td><td><span class="chip">Iluminación</span></td><td>Muelle Norte <span class="chip r">Cierre total</span></td></tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- R3: Incidencias por zona -->
    <div v-else-if="reporte_seleccionado_id === 'r3'">
      <div class="c" style="margin-bottom: 16px;">
        <div class="g4">
          <div><label>Estado</label><select><option>Todos</option><option>Distrito Capital</option><option>Miranda</option><option>Mérida</option></select></div>
          <div><label>Severidad</label><select><option>Todas</option><option>Bajo</option><option>Medio</option><option>Crítico</option></select></div>
          <div><label>Municipio</label><select><option>Todos</option><option>Libertador</option><option>Sucre</option></select></div>
          <div style="padding-top: 19px;"><button class="btn" style="width: 100%;">Generar reporte</button></div>
        </div>
      </div>

      <div class="g4" style="margin-bottom: 16px;">
        <div class="c"><small>Incidencias activas</small><div style="font-size: 30px; font-weight: 700; color: #0B54B8;">24</div></div>
        <div class="c"><small>Críticas</small><div style="font-size: 30px; font-weight: 700; color: #C70D0E;">5</div></div>
        <div class="c"><small>Medias</small><div style="font-size: 30px; font-weight: 700; color: #8a5a00;">11</div></div>
        <div class="c"><small>Bajas</small><div style="font-size: 30px; font-weight: 700; color: #0B54B8;">8</div></div>
      </div>

      <div class="c" style="padding: 0; overflow: hidden;">
        <table>
          <thead><tr><th>Estado</th><th>Municipio</th><th>Parroquia</th><th>Lugar afectado</th><th>Severidad</th><th>Resolución est.</th></tr></thead>
          <tbody>
            <tr><td>Distrito Capital</td><td>Libertador</td><td>Altagracia</td><td><b>Panteón Nacional</b></td><td><span class="chip y">Medio</span></td><td>12/11/2026</td></tr>
            <tr><td>Distrito Capital</td><td>Libertador</td><td>Catedral</td><td><b>Casa Natal (restauración)</b></td><td><span class="chip">Bajo</span></td><td>30/11/2026</td></tr>
            <tr><td>Miranda</td><td>Sucre</td><td>Petare</td><td><b>Escalinatas de Petare</b></td><td><span class="chip r">Crítico</span></td><td>10/11/2026</td></tr>
            <tr><td>Miranda</td><td>Chacao</td><td>Chacao</td><td><b>Av. Francisco de Miranda</b></td><td><span class="chip y">Medio</span></td><td>08/11/2026</td></tr>
            <tr><td>Mérida</td><td>Libertador</td><td>Milla</td><td><b>Sendero Los Nevados (derrumbe)</b></td><td><span class="chip r">Crítico</span></td><td>20/11/2026</td></tr>
            <tr><td>Falcón</td><td>Miranda</td><td>San Antonio</td><td><b>Calle Zamora</b></td><td><span class="chip">Bajo</span></td><td>15/11/2026</td></tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- R4: Guías por zona -->
    <div v-else-if="reporte_seleccionado_id === 'r4'">
      <div class="c" style="margin-bottom: 16px;">
        <div class="g4">
          <div><label>Zona</label><select><option>Todas</option><option>Dist. Capital</option><option>Mérida</option><option>Bolívar</option></select></div>
          <div><label>Idioma</label><select><option>Todos</option><option>Español</option><option>Inglés</option><option>Portugués</option></select></div>
          <div><label>Especialidad</label><select><option>Todas</option><option>Historia</option><option>Ecoturismo</option></select></div>
          <div style="padding-top: 19px;"><button class="btn" style="width: 100%;">Generar reporte</button></div>
        </div>
      </div>

      <div class="c" style="padding: 0; overflow: hidden;">
        <table>
          <thead><tr><th>Zona</th><th>Guía</th><th>Idiomas</th><th>Especialidades</th><th>Años</th><th>Tarifa/h</th></tr></thead>
          <tbody>
            <tr><td>Dist. Capital</td><td><b>Ana Díaz</b></td><td>Español, Inglés</td><td>Historia colonial</td><td>8</td><td>Bs. 25</td></tr>
            <tr><td>Dist. Capital</td><td><b>Luis Pérez</b></td><td>Español, Francés</td><td>Arte urbano</td><td>5</td><td>Bs. 20</td></tr>
            <tr><td>Mérida</td><td><b>Carmen Rojas</b></td><td>Español, Inglés, Portugués</td><td>Ecoturismo, trekking</td><td>12</td><td>Bs. 30</td></tr>
            <tr><td>Bolívar</td><td><b>Wilmer Gómez</b></td><td>Español, Pemón</td><td>Tepuyes y cultura indígena</td><td>15</td><td>Bs. 35</td></tr>
            <tr><td>Sucre</td><td><b>María Salazar</b></td><td>Español, Inglés</td><td>Ruta del Cacao</td><td>6</td><td>Bs. 22</td></tr>
            <tr><td>Falcón</td><td><b>José Ramírez</b></td><td>Español, Holandés</td><td>Patrimonio colonial</td><td>9</td><td>Bs. 24</td></tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- R5: Evaluaciones -->
    <div v-else-if="reporte_seleccionado_id === 'r5'">
      <div class="c" style="margin-bottom: 16px;">
        <div class="g4">
          <div><label>Tipo</label><select><option>Ruta</option><option>Hito</option></select></div>
          <div><label>Elemento</label><select><option>Ruta Colonial</option><option>Ruta del Cacao</option><option>Panteón Nacional</option></select></div>
          <div><label>Desde</label><input type="date" /></div>
          <div style="padding-top: 19px;"><button class="btn r" style="width: 100%;">Generar reporte</button></div>
        </div>
      </div>

      <div class="g4" style="margin-bottom: 16px;">
        <div class="c"><small>Promedio general</small><div style="font-size: 30px; font-weight: 700; color: #C70D0E;">4,5 ★</div></div>
        <div class="c"><small>Seguridad percibida</small><div style="font-size: 30px; font-weight: 700; color: #C70D0E;">4,2 ★</div></div>
        <div class="c"><small>Reseñas</small><div style="font-size: 30px; font-weight: 700; color: #C70D0E;">86</div></div>
        <div class="c"><small>Verificadas</small><div style="font-size: 30px; font-weight: 700; color: #1e7a3a;">100 %</div></div>
      </div>

      <div class="g2">
        <div class="c">
          <h3>Distribución de estrellas</h3>
          <div class="row" style="margin: 10px 0;"><span style="width: 100px;">5 estrellas</span><div style="flex:1"><div class="bx" style="width: 70%; height: 14px;"></div></div><b>60</b></div>
          <div class="row" style="margin: 10px 0;"><span style="width: 100px;">4 estrellas</span><div style="flex:1"><div class="bx" style="width: 20%; height: 14px;"></div></div><b>17</b></div>
          <div class="row" style="margin: 10px 0;"><span style="width: 100px;">3 estrellas</span><div style="flex:1"><div class="bx" style="width: 6%; height: 14px;"></div></div><b>5</b></div>
          <div class="row" style="margin: 10px 0;"><span style="width: 100px;">2 estrellas</span><div style="flex:1"><div class="bx" style="width: 3%; height: 14px;"></div></div><b>3</b></div>
          <div class="row" style="margin: 10px 0;"><span style="width: 100px;">1 estrella</span><div style="flex:1"><div class="bx" style="width: 1%; height: 14px;"></div></div><b>1</b></div>
        </div>

        <div class="c" style="padding: 0; overflow: hidden;">
          <div style="padding: 16px 20px 8px;"><h3 style="margin: 0;">Por ruta</h3></div>
          <table>
            <thead><tr><th>Ruta</th><th>Promedio</th><th>Seguridad</th><th>Reseñas</th></tr></thead>
            <tbody>
              <tr><td><b>Ruta Colonial</b></td><td>4,5</td><td>4,2</td><td>86</td></tr>
              <tr><td><b>Ruta del Cacao</b></td><td>4,7</td><td>4,6</td><td>54</td></tr>
              <tr><td><b>Camino Ávila</b></td><td>4,1</td><td>3,8</td><td>41</td></tr>
              <tr><td><b>Ruta Canaima</b></td><td>4,8</td><td>4,4</td><td>37</td></tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>

    <!-- R6: Comercios aliados -->
    <div v-else-if="reporte_seleccionado_id === 'r6'">
      <div class="c" style="margin-bottom: 16px;">
        <div class="g4">
          <div><label>Zona</label><select><option>Todas</option><option>Caracas</option><option>Miranda</option><option>Bolívar</option></select></div>
          <div><label>Categoría</label><select><option>Todas</option><option>Gastronómico</option><option>Artesanía</option><option>Alquiler de equipos</option><option>Sanitario</option></select></div>
          <div><label>Ruta</label><select><option>Todas</option><option>Ruta Colonial</option><option>Camino Ávila</option></select></div>
          <div style="padding-top: 19px;"><button class="btn" style="width: 100%;">Generar reporte</button></div>
        </div>
      </div>

      <div class="c" style="padding: 0; overflow: hidden;">
        <table>
          <thead><tr><th>Zona del hito</th><th>Ruta</th><th>Razón social</th><th>Categoría</th><th>Horario</th><th>Aforo</th></tr></thead>
          <tbody>
            <tr><td>Caracas · Altagracia</td><td>Ruta Colonial</td><td><b>Café El Samán, C.A.</b></td><td><span class="chip">Gastronómico</span></td><td>8:00–18:00</td><td>40</td></tr>
            <tr><td>Caracas · Catedral</td><td>Ruta Colonial</td><td><b>Artesanías La Candelaria, C.A.</b></td><td><span class="chip">Artesanía</span></td><td>9:00–17:00</td><td>25</td></tr>
            <tr><td>Miranda · Chacao</td><td>Camino Ávila</td><td><b>Ávila Bikes, C.A.</b></td><td><span class="chip">Alquiler</span></td><td>7:00–17:00</td><td>30</td></tr>
            <tr><td>Sucre · Cumaná</td><td>Ruta del Cacao</td><td><b>Chocolates del Golfo, C.A.</b></td><td><span class="chip">Gastronómico</span></td><td>10:00–20:00</td><td>60</td></tr>
            <tr><td>Bolívar · Canaima</td><td>Ruta Canaima</td><td><b>Posada Kavak, C.A.</b></td><td><span class="chip">Gastronómico</span></td><td>6:00–21:00</td><td>45</td></tr>
            <tr><td>Mérida · Milla</td><td>Ruta Andina</td><td><b>Farmacia Sierra Nevada, C.A.</b></td><td><span class="chip">Sanitario</span></td><td>24 h</td><td>20</td></tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- R7: Actividad de rutas -->
    <div v-else-if="reporte_seleccionado_id === 'r7'">
      <div class="c" style="margin-bottom: 16px;">
        <div class="g4">
          <div><label>Desde</label><input type="date" /></div>
          <div><label>Hasta</label><input type="date" /></div>
          <div><label>Ruta</label><select><option>Todas</option><option>Colonial</option><option>Cacao</option></select></div>
          <div style="padding-top: 19px;"><button class="btn" style="width: 100%;">Generar reporte</button></div>
        </div>
      </div>

      <div class="g4" style="margin-bottom: 16px;">
        <div class="c"><small>Recorridos iniciados</small><div style="font-size: 30px; font-weight: 700; color: #0B54B8;">8.200</div></div>
        <div class="c"><small>Finalizados</small><div style="font-size: 30px; font-weight: 700; color: #0B54B8;">6.594</div></div>
        <div class="c"><small>Tasa de éxito</small><div style="font-size: 30px; font-weight: 700; color: #1e7a3a;">80 %</div></div>
        <div class="c"><small>Ruta más popular</small><div style="font-size: 30px; font-weight: 700; color: #0B54B8;">Colonial</div></div>
      </div>

      <div class="g2">
        <div class="c" style="padding: 0; overflow: hidden;">
          <div style="padding: 16px 20px 8px;"><h3 style="margin: 0;">Por ruta</h3></div>
          <table>
            <thead><tr><th>Ruta</th><th>Iniciados</th><th>Finalizados</th><th>% completan</th></tr></thead>
            <tbody>
              <tr><td><b>Ruta Colonial</b></td><td>3.420</td><td>3.011</td><td>88 %</td></tr>
              <tr><td><b>Camino Ávila</b></td><td>2.180</td><td>1.526</td><td>70 %</td></tr>
              <tr><td><b>Ruta del Cacao</b></td><td>1.640</td><td>1.443</td><td>88 %</td></tr>
              <tr><td><b>Ruta Canaima</b></td><td>960</td><td>614</td><td>64 %</td></tr>
            </tbody>
          </table>
        </div>

        <div class="c">
          <h3>Hitos más visitados</h3>
          <div class="row" style="margin: 12px 0;"><span style="width: 170px;">Panteón Nacional</span><div style="flex:1"><div class="bx" style="width: 100%; height: 14px;"></div></div><b>4.120</b></div>
          <div class="row" style="margin: 12px 0;"><span style="width: 170px;">Casa Natal</span><div style="flex:1"><div class="bx" style="width: 74%; height: 14px;"></div></div><b>3.050</b></div>
          <div class="row" style="margin: 12px 0;"><span style="width: 170px;">Plaza Bolívar</span><div style="flex:1"><div class="bx" style="width: 70%; height: 14px;"></div></div><b>2.870</b></div>
          <div class="row" style="margin: 12px 0;"><span style="width: 170px;">Mural de Cruz-Diez</span><div style="flex:1"><div class="bx" style="width: 45%; height: 14px;"></div></div><b>1.850</b></div>
        </div>
      </div>
    </div>

    <div class="row end" style="margin-top: 24px;">
      <button class="btn o" @click="imprimir_reporte_boton">Imprimir</button>
      <button class="btn" @click="exportar_reporte_pdf_boton">Exportar PDF</button>
    </div>
  </FrameShell>
</template>
