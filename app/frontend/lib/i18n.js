import ru from '../locales/ru.json'

function resolve(path, source) {
  return path.split('.').reduce((value, key) => (value && value[key] !== undefined ? value[key] : undefined), source)
}

export function t(path, vars = {}, fallback = path) {
  const value = resolve(path, ru)
  if (typeof value !== 'string') return fallback

  return value.replace(/\{(\w+)\}/g, (_, key) => (vars[key] !== undefined ? String(vars[key]) : `{${key}}`))
}

export { ru }
