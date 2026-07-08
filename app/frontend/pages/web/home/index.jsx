import { Head } from '@inertiajs/react'

import WebFooter from '../../../components/web_footer'
import { ru } from '../../../lib/i18n'
import styles from './index.module.css'

function formatValue(value) {
  if (!value) return '—'
  return value
}

export default function Home({ stats = [], hero_partner = null, partner_cards = [], game_cards = [], footer_note = '' }) {
  const copy = ru.home
  const common = ru.common

  return (
    <div className={styles.page}>
      <Head title={copy.title} />

      <header className={styles.header}>
        <div className={styles.brand}>Collabix</div>
        <nav className={styles.nav}>
          <a href="/">{common.home}</a>
          <a href="/partners">{common.partners}</a>
          <a href="/game">{common.game}</a>
          <a href="/calculator">{common.calculator}</a>
          <a href="#telegram">{common.telegram}</a>
        </nav>
        <a className={styles.loginButton} href="#telegram">
          {common.login}
        </a>
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div className={styles.heroCopy}>
            <h1>{copy.hero_title}</h1>
            <p>{copy.hero_text}</p>
            <div className={styles.ctaRow}>
              <a className={styles.primaryCta} href="/partners">
                {common.open_catalog}
              </a>
              <a className={styles.secondaryCta} href="/onboarding">
                {common.start_onboarding}
              </a>
            </div>

            <div className={styles.statsRow}>
              {stats.map((item) => (
                <article className={styles.statCard} key={item.label}>
                  <span>{item.label}</span>
                  <strong>{item.value}</strong>
                </article>
              ))}
            </div>
          </div>

          <aside className={styles.heroPanel} id="calculator">
          <div className={styles.panelHeader}>
            <div>
              <p>{copy.hero_panel.title}</p>
                <h2>{formatValue(hero_partner?.company_name)}</h2>
              </div>
              <span className={styles.panelFlag}>{hero_partner?.contact_policy || copy.hero_panel.contact_policy}</span>
            </div>

            <div className={styles.filterGrid}>
              {copy.hero_panel.fields.map((label) => (
                <div className={styles.filterChip} key={label}>
                  {label}
                </div>
              ))}
            </div>

            <div className={styles.previewGrid}>
              <div className={styles.previewBlock}>
                <span>{copy.hero_panel.preview[0]}</span>
                <strong>{formatValue(hero_partner?.niche)}</strong>
              </div>
              <div className={styles.previewBlock}>
                <span>{copy.hero_panel.preview[1]}</span>
                <strong>{formatValue(hero_partner?.geo)}</strong>
              </div>
              <div className={styles.previewBlock}>
                <span>{copy.hero_panel.preview[2]}</span>
                <strong>{formatValue(hero_partner?.budget)}</strong>
              </div>
              <div className={styles.previewBlock}>
                <span>{copy.hero_panel.preview[3]}</span>
                <strong>{formatValue(hero_partner?.rating?.toFixed?.(1) || hero_partner?.rating)}</strong>
              </div>
            </div>

            <div className={styles.kpiRow}>
              <div className={styles.kpiPill}>{copy.hero_panel.kpi[0]}: {formatValue(hero_partner?.kpi?.average_check)}</div>
              <div className={styles.kpiPill}>{copy.hero_panel.kpi[1]}: {formatValue(hero_partner?.kpi?.nps_score)}</div>
              <div className={styles.kpiPill}>{copy.hero_panel.kpi[2]}: {formatValue(hero_partner?.kpi?.deal_cycle_days)}</div>
            </div>

            <div className={styles.roiCard}>
              <div>
                <span>Синергия</span>
                <strong>{copy.hero_panel.roi_title}</strong>
              </div>
              <div className={styles.roiValue}>72%</div>
              <p>{copy.hero_panel.roi_text}</p>
            </div>
          </aside>
        </section>

        <section className={styles.discoverySection} id="catalog">
          <div className={styles.sectionHeader}>
            <h2>{copy.catalog.title}</h2>
            <p>{copy.catalog.text}</p>
          </div>

          <div className={styles.partnerGrid}>
            {partner_cards.map((partner, index) => (
              <article className={styles.partnerCard} key={`${partner.company_name}-${index}`}>
                {index === 0 ? <div className={styles.matchLabel}>{copy.catalog.best_match}</div> : null}
                <div className={styles.partnerTop}>
                  <div>
                    <h3>{partner.company_name}</h3>
                    <p>
                      {partner.niche} · {partner.geo}
                    </p>
                  </div>
                  <span className={partner.verified ? styles.verified : styles.pending}>
                    {partner.verified ? copy.catalog.verified : copy.catalog.pending}
                  </span>
                </div>

                <div className={styles.partnerMeta}>
                  <div>
                    <span>{copy.catalog.budget}</span>
                    <strong>{partner.budget}</strong>
                  </div>
                  <div>
                    <span>{copy.catalog.level}</span>
                    <strong>{partner.level}</strong>
                  </div>
                  <div>
                    <span>{copy.catalog.rating}</span>
                    <strong>{partner.rating}</strong>
                  </div>
                </div>

                <div className={styles.serviceList}>
                  {partner.services?.map((service) => (
                    <div className={styles.serviceRow} key={`${partner.company_name}-${service.name}`}>
                      <span>{service.name}</span>
                      <strong>{service.price_range}</strong>
                    </div>
                  ))}
                </div>

                <div className={styles.partnerKpi}>
                  <span>{copy.catalog.kpi[0]}: {partner.kpi?.average_check}</span>
                  <span>{copy.catalog.kpi[1]}: {partner.kpi?.nps_score}</span>
                  <span>{copy.catalog.kpi[2]}: {partner.kpi?.deal_cycle_days}</span>
                </div>
              </article>
            ))}
          </div>
        </section>

        <section className={styles.gameSection} id="game">
          <div className={styles.sectionHeader}>
            <h2>{copy.game.title}</h2>
            <p>{copy.game.text}</p>
          </div>

          <div className={styles.gameGrid}>
            {game_cards.map((card) => (
              <article className={styles.gameCard} key={card.title}>
                <h3>{card.title}</h3>
                <p>{card.text}</p>
              </article>
            ))}
          </div>
        </section>

        <section className={styles.telegramSection} id="telegram">
          <div>
            <h2>{copy.telegram.title}</h2>
            <p>{copy.telegram.text}</p>
          </div>
          <div className={styles.telegramCard}>
            <strong>{copy.telegram.card_title}</strong>
            <p>{footer_note}</p>
          </div>
        </section>
      </main>

      <WebFooter />
    </div>
  )
}
