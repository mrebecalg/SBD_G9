/**
 * modulo1_api.js
 * Servicio de llamadas HTTP al backend FastAPI - Módulo 1: Territorio e Hitos
 * (Andrés De La Rosa). A diferencia del Módulo 2, estos datos vienen de la
 * base PostgreSQL de Supabase (backend/modulo1 + scripts de database/territorio_hitos/).
 * Todas las funciones usan nombres en español snake_case.
 */

const URL_BASE = 'http://127.0.0.1:8000/api'

// ---------------------------------------------------------------------------
// Función auxiliar de petición (los DELETE responden 204 sin cuerpo)
// ---------------------------------------------------------------------------
async function peticion_api(metodo, ruta, cuerpo = null) {
  const opciones = {
    method: metodo,
    headers: { 'Content-Type': 'application/json' }
  }
  // Token de la sesión (lo guarda services/api.js al iniciar sesión).
  // El backend lo exige para crear, editar y borrar (solo rol institución).
  const token = localStorage.getItem('rv_access_token')
  if (token) {
    opciones.headers.Authorization = `Bearer ${token}`
  }
  if (cuerpo !== null) {
    opciones.body = JSON.stringify(cuerpo)
  }
  const respuesta = await fetch(`${URL_BASE}${ruta}`, opciones)
  if (respuesta.status === 204) return null
  const datos = await respuesta.json().catch(() => ({}))
  if (!respuesta.ok) {
    // FastAPI manda {detail: "..."} o una lista de errores de validación.
    // Los mensajes de CHECK y triggers de la base llegan tal cual.
    const detalle = datos.detail
    const mensaje = Array.isArray(detalle)
      ? detalle.map((x) => `${x.loc?.at(-1) ?? ''}: ${x.msg}`).join('; ')
      : detalle
    throw new Error(mensaje || `Error ${respuesta.status}`)
  }
  return datos
}

// Arma "?a=1&b=2" omitiendo los filtros vacíos
function armar_consulta(parametros = {}) {
  const limpio = Object.fromEntries(
    Object.entries(parametros).filter(([, v]) => v !== '' && v !== null && v !== undefined)
  )
  const texto = new URLSearchParams(limpio).toString()
  return texto ? `?${texto}` : ''
}

const cod = encodeURIComponent

// Estados operativos de un hito: valor en la base -> texto y color de chip
export const ESTADOS_OPERATIVOS_HITO = [
  { valor: 'disponible', etiqueta: 'Disponible', chip: 'g' },
  { valor: 'en restauración', etiqueta: 'En restauración', chip: 'y' },
  { valor: 'clausurado temporalmente', etiqueta: 'Cierre temporal', chip: 'r' },
  { valor: 'cerrado permanentemente', etiqueta: 'Cerrado permanente', chip: 'd' }
]
export function info_estado_operativo(valor) {
  return ESTADOS_OPERATIVOS_HITO.find((e) => e.valor === valor) || { valor, etiqueta: valor, chip: '' }
}

// ===========================================================================
// TERRITORIO (Estado > Municipio > Parroquia)
// ===========================================================================
export async function obtener_estados() {
  return peticion_api('GET', '/territorio/estados')
}
export async function obtener_municipios(estado) {
  return peticion_api('GET', `/territorio/estados/${cod(estado)}/municipios`)
}
export async function obtener_parroquias(estado, municipio) {
  return peticion_api('GET', `/territorio/estados/${cod(estado)}/municipios/${cod(municipio)}/parroquias`)
}
// Un estado nace con su primer municipio y parroquia (RER-01)
export async function crear_estado(estado, municipio, parroquia) {
  return peticion_api('POST', '/territorio/estados', { estado, municipio, parroquia })
}
export async function crear_municipio(estado, municipio, parroquia) {
  return peticion_api('POST', `/territorio/estados/${cod(estado)}/municipios`, { municipio, parroquia })
}
export async function crear_parroquia(estado, municipio, parroquia) {
  return peticion_api('POST', `/territorio/estados/${cod(estado)}/municipios/${cod(municipio)}/parroquias`, { parroquia })
}
export async function renombrar_estado(estado, nuevo_nombre) {
  return peticion_api('PUT', `/territorio/estados/${cod(estado)}`, { nuevo_nombre })
}
export async function renombrar_municipio(estado, municipio, nuevo_nombre) {
  return peticion_api('PUT', `/territorio/estados/${cod(estado)}/municipios/${cod(municipio)}`, { nuevo_nombre })
}
export async function renombrar_parroquia(estado, municipio, parroquia, nuevo_nombre) {
  return peticion_api('PUT', `/territorio/estados/${cod(estado)}/municipios/${cod(municipio)}/parroquias/${cod(parroquia)}`, { nuevo_nombre })
}
export async function eliminar_estado(estado) {
  return peticion_api('DELETE', `/territorio/estados/${cod(estado)}`)
}
export async function eliminar_municipio(estado, municipio) {
  return peticion_api('DELETE', `/territorio/estados/${cod(estado)}/municipios/${cod(municipio)}`)
}
export async function eliminar_parroquia(estado, municipio, parroquia) {
  return peticion_api('DELETE', `/territorio/estados/${cod(estado)}/municipios/${cod(municipio)}/parroquias/${cod(parroquia)}`)
}

// ===========================================================================
// CATEGORÍAS DE HITO (la clave es el nombre)
// ===========================================================================
export async function obtener_categorias() {
  return peticion_api('GET', '/categorias')
}
export async function crear_categoria(datos) {
  return peticion_api('POST', '/categorias', datos)
}
export async function actualizar_categoria(nombre_actual, datos) {
  return peticion_api('PUT', `/categorias/${cod(nombre_actual)}`, datos)
}
export async function eliminar_categoria(nombre) {
  return peticion_api('DELETE', `/categorias/${cod(nombre)}`)
}

// ===========================================================================
// HITOS TURÍSTICOS
// parametros: page, size, sort, dir, q, estado, municipio, parroquia,
//             categoria, estado_operativo, libre_acceso
// Respuesta: { total, page, size, items }
// ===========================================================================
export async function obtener_hitos(parametros = {}) {
  return peticion_api('GET', `/hitos${armar_consulta(parametros)}`)
}
// Todos los hitos (recorre las páginas de 100). Sirve para las listas desplegables.
export async function obtener_todos_los_hitos(parametros = {}) {
  const hitos = []
  for (let pagina = 1; pagina <= 50; pagina++) {
    const respuesta = await obtener_hitos({ sort: 'nombre', dir: 'asc', ...parametros, page: pagina, size: 100 })
    hitos.push(...respuesta.items)
    if (hitos.length >= respuesta.total || !respuesta.items.length) break
  }
  return hitos
}
export async function obtener_hito(id_hito) {
  return peticion_api('GET', `/hitos/${id_hito}`)
}
export async function crear_hito(datos_hito) {
  return peticion_api('POST', '/hitos', datos_hito)
}
export async function actualizar_hito(id_hito, datos_hito) {
  return peticion_api('PUT', `/hitos/${id_hito}`, datos_hito)
}
export async function eliminar_hito(id_hito) {
  return peticion_api('DELETE', `/hitos/${id_hito}`)
}

// ===========================================================================
// EVENTOS Y PUNTOS DE ANCLAJE DE UN HITO
// ===========================================================================
export async function crear_evento(id_hito, datos_evento) {
  return peticion_api('POST', `/hitos/${id_hito}/eventos`, datos_evento)
}
export async function eliminar_evento(id_evento) {
  return peticion_api('DELETE', `/eventos/${id_evento}`)
}
export async function crear_anclaje(id_hito, datos_anclaje) {
  return peticion_api('POST', `/hitos/${id_hito}/anclajes`, datos_anclaje)
}
export async function eliminar_anclaje(id_anclaje) {
  return peticion_api('DELETE', `/anclajes/${id_anclaje}`)
}

// ===========================================================================
// REPORTES DEL MÓDULO 1 (vistas v_rep_* de database/territorio_hitos/04_reportes_territorio_hitos.sql)
// ===========================================================================
export async function obtener_lista_reportes_modulo1() {
  return peticion_api('GET', '/reportes/modulo1')
}
export async function obtener_reporte_modulo1(clave, parametros = {}) {
  return peticion_api('GET', `/reportes/modulo1/${clave}${armar_consulta(parametros)}`)
}

// ===========================================================================
// VALOR AGREGADO: hitos "abiertos ahora" y eventos culturales del día
// parametros: estado, municipio, parroquia (opcionales) y momento (opcional,
// "AAAA-MM-DDTHH:MM" para probar otra hora). Respuesta: { momento, hitos, eventos }
// ===========================================================================
export async function obtener_abiertos_ahora(parametros = {}) {
  return peticion_api('GET', `/abiertos-ahora${armar_consulta(parametros)}`)
}

// ===========================================================================
// VALOR AGREGADO: calculadora de duración y secuencia para rutas dinámicas
// datos: { hitos: [ids en orden], modo, hora_inicio: 'HH:MM', ordenar_por_cercania }
// Respuesta: { paradas: [...], total_min, traslado_min, espera_min, visita_min, distancia_m, avisos }
// ===========================================================================
export async function calcular_ruta_dinamica({ hitos, modo, hora_inicio, ordenar_por_cercania }) {
  return peticion_api('GET', `/calculadora-ruta${armar_consulta({
    hitos: hitos.join(','), modo, hora_inicio, ordenar_por_cercania
  })}`)
}

// ===========================================================================
// CONSULTA 5: realidad aumentada. Puntos de anclaje cerca de una posición.
// parametros: lat, lon, elev (opcional), radio en metros (opcional, máx. 5000)
// ===========================================================================
export async function obtener_anclajes_cercanos(parametros) {
  return peticion_api('GET', `/ar/cercanos${armar_consulta(parametros)}`)
}

// ---------------------------------------------------------------------------
// Reportes de Jaspersoft en PDF (backend/modulo1/reportes_pdf.py)
// ---------------------------------------------------------------------------

// Reportes que el rol de la sesión puede descargar, con sus filtros
export async function listar_reportes_pdf() {
  return peticion_api('GET', '/reportes/pdf')
}

// Pide el PDF al backend (con el token de la sesión) y lo devuelve como Blob
export async function obtener_reporte_pdf(clave, filtros = {}) {
  const token = localStorage.getItem('rv_access_token')
  const respuesta = await fetch(`${URL_BASE}/reportes/pdf/${cod(clave)}${armar_consulta(filtros)}`, {
    headers: token ? { Authorization: `Bearer ${token}` } : {}
  })
  if (!respuesta.ok) {
    const datos = await respuesta.json().catch(() => ({}))
    throw new Error(datos.detail || `Error ${respuesta.status}`)
  }
  return respuesta.blob()
}

// Pide el PDF y lo descarga en el navegador
export async function descargar_reporte_pdf(clave, filtros = {}, nombre_archivo = `${clave}.pdf`) {
  const archivo = await obtener_reporte_pdf(clave, filtros)
  const enlace = document.createElement('a')
  enlace.href = URL.createObjectURL(archivo)
  enlace.download = nombre_archivo
  document.body.appendChild(enlace)
  enlace.click()
  enlace.remove()
  setTimeout(() => URL.revokeObjectURL(enlace.href), 1000)
}
