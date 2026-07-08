import { Head, Link } from '@inertiajs/react'

import WebFooter from '../../../components/web_footer'
import { ru } from '../../../lib/i18n'
import styles from './show.module.css'

function formatValue(value) {
  if (!value) return '—'
  return value
}

export default function PartnerShow({
  partner = null,
  top_matches: topMatches = [],
  compatibility_hint: compatibilityHint = null,
  roi_preview: roiPreview = null,
  contact_policy: contactPolicy = null,
}) {
  const copy = ru.partners.show
  const common = ru.common
  if (!partner) return null

  return (
    <div className={styles.page}>
      <Head title={`${partner.company_name} — Collabix`} />

      <header className={styles.header}>
        <Link className={styles.brand} href="/partners">
          {common.back_to_catalog}
        </Link>
        <nav className={styles.nav}>
          <Link href="/">{common.home}</Link>
          <Link href="/partners">{common.partners}</Link>
          <Link href="/game">{common.game}</Link>
          <Link href="/#calculator">{common.calculator}</Link>
          <Link href="/#telegram">{common.telegram}</Link>
        </nav>
        <Link className={styles.primaryLink} href="/#telegram">
          {copy.telegram_cta}
        </Link>
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div>
            <p className={styles.kicker}>{partner.level_label}</p>
            <h1>{partner.company_name}</h1>
            <p className={styles.heroText}>{partner.description}</p>
          </div>

          <aside className={styles.contactCard}>
            <span>{contactPolicy?.title}</span>
            <strong>{contactPolicy?.text}</strong>
            <div className={styles.contactRows}>
              <div>
                <span>{copy.contact_email}</span>
                <strong>{formatValue(partner.contact_email)}</strong>
              </div>
              <div>
                <span>{copy.contact_phone}</span>
                <strong>{formatValue(partner.contact_phone)}</strong>
              </div>
              <div>
                <span>{copy.contact_telegram}</span>
                <strong>{formatValue(partner.telegram_username)}</strong>
              </div>
              <div>
                <span>{copy.contact_site}</span>
                <strong>{formatValue(partner.website)}</strong>
              </div>
            </div>
          </aside>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <h2>{copy.profile}</h2>
            <div className={styles.metricGrid}>
              <div>
                <span>Ниша</span>
                <strong>{partner.niche}</strong>
              </div>
              <div>
                <span>Гео</span>
                <strong>{partner.geo}</strong>
              </div>
              <div>
                <span>Бюджет</span>
                <strong>{partner.budget}</strong>
              </div>
              <div>
                <span>Рейтинг</span>
                <strong>{partner.rating}</strong>
              </div>
            </div>

            <div className={styles.tags}>
              {partner.niches?.map((niche) => (
                <span key={niche}>{niche}</span>
              ))}
              {partner.locations?.map((location) => (
                <span key={location}>{location}</span>
              ))}
            </div>
          </article>

          <article className={styles.card}>
            <h2>{copy.services}</h2>
            <div className={styles.list}>
              {partner.services?.map((service) => (
                <div className={styles.row} key={service.id || service.name}>
                  <div>
                    <strong>{service.name}</strong>
                    <span>{service.duration_days}</span>
                  </div>
                  <strong>{service.price_range}</strong>
                </div>
              ))}
            </div>
          </article>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <h2>{copy.kpi}</h2>
            <div className={styles.metricGrid}>
              <div>
                <span>Средний чек</span>
                <strong>{partner.current_kpi?.average_check}</strong>
              </div>
              <div>
                <span>NPS</span>
                <strong>{partner.current_kpi?.nps_score}</strong>
              </div>
              <div>
                <span>Цикл сделки</span>
                <strong>{partner.current_kpi?.deal_cycle_days}</strong>
              </div>
              <div>
                <span>Конверсия</span>
                <strong>{partner.current_kpi?.conversion_rate}</strong>
              </div>
            </div>
          </article>

          <article className={styles.card}>
            <h2>Сигналы синергии</h2>
            <div className={styles.highlight}>
              <span>{copy.compatibility}</span>
              <strong>{compatibilityHint?.score ? `${Math.round(compatibilityHint.score * 100)}%` : '—'}</strong>
              <p>{compatibilityHint?.recommendation?.message || copy.compatibility_empty}</p>
            </div>

            {roiPreview ? (
              <div className={styles.roiBox}>
                <span>{copy.roi_preview}</span>
                <strong>{roiPreview.roi}%</strong>
                <p>
                  Выручка {roiPreview.projected_revenue} · Затраты {roiPreview.total_cost} · Чистая прибыль {roiPreview.net_profit}
                </p>
              </div>
            ) : null}
          </article>
        </section>

        <section className={styles.matches}>
          <div className={styles.sectionHeader}>
            <div>
              <h2>{copy.matches}</h2>
              <p>{copy.matches_text}</p>
            </div>
          </div>

          <div className={styles.matchGrid}>
            {topMatches.map((match) => (
              <article className={styles.matchCard} key={match.partner.id}>
                <div className={styles.matchTop}>
                  <div>
                    <p>{match.partner.level_label}</p>
                    <h3>{match.partner.company_name}</h3>
                  </div>
                  <strong>{Math.round(match.total_score * 100)}%</strong>
                </div>
                <p className={styles.matchText}>{match.compatibility?.recommendation?.message}</p>
                <div className={styles.matchMeta}>
                  <span>{copy.roi}: {match.roi?.value}%</span>
                  <span>{match.recommendation?.level}</span>
                </div>
                <Link className={styles.detailLink} href={`/partners/${match.partner.id}`}>
                  {copy.open}
                </Link>
              </article>
            ))}
          </div>
        </section>

        <WebFooter />
      </main>
    </div>
  )
}
