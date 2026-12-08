import { computed, ref, watch } from 'vue'

/**
 * Normaliza cadenas para búsqueda insensible a mayúsculas y acentos.
 */
function normalizarTexto(valor) {
  if (valor === null || valor === undefined) return ''
  return String(valor)
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .trim()
}

/**
 * Extrae valor de una fila usando una clave de propiedad o una función getter.
 */
function obtenerValor(fila, acceso) {
  if (typeof acceso === 'function') {
    return acceso(fila)
  }
  return fila?.[acceso]
}

/**
 * Compara dos valores soportando números, fechas/horas ISO y texto en español.
 */
function compararValores(a, b) {
  const aVacio = a === null || a === undefined || a === ''
  const bVacio = b === null || b === undefined || b === ''
  if (aVacio && bVacio) return 0
  if (aVacio) return 1
  if (bVacio) return -1

  if (typeof a === 'number' && typeof b === 'number') {
    return a - b
  }

  const numA = typeof a === 'number' ? a : (typeof a === 'string' && /^-?\d+(\.\d+)?$/.test(a.trim()) ? Number(a) : NaN)
  const numB = typeof b === 'number' ? b : (typeof b === 'string' && /^-?\d+(\.\d+)?$/.test(b.trim()) ? Number(b) : NaN)
  if (!Number.isNaN(numA) && !Number.isNaN(numB)) {
    return numA - numB
  }

  const strA = String(a).trim()
  const strB = String(b).trim()

  // Fechas ISO (YYYY-MM-DD o YYYY-MM-DDTHH:mm...) u horas (HH:mm[:ss])
  const esFechaOHora = (s) =>
    /^\d{4}-\d{2}-\d{2}/.test(s) || /^\d{2}:\d{2}(:\d{2})?$/.test(s)
  if (esFechaOHora(strA) && esFechaOHora(strB)) {
    return strA.localeCompare(strB)
  }

  return strA.localeCompare(strB, 'es', { sensitivity: 'base', numeric: true })
}

/**
 * Composable reutilizable para tablas de datos en Vue 3:
 * búsqueda instantánea multi-campo, ordenamiento dinámico y paginado.
 *
 * @param {import('vue').Ref<Array> | import('vue').ComputedRef<Array>} sourceRows
 * @param {Object} options
 * @param {Array<string | ((row: any) => any)>} [options.searchFields]
 * @param {Record<string, (row: any) => any>} [options.sortAccessors]
 * @param {string} [options.initialSortKey]
 * @param {'asc' | 'desc'} [options.initialSortDir]
 * @param {number} [options.initialPageSize]
 * @param {Array<string | ((row: any) => any)>} [options.optionFields]
 *        campos con los que se arma la lista del buscador (searchOptions);
 *        por defecto, los mismos de searchFields
 */
export function useDataTable(sourceRows, options = {}) {
  const {
    searchFields = [],
    sortAccessors = {},
    initialSortKey = '',
    initialSortDir = 'asc',
    initialPageSize = 5,
    optionFields = null,
  } = options

  const searchQuery = ref('')
  const sortKey = ref(initialSortKey)
  const sortDir = ref(initialSortDir)
  const page = ref(1)
  const pageSize = ref(initialPageSize)

  const filteredRows = computed(() => {
    const lista = Array.isArray(sourceRows.value) ? sourceRows.value : []
    const q = normalizarTexto(searchQuery.value)
    if (!q) return lista

    return lista.filter((fila) => {
      if (searchFields.length === 0) {
        return Object.values(fila || {}).some((v) => normalizarTexto(v).includes(q))
      }
      return searchFields.some((campo) => {
        const val = obtenerValor(fila, campo)
        if (Array.isArray(val)) {
          return val.some((item) => normalizarTexto(item).includes(q))
        }
        return normalizarTexto(val).includes(q)
      })
    })
  })

  // Lista de valores para el buscador con lista desplegable (SelectorLista):
  // todos los valores distintos de los campos de búsqueda en la tabla. Se
  // omiten los textos largos (comentarios, descripciones) y las fechas con hora.
  const searchOptions = computed(() => {
    const lista = Array.isArray(sourceRows.value) ? sourceRows.value : []
    const campos = optionFields || searchFields
    if (!campos.length) return []
    const valores = new Map()
    const agregar = (v) => {
      if (v === null || v === undefined || typeof v === 'boolean') return
      const texto = String(v).trim()
      if (!texto || texto.length > 60 || /^\d{4}-\d{2}-\d{2}T/.test(texto)) return
      const clave = normalizarTexto(texto)
      if (!valores.has(clave)) valores.set(clave, texto)
    }
    for (const fila of lista) {
      for (const campo of campos) {
        const val = obtenerValor(fila, campo)
        if (Array.isArray(val)) val.forEach(agregar)
        else agregar(val)
      }
    }
    return [...valores.values()].sort((a, b) => compararValores(a, b))
  })

  const sortedRows = computed(() => {
    const lista = [...filteredRows.value]
    if (!sortKey.value) return lista

    const accessor = sortAccessors[sortKey.value] || sortKey.value
    const factor = sortDir.value === 'desc' ? -1 : 1

    return lista.sort((a, b) => {
      const va = obtenerValor(a, accessor)
      const vb = obtenerValor(b, accessor)
      return compararValores(va, vb) * factor
    })
  })

  const totalItems = computed(() => sortedRows.value.length)
  const totalPages = computed(() => Math.max(1, Math.ceil(totalItems.value / pageSize.value)))

  const startItem = computed(() => {
    if (totalItems.value === 0) return 0
    return (page.value - 1) * pageSize.value + 1
  })

  const endItem = computed(() => {
    if (totalItems.value === 0) return 0
    return Math.min(page.value * pageSize.value, totalItems.value)
  })

  const paginatedRows = computed(() => {
    const inicio = (page.value - 1) * pageSize.value
    return sortedRows.value.slice(inicio, inicio + pageSize.value)
  })

  function toggleSort(key) {
    if (sortKey.value === key) {
      sortDir.value = sortDir.value === 'asc' ? 'desc' : 'asc'
    } else {
      sortKey.value = key
      sortDir.value = 'asc'
    }
    page.value = 1
  }

  function sortIndicator(key) {
    if (sortKey.value !== key) return '⇅'
    return sortDir.value === 'asc' ? '▲' : '▼'
  }

  // Reset automático a página 1 al cambiar búsqueda, tamaño de página o fuente filtrada
  watch([searchQuery, pageSize], () => {
    page.value = 1
  })

  watch(totalPages, (nuevoTotal) => {
    if (page.value > nuevoTotal) {
      page.value = nuevoTotal
    }
  })

  watch(
    () => sourceRows.value,
    () => {
      if (page.value > totalPages.value) {
        page.value = 1
      }
    }
  )

  return {
    searchQuery,
    searchOptions,
    sortKey,
    sortDir,
    page,
    pageSize,
    filteredRows,
    sortedRows,
    totalItems,
    totalPages,
    startItem,
    endItem,
    paginatedRows,
    toggleSort,
    sortIndicator,
  }
}
