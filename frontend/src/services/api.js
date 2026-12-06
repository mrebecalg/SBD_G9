const API_BASE_URL = 'http://127.0.0.1:8000/api'

const STORAGE_TOKEN_KEY = 'rv_access_token'
const STORAGE_USER_KEY = 'rv_id_usuario'
const STORAGE_ROLE_KEY = 'rv_rol'

let onUnauthorizedCallback = null

export function setOnUnauthorized(callback) {
  onUnauthorizedCallback = callback
}

export function getSession() {
  const token = localStorage.getItem(STORAGE_TOKEN_KEY)
  const id_usuario = localStorage.getItem(STORAGE_USER_KEY)
  const rol = localStorage.getItem(STORAGE_ROLE_KEY)
  if (!token || !id_usuario || !rol) {
    return null
  }
  return { token, id_usuario, rol }
}

export function saveSession({ access_token, id_usuario, rol }) {
  localStorage.setItem(STORAGE_TOKEN_KEY, access_token)
  localStorage.setItem(STORAGE_USER_KEY, id_usuario)
  localStorage.setItem(STORAGE_ROLE_KEY, rol)
}

export function clearSession() {
  localStorage.removeItem(STORAGE_TOKEN_KEY)
  localStorage.removeItem(STORAGE_USER_KEY)
  localStorage.removeItem(STORAGE_ROLE_KEY)
}

function extraerMensajeError(data, status) {
  if (!data) return `Error HTTP ${status}`
  if (typeof data.detail === 'string') return data.detail
  if (Array.isArray(data.detail) && data.detail.length > 0) {
    return data.detail
      .map((err) => {
        const campo = Array.isArray(err.loc) ? err.loc[err.loc.length - 1] : ''
        return campo ? `${campo}: ${err.msg}` : err.msg
      })
      .join(' | ')
  }
  return `Error HTTP ${status}`
}

export async function apiFetch(path, { method = 'GET', body = null, auth = true } = {}) {
  const headers = { 'Content-Type': 'application/json' }
  if (auth) {
    const token = localStorage.getItem(STORAGE_TOKEN_KEY)
    if (token) {
      headers.Authorization = `Bearer ${token}`
    }
  }

  const options = { method, headers }
  if (body !== null) {
    options.body = JSON.stringify(body)
  }

  let response
  try {
    response = await fetch(`${API_BASE_URL}${path}`, options)
  } catch {
    throw new Error('No se pudo conectar con el servidor FastAPI (http://127.0.0.1:8000).')
  }

  const data = await response.json().catch(() => null)

  if (response.status === 401 && auth) {
    clearSession()
    if (typeof onUnauthorizedCallback === 'function') {
      onUnauthorizedCallback()
    }
  }

  if (!response.ok) {
    const error = new Error(extraerMensajeError(data, response.status))
    error.status = response.status
    throw error
  }

  return data
}

export async function getZonas() {
  return apiFetch('/auth/zonas', { method: 'GET', auth: false })
}

export async function login(id_usuario, contrasena) {
  const data = await apiFetch('/auth/login', {
    method: 'POST',
    body: { id_usuario, contrasena },
    auth: false,
  })
  saveSession(data)
  return data
}

export async function getMe() {
  return apiFetch('/auth/me', { method: 'GET', auth: true })
}

export async function updateMe(payload) {
  return apiFetch('/auth/me', {
    method: 'PUT',
    body: payload,
    auth: true,
  })
}

export async function getMisInsignias() {
  return apiFetch('/auth/me/insignias', { method: 'GET', auth: true })
}

export async function getGuias(params = {}) {
  const query = new URLSearchParams()
  for (const [k, v] of Object.entries(params)) {
    if (v !== null && v !== undefined && String(v).trim() !== '') {
      query.append(k, String(v).trim())
    }
  }
  const qs = query.toString()
  return apiFetch(`/usuarios/guias${qs ? `?${qs}` : ''}`, {
    method: 'GET',
    auth: true,
  })
}

export async function registerVisitante(payload) {
  return apiFetch('/auth/register/visitante', {
    method: 'POST',
    body: payload,
    auth: false,
  })
}

export async function registerGuia(payload) {
  return apiFetch('/auth/register/guia', {
    method: 'POST',
    body: payload,
    auth: false,
  })
}

export async function registerComercio(payload) {
  return apiFetch('/auth/register/comercio', {
    method: 'POST',
    body: payload,
    auth: false,
  })
}

export async function registerInstitucion(payload) {
  return apiFetch('/auth/register/institucion', {
    method: 'POST',
    body: payload,
    auth: false,
  })
}

export function logout() {
  clearSession()
}

function buildQuery(params = {}) {
  const query = new URLSearchParams()
  for (const [k, v] of Object.entries(params)) {
    if (v !== null && v !== undefined && String(v).trim() !== '') {
      query.append(k, String(v).trim())
    }
  }
  const qs = query.toString()
  return qs ? `?${qs}` : ''
}

// Catálogos de apoyo
export async function getCatalogos() {
  return apiFetch('/usuarios/catalogos', { method: 'GET', auth: true })
}

// Experiencias Promocionales y Comercios Aliados
export async function getExperiencias(params = {}) {
  return apiFetch(`/experiencias${buildQuery(params)}`, { method: 'GET', auth: true })
}

export async function getOpcionesExperiencia() {
  return apiFetch('/experiencias/opciones-formulario', { method: 'GET', auth: true })
}

export async function getExperienciasVigentes(params = {}) {
  return apiFetch(`/experiencias/vigentes${buildQuery(params)}`, { method: 'GET', auth: true })
}

export async function getComerciosRuta(params = {}) {
  return apiFetch(`/experiencias/comercios-ruta${buildQuery(params)}`, { method: 'GET', auth: true })
}

export async function createExperiencia(payload) {
  return apiFetch('/experiencias', { method: 'POST', body: payload, auth: true })
}

export async function updateExperiencia(idExpprom, payload) {
  return apiFetch(`/experiencias/${idExpprom}`, { method: 'PUT', body: payload, auth: true })
}

export async function deleteExperiencia(idExpprom) {
  return apiFetch(`/experiencias/${idExpprom}`, { method: 'DELETE', auth: true })
}

// Credenciales Digitales
export async function getCredenciales(params = {}) {
  return apiFetch(`/credenciales${buildQuery(params)}`, { method: 'GET', auth: true })
}

export async function getHitosReservables(params = {}) {
  return apiFetch(`/credenciales/hitos-reservables${buildQuery(params)}`, {
    method: 'GET',
    auth: true,
  })
}

export async function getExperienciasPorHito(idHito) {
  return apiFetch(`/credenciales/experiencias-hito/${idHito}`, { method: 'GET', auth: true })
}

export async function cotizarCredencial(params = {}) {
  return apiFetch(`/credenciales/cotizar${buildQuery(params)}`, { method: 'GET', auth: true })
}

export async function createCredencial(payload) {
  return apiFetch('/credenciales', { method: 'POST', body: payload, auth: true })
}

export async function cancelarCredencial(codigo) {
  return apiFetch(`/credenciales/${encodeURIComponent(codigo)}/cancelar`, {
    method: 'PATCH',
    auth: true,
  })
}

export async function verificarCredencial(codigo, fechaHora = null) {
  const qs = fechaHora ? buildQuery({ fecha_hora: fechaHora }) : ''
  return apiFetch(`/credenciales/${encodeURIComponent(codigo)}/verificar${qs}`, {
    method: 'GET',
    auth: true,
  })
}

export async function canjearCredencial(codigo, fechaHora = null) {
  const body = fechaHora ? { fecha_hora_canje: fechaHora } : {}
  return apiFetch(`/credenciales/${encodeURIComponent(codigo)}/canjear`, {
    method: 'POST',
    body,
    auth: true,
  })
}

// Evaluaciones y Valoraciones
export async function getEvaluaciones(params = {}) {
  return apiFetch(`/evaluaciones${buildQuery(params)}`, { method: 'GET', auth: true })
}

export async function getEvaluacionesElegibles() {
  return apiFetch('/evaluaciones/elegibles', { method: 'GET', auth: true })
}

export async function getResumenRuta(params = {}) {
  return apiFetch(`/evaluaciones/resumen/ruta${buildQuery(params)}`, { method: 'GET', auth: true })
}

export async function getResumenHito(idHito) {
  return apiFetch(`/evaluaciones/resumen/hito/${idHito}`, { method: 'GET', auth: true })
}

export async function createEvaluacion(payload) {
  return apiFetch('/evaluaciones', { method: 'POST', body: payload, auth: true })
}

export async function updateEvaluacion(codigoResena, payload) {
  return apiFetch(`/evaluaciones/${encodeURIComponent(codigoResena)}`, {
    method: 'PUT',
    body: payload,
    auth: true,
  })
}

export async function deleteEvaluacion(codigoResena) {
  return apiFetch(`/evaluaciones/${encodeURIComponent(codigoResena)}`, {
    method: 'DELETE',
    auth: true,
  })
}

// Reportes
export async function getReportesModulo3(params = {}) {
  return apiFetch(`/reportes/modulo3${buildQuery(params)}`, { method: 'GET', auth: true })
}
