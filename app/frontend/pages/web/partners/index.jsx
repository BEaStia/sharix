import { Head, Link } from '@inertiajs/react'

import styles from './index.module.css'

function formatMoney(value) {
  if (!value) return '—'
  return value
}

function arrayValue(value) {
  if (!value) return []
  return Array.isArray(value) ? value : [value]
}

function selected(values, candidate) {
  return arrayValue(values).map(String).includes(String(candidate))
}

function buildQuery(filters = {}, overrides = {}) {
  const params = new URLSearchParams()
  const merged = { ...filters, ...overrides }

  if (merged.q) params.set('q', merged.q)
  if (merged.level) params.set('level', merged.level)
  if (merged.budget_min) params.set('budget_min', merged.budget_min)
  if (merged.budget_max) params.set('budget_max', merged.budget_max)
  if (merged.page) params.set('page', merged.page)

  arrayValue(merged.niche_ids).forEach((value) => params.append('niche_ids[]', value))
  arrayValue(merged.location_ids).forEach((value) => params.append('location_ids[]', value))

  const query = params.toString()
  return query ? `?${query}` : ''
}

export default function PartnersIndex({
  partners = [],
  filters = {},
  active_filters: activeFilters = {},
  meta = {},
  empty_state: emptyState = {},
}) {
  const hasPartners = partners.length > 0

  return (
    <div className={styles.page}>
      <Head title="Collabix — каталог партнёров" />

      <header className={styles.header}>
        <Link className={styles.brand} href="/">
          Collabix
        </Link>
        <nav className={styles.nav}>
          <Link href="/">Главная</Link>
          <Link href="/onboarding">Onboarding</Link>
          <Link href="/game">Игра</Link>
          <a href="#filters">Фильтры</a>
          <a href="#results">Результаты</a>
        </nav>
        <Link className={styles.primaryLink} href="/#telegram">
          Telegram onboarding
        </Link>
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div>
            <p className={styles.kicker}>Discovery layer</p>
            <h1>Каталог партнёров с фильтрами по нише, гео, бюджету и уровню.</h1>
            <p className={styles.heroText}>
              Это уже не заглушка: web-слой читает live backend, скрывает контакты до верификации и готовит карточки к
              сравнению и ROI-оценке.
            </p>
          </div>

          <div className={styles.heroPanel}>
            <div>
              <span>Партнёров</span>
              <strong>{meta.total_count ?? 0}</strong>
            </div>
            <div>
              <span>Активные фильтры</span>
              <strong>{Object.values(activeFilters).filter(Boolean).length}</strong>
            </div>
            <div>
              <span>Страница</span>
              <strong>{meta.current_page ?? 1}/{meta.total_pages ?? 1}</strong>
            </div>
          </div>
        </section>

        <section className={styles.filters} id="filters">
          <form className={styles.filterForm} method="get">
            <label>
              Поиск
              <input type="text" name="q" placeholder="Компания, описание, услуга" defaultValue={activeFilters.q || ''} />
            </label>

            <label>
              Уровень
              <select name="level" defaultValue={activeFilters.level || ''}>
                <option value="">Все уровни</option>
                {filters.levels?.map(([label, value]) => (
                  <option value={value} key={value}>
                    {label}
                  </option>
                ))}
              </select>
            </label>

            <label>
              Бюджет от
              <input type="number" name="budget_min" defaultValue={activeFilters.budget_min || ''} min="0" />
            </label>

            <label>
              Бюджет до
              <input type="number" name="budget_max" defaultValue={activeFilters.budget_max || ''} min="0" />
            </label>

            <div className={styles.multiSelect}>
              <span>Ниши</span>
              <div className={styles.checkGrid}>
                {filters.niches?.slice(0, 8).map(([id, name]) => (
                  <label key={id} className={styles.checkChip}>
                    <input type="checkbox" name="niche_ids[]" value={id} defaultChecked={selected(activeFilters.niche_ids, id)} />
                    {name}
                  </label>
                ))}
              </div>
            </div>

            <div className={styles.multiSelect}>
              <span>Гео</span>
              <div className={styles.checkGrid}>
                {filters.locations?.slice(0, 8).map(([id, name]) => (
                  <label key={id} className={styles.checkChip}>
                    <input type="checkbox" name="location_ids[]" value={id} defaultChecked={selected(activeFilters.location_ids, id)} />
                    {name}
                  </label>
                ))}
              </div>
            </div>

            <div className={styles.actions}>
              <button className={styles.applyButton} type="submit">
                Применить
              </button>
              <Link className={styles.resetButton} href="/partners">
                Сбросить
              </Link>
            </div>
          </form>
        </section>

        <section className={styles.results} id="results">
          <div className={styles.sectionHeader}>
            <div>
              <h2>Результаты поиска</h2>
              <p>{hasPartners ? 'Карточки можно открыть в отдельном профиле партнёра.' : emptyState.text}</p>
            </div>
          </div>

          {hasPartners ? (
            <div className={styles.grid}>
              {partners.map((partner) => (
                <article className={styles.card} key={partner.id}>
                  <div className={styles.cardTop}>
                    <div>
                      <p className={styles.cardLevel}>{partner.level_label}</p>
                      <h3>{partner.company_name}</h3>
                      <p>{partner.niche} · {partner.geo}</p>
                    </div>
                    <span className={partner.verified ? styles.statusOpen : styles.statusClosed}>
                      {partner.contact_policy?.title || (partner.verified ? 'Контакты открыты' : 'Контакты закрыты')}
                    </span>
                  </div>

                  <div className={styles.cardStats}>
                    <div>
                      <span>Бюджет</span>
                      <strong>{partner.budget}</strong>
                    </div>
                    <div>
                      <span>Рейтинг</span>
                      <strong>{partner.rating}</strong>
                    </div>
                    <div>
                      <span>Уровень</span>
                      <strong>{partner.level}</strong>
                    </div>
                  </div>

                  <div className={styles.cardBody}>
                    <div className={styles.serviceList}>
                      {partner.services?.map((service) => (
                        <div key={`${partner.id}-${service.name}`} className={styles.serviceRow}>
                          <span>{service.name}</span>
                          <strong>{formatMoney(service.price_range)}</strong>
                        </div>
                      ))}
                    </div>

                    <div className={styles.kpiRow}>
                      <span>Средний чек: {partner.kpi?.average_check || '—'}</span>
                      <span>NPS: {partner.kpi?.nps_score || '—'}</span>
                      <span>Цикл сделки: {partner.kpi?.deal_cycle_days || '—'}</span>
                    </div>
                  </div>

                  <div className={styles.cardFooter}>
                    <div>
                      <strong>{partner.contact_policy?.title}</strong>
                      <p>{partner.contact_policy?.text}</p>
                    </div>
                    <Link className={styles.detailLink} href={`/partners/${partner.id}`}>
                      Открыть профиль
                    </Link>
                  </div>
                </article>
              ))}
            </div>
          ) : (
            <div className={styles.emptyState}>
              <h3>{emptyState.title}</h3>
              <p>{emptyState.text}</p>
              <Link className={styles.primaryLink} href="/partners">
                Сбросить фильтры
              </Link>
            </div>
          )}
        </section>

        <section className={styles.pagination}>
          <Link
            className={meta.current_page > 1 ? styles.pageLink : styles.pageLinkDisabled}
            href={`/partners${buildQuery(activeFilters, { page: Math.max((meta.current_page || 1) - 1, 1) })}`}
            preserveScroll
          >
            ← Предыдущая
          </Link>
          <span>
            {meta.current_page || 1} / {meta.total_pages || 1}
          </span>
          <Link
            className={meta.current_page < meta.total_pages ? styles.pageLink : styles.pageLinkDisabled}
            href={`/partners${buildQuery(activeFilters, { page: (meta.current_page || 1) + 1 })}`}
            preserveScroll
          >
            Следующая →
          </Link>
        </section>
      </main>
    </div>
  )
}
