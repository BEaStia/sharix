import { Head, Link } from '@inertiajs/react'

import WebFooter from '../../../components/web_footer'
import { ru } from '../../../lib/i18n'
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
  const copy = ru.partners.index
  const common = ru.common
  const hasPartners = partners.length > 0

  return (
    <div className={styles.page}>
      <Head title={copy.title} />

      <header className={styles.header}>
        <Link className={styles.brand} href="/">
          Collabix
        </Link>
        <nav className={styles.nav}>
          <Link href="/">{common.home}</Link>
          <Link href="/partners">{common.partners}</Link>
          <Link href="/game">{common.game}</Link>
          <Link href="/calculator">{common.calculator}</Link>
          <a href="#telegram">{common.telegram}</a>
        </nav>
        <Link className={styles.primaryLink} href="/#telegram">
          {copy.telegram_cta}
        </Link>
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div>
            <p className={styles.kicker}>{copy.hero_kicker}</p>
            <h1>{copy.hero_title}</h1>
            <p className={styles.heroText}>{copy.hero_text}</p>
          </div>

          <div className={styles.heroPanel}>
            <div>
              <span>{copy.summary[0]}</span>
              <strong>{meta.total_count ?? 0}</strong>
            </div>
            <div>
              <span>{copy.summary[1]}</span>
              <strong>{Object.values(activeFilters).filter(Boolean).length}</strong>
            </div>
            <div>
              <span>{copy.summary[2]}</span>
              <strong>{meta.current_page ?? 1}/{meta.total_pages ?? 1}</strong>
            </div>
          </div>
        </section>

        <section className={styles.filters} id="filters">
          <form className={styles.filterForm} method="get">
            <label>
              {copy.filters.search}
              <input type="text" name="q" placeholder={copy.filters.search_placeholder} defaultValue={activeFilters.q || ''} />
            </label>

            <label>
              {copy.filters.level}
              <select name="level" defaultValue={activeFilters.level || ''}>
                <option value="">{copy.filters.all_levels}</option>
                {filters.levels?.map(([label, value]) => (
                  <option value={value} key={value}>
                    {label}
                  </option>
                ))}
              </select>
            </label>

            <label>
              {copy.filters.budget_from}
              <input type="number" name="budget_min" defaultValue={activeFilters.budget_min || ''} min="0" />
            </label>

            <label>
              {copy.filters.budget_to}
              <input type="number" name="budget_max" defaultValue={activeFilters.budget_max || ''} min="0" />
            </label>

            <div className={styles.multiSelect}>
              <span>{copy.filters.niches}</span>
              <div className={styles.checkGrid}>
                {filters.niches?.slice(0, 8).map(([id, name]) => (
                  <label key={id} className={styles.checkChip}>
                    <input type="checkbox" name="niche_ids[]" value={id} defaultChecked={selected(activeFilters.niche_ids, id)} />
                    <span>{name}</span>
                  </label>
                ))}
              </div>
            </div>

            <div className={styles.multiSelect}>
              <span>{copy.filters.geo}</span>
              <div className={styles.checkGrid}>
                {filters.locations?.slice(0, 8).map(([id, name]) => (
                  <label key={id} className={styles.checkChip}>
                    <input type="checkbox" name="location_ids[]" value={id} defaultChecked={selected(activeFilters.location_ids, id)} />
                    <span>{name}</span>
                  </label>
                ))}
              </div>
            </div>

            <div className={styles.actions}>
              <button className={styles.applyButton} type="submit">
                {copy.filters.apply}
              </button>
              <Link className={styles.resetButton} href="/partners">
                {copy.filters.reset}
              </Link>
            </div>
          </form>
        </section>

        <section className={styles.results} id="results">
          <div className={styles.sectionHeader}>
            <div>
              <h2>{copy.results.title}</h2>
              <p>{hasPartners ? copy.results.empty_hint : emptyState.text}</p>
            </div>
          </div>

          {hasPartners ? (
            <div className={styles.grid}>
              {partners.map((partner) => (
                <article className={styles.card} key={partner.id}>
                  <div className={styles.cardTop}>
                    <div className={styles.cardHeading}>
                      <p className={styles.cardLevel}>{partner.level_label}</p>
                      <h3>{partner.company_name}</h3>
                      <p>{partner.niche} · {partner.geo}</p>
                    </div>
                  </div>

                  <div className={styles.cardStatusRow}>
                    <span className={partner.verified ? styles.statusOpen : styles.statusClosed}>
                      {partner.contact_policy?.title || (partner.verified ? copy.card.open : copy.card.closed)}
                    </span>
                  </div>

                  <div className={styles.cardStats}>
                    <div>
                      <span>{copy.card.budget}</span>
                      <strong>{partner.budget}</strong>
                    </div>
                    <div>
                      <span>{copy.card.rating}</span>
                      <strong>{partner.rating}</strong>
                    </div>
                    <div>
                      <span>{copy.card.level}</span>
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
                      <span>{copy.card.avg_check}: {partner.kpi?.average_check || '—'}</span>
                      <span>{copy.card.nps}: {partner.kpi?.nps_score || '—'}</span>
                      <span>{copy.card.deal_cycle}: {partner.kpi?.deal_cycle_days || '—'}</span>
                    </div>
                  </div>

                  <div className={styles.cardFooter}>
                    <div>
                      <strong>{partner.contact_policy?.title}</strong>
                      <p>{partner.contact_policy?.text}</p>
                    </div>
                    <Link className={styles.detailLink} href={`/partners/${partner.id}`}>
                      {copy.results.open_profile}
                    </Link>
                  </div>
                </article>
              ))}
            </div>
          ) : (
            <div className={styles.emptyState}>
              <h3>{copy.results.empty_title}</h3>
              <p>{copy.results.empty_text}</p>
              <Link className={styles.primaryLink} href="/partners">
                {copy.filters.reset}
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
            {copy.results.back_prev}
          </Link>
          <span>
            {meta.current_page || 1} / {meta.total_pages || 1}
          </span>
          <Link
            className={meta.current_page < meta.total_pages ? styles.pageLink : styles.pageLinkDisabled}
            href={`/partners${buildQuery(activeFilters, { page: (meta.current_page || 1) + 1 })}`}
            preserveScroll
          >
            {copy.results.back_next}
          </Link>
        </section>

        <WebFooter />
      </main>
    </div>
  )
}
