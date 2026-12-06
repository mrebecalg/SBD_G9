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
