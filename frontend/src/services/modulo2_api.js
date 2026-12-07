/**
 * modulo2_api.js
 * Servicio de llamadas HTTP al backend FastAPI - Módulo 2: Rutas Turísticas
 * Todas las funciones usan nombres en español snake_case
 */

const URL_BASE = 'http://127.0.0.1:8000/api'

// ---------------------------------------------------------------------------
// Función auxiliar de petición
// ---------------------------------------------------------------------------
async function peticion_api(metodo, ruta, cuerpo = null) {
  const headers = { 'Content-Type': 'application/json' }
  const token = localStorage.getItem('rv_access_token')
  if (token) {
    headers.Authorization = `Bearer ${token}`
  }
  const opciones = {
    method: metodo,
    headers
  }
  if (cuerpo !== null) {
    opciones.body = JSON.stringify(cuerpo)
  }
  const respuesta = await fetch(`${URL_BASE}${ruta}`, opciones)
  if (!respuesta.ok) {
    const error_datos = await respuesta.json().catch(() => ({}))
    throw new Error(error_datos.detail || `Error ${respuesta.status}`)
  }
  return respuesta.json()
}

// ===========================================================================
// HEALTH CHECK
// ===========================================================================
export async function verificar_salud_backend() {
  return peticion_api('GET', '/health')
}

// ===========================================================================
// RUTAS FIJAS
// ===========================================================================
export async function obtener_rutas_fijas() {
  return peticion_api('GET', '/rutas-fijas')
}
export async function crear_ruta_fija(datos_ruta) {
  return peticion_api('POST', '/rutas-fijas', datos_ruta)
}
export async function actualizar_ruta_fija(id_ruta, datos_ruta) {
  return peticion_api('PUT', `/rutas-fijas/${id_ruta}`, datos_ruta)
}
export async function eliminar_ruta_fija(id_ruta) {
  return peticion_api('DELETE', `/rutas-fijas/${id_ruta}`)
}
export async function adscribir_guia_ruta_fija(id_ruta, nombre_guia) {
  return peticion_api('POST', `/rutas-fijas/${id_ruta}/adscribir-guia`, { nombre_guia })
}
export async function desvincular_guia_ruta_fija(id_ruta, nombre_guia) {
  return peticion_api('POST', `/rutas-fijas/${id_ruta}/desvincular-guia`, { nombre_guia })
}
export async function buscar_rutas_por_elemento(elemento) {
  return peticion_api('GET', `/rutas/buscar-por-elemento?elemento=${encodeURIComponent(elemento)}`)
}

// ===========================================================================
// RUTAS DINÁMICAS
// ===========================================================================
export async function obtener_rutas_dinamicas() {
  return peticion_api('GET', '/rutas-dinamicas')
}
export async function crear_ruta_dinamica(datos_ruta) {
  return peticion_api('POST', '/rutas-dinamicas', datos_ruta)
}
export async function actualizar_ruta_dinamica(id_ruta, datos_ruta) {
  return peticion_api('PUT', `/rutas-dinamicas/${id_ruta}`, datos_ruta)
}
export async function eliminar_ruta_dinamica(id_ruta) {
  return peticion_api('DELETE', `/rutas-dinamicas/${id_ruta}`)
}

// ===========================================================================
// RECORRIDOS
// ===========================================================================
export async function obtener_recorridos() {
  return peticion_api('GET', '/recorridos')
}
export async function crear_recorrido(datos_recorrido) {
  return peticion_api('POST', '/recorridos', datos_recorrido)
}
export async function actualizar_recorrido(id_recorrido, datos_recorrido) {
  return peticion_api('PUT', `/recorridos/${id_recorrido}`, datos_recorrido)
}
export async function finalizar_recorrido(id_recorrido) {
  return peticion_api('PATCH', `/recorridos/${id_recorrido}/finalizar`)
}
export async function evaluar_recorrido_completado(id_recorrido, datos_evaluacion) {
  return peticion_api('POST', `/recorridos/${id_recorrido}/evaluar`, datos_evaluacion)
}
export async function eliminar_recorrido(id_recorrido) {
  return peticion_api('DELETE', `/recorridos/${id_recorrido}`)
}

// ===========================================================================
// VÍAS
// ===========================================================================
export async function obtener_vias() {
  return peticion_api('GET', '/vias')
}
export async function crear_via(datos_via) {
  return peticion_api('POST', '/vias', datos_via)
}
export async function actualizar_via(id_via, datos_via) {
  return peticion_api('PUT', `/vias/${id_via}`, datos_via)
}
export async function eliminar_via(id_via) {
  return peticion_api('DELETE', `/vias/${id_via}`)
}

// ===========================================================================
// PARADAS
// ===========================================================================
export async function obtener_paradas() {
  return peticion_api('GET', '/paradas')
}
export async function obtener_monitor_transbordo() {
  return peticion_api('GET', '/movilidad/monitor-transbordo')
}
export async function crear_parada(datos_parada) {
  return peticion_api('POST', '/paradas', datos_parada)
}
export async function actualizar_parada(id_parada, datos_parada) {
  return peticion_api('PUT', `/paradas/${id_parada}`, datos_parada)
}
export async function eliminar_parada(id_parada) {
  return peticion_api('DELETE', `/paradas/${id_parada}`)
}

// ===========================================================================
// INCIDENCIAS
// ===========================================================================
export async function obtener_incidencias() {
  return peticion_api('GET', '/incidencias')
}
export async function crear_incidencia(datos_incidencia) {
  return peticion_api('POST', '/incidencias', datos_incidencia)
}
export async function cambiar_estado_incidencia(id_incidencia, nuevo_estado, institucion_verificadora = null) {
  const cuerpo = { estado: nuevo_estado }
  if (institucion_verificadora) {
    cuerpo.institucion_verificadora = institucion_verificadora
  }
  return peticion_api('PATCH', `/incidencias/${id_incidencia}/estado`, cuerpo)
}
export async function otorgar_prorroga_incidencia(id_incidencia, datos_prorroga) {
  return peticion_api('PATCH', `/incidencias/${id_incidencia}/prorroga`, datos_prorroga)
}
export async function ratificar_severidad_incidencia(id_incidencia, nueva_severidad, institucion_verificadora = 'Institución de Control') {
  return peticion_api('PATCH', `/incidencias/${id_incidencia}/ratificar-severidad`, {
    nueva_severidad,
    institucion_verificadora
  })
}
export async function eliminar_incidencia(id_incidencia) {
  return peticion_api('DELETE', `/incidencias/${id_incidencia}`)
}
