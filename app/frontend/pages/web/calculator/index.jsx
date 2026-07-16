import { Head, Link } from '@inertiajs/react'

import WebFooter from '../../../components/web_footer'
import { ru } from '../../../lib/i18n'
import styles from './index.module.css'

function buildParams(selection = {}) {
  const params = new URLSearchParams()
  if (selection.initiator_id) params.set('initiator_id', selection.initiator_id)
  if (selection.target_id) params.set('target_id', selection.target_id)
  const query = params.toString()
  return query ? `?${query}` : ''
}

function formatScore(value) {
  if (value === null || value === undefined || value === '') return '—'
  const number = Number(value)
  if (!Number.isFinite(number)) return value
  return number.toFixed(2).replace(/\.?0+$/, '')
}

export default function CalculatorIndex({
  partner_options: partnerOptions = [],
  selection = {},
  initiator = null,
  target = null,
  compatibility = null,
  roi = null,
  onboarding_steps: onboardingSteps = [],
}) {
  const copy = ru.calculator
  const common = ru.common

  return (
    <div className={styles.page}>
      <Head title={copy.title} />

      <header className={styles.header}>
        <Link className={styles.brand} href="/">
          Sharix
        </Link>
        <nav className={styles.nav}>
          <Link href="/">{common.home}</Link>
          <Link href="/partners">{common.partners}</Link>
          <Link href="/game">{common.game}</Link>
          <a href="#calculator">{common.calculator}</a>
          <a href="#telegram">{common.telegram}</a>
        </nav>
        <Link className={styles.primaryLink} href="/#telegram">
          {common.onboarding} в Telegram
        </Link>
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div>
            <p className={styles.kicker}>{copy.hero_kicker}</p>
            <h1>{copy.hero_title}</h1>
            <p className={styles.heroText}>{copy.hero_text}</p>
          </div>
          <div className={styles.summaryPanel}>
            <div>
              <span>{copy.selection[0]}</span>
              <strong>{initiator?.company_name || '—'}</strong>
            </div>
            <div>
              <span>{copy.selection[1]}</span>
              <strong>{target?.company_name || '—'}</strong>
            </div>
            <div>
              <span>{copy.selection[2]}</span>
              <strong>{compatibility ? copy.status_ready : copy.status_pick}</strong>
            </div>
          </div>
        </section>

        <section className={styles.grid} id="calculator">
          <article className={styles.card}>
            <h2>{copy.pair}</h2>
            <form className={styles.form} method="get">
              <label>
                {copy.initiator}
                <select name="initiator_id" defaultValue={selection.initiator_id || ''}>
                  <option value="">{copy.choose_partner}</option>
                  {partnerOptions.map((partner) => (
                    <option key={partner.id} value={partner.id}>
                      {partner.label} · {partner.level}
                    </option>
                  ))}
                </select>
              </label>

              <label>
                {copy.target}
                <select name="target_id" defaultValue={selection.target_id || ''}>
                  <option value="">{copy.choose_partner}</option>
                  {partnerOptions.map((partner) => (
                    <option key={partner.id} value={partner.id}>
                      {partner.label} · {partner.level}
                    </option>
                  ))}
                </select>
              </label>

              <div className={styles.actions}>
                <button className={styles.applyButton} type="submit">
                  {copy.calculate}
                </button>
                <Link className={styles.resetButton} href="/calculator">
                  {copy.reset}
                </Link>
              </div>
            </form>
          </article>

          <article className={styles.card}>
            <h2>{copy.onboarding_bridge}</h2>
            <div className={styles.steps}>
              {onboardingSteps.map((step, index) => (
                <div className={styles.step} key={step.title}>
                  <span>0{index + 1}</span>
                  <div>
                    <strong>{step.title}</strong>
                    <p>{step.text}</p>
                  </div>
                </div>
              ))}
            </div>
          </article>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <h2>{copy.compatibility.title}</h2>
            {compatibility ? (
              <>
                <div className={styles.bigValue}>{Math.round(compatibility.percentage)}%</div>
                <p className={styles.lead}>{compatibility.recommendation?.message}</p>
                <div className={styles.breakdown}>
                  <div>
                    <span>{copy.compatibility.fields[0]}</span>
                    <strong>{formatScore(compatibility.details?.niche_match)}</strong>
                  </div>
                  <div>
                    <span>{copy.compatibility.fields[1]}</span>
                    <strong>{formatScore(compatibility.details?.geo_match)}</strong>
                  </div>
                  <div>
                    <span>{copy.compatibility.fields[2]}</span>
                    <strong>{formatScore(compatibility.details?.kpi_match)}</strong>
                  </div>
                  <div>
                    <span>{copy.compatibility.fields[3]}</span>
                    <strong>{formatScore(compatibility.details?.service_complementarity)}</strong>
                  </div>
                </div>
              </>
            ) : (
              <p className={styles.emptyNote}>{copy.compatibility.empty}</p>
            )}
          </article>

          <article className={styles.card}>
            <h2>{copy.roi.title}</h2>
            {roi ? (
              <>
                <div className={styles.bigValue}>{roi.roi}%</div>
                <p className={styles.lead}>{roi.recommendation?.message}</p>
                <div className={styles.breakdown}>
                  <div>
                    <span>{copy.roi.fields[0]}</span>
                    <strong>{roi.projected_revenue}</strong>
                  </div>
                  <div>
                    <span>{copy.roi.fields[1]}</span>
                    <strong>{roi.total_cost}</strong>
                  </div>
                  <div>
                    <span>{copy.roi.fields[2]}</span>
                    <strong>{roi.net_profit}</strong>
                  </div>
                  <div>
                    <span>{copy.roi.fields[3]}</span>
                    <strong>{roi.payback_estimate?.description || '—'}</strong>
                  </div>
                </div>
              </>
            ) : (
              <p className={styles.emptyNote}>{copy.roi.empty}</p>
            )}
          </article>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <h2>{copy.initiator}</h2>
            {initiator ? (
              <div className={styles.profile}>
                <strong>{initiator.company_name}</strong>
                <p>
                  {initiator.level} · {initiator.niche} · {initiator.geo}
                </p>
                <div className={styles.tags}>
                  <span>{initiator.budget}</span>
                  <span>{initiator.verified ? common.verified_yes : common.verified_no}</span>
                </div>
                <div className={styles.list}>
                  {initiator.services?.map((service) => (
                    <div className={styles.row} key={service.name}>
                      <span>{service.name}</span>
                      <strong>{service.price_range}</strong>
                    </div>
                  ))}
                </div>
              </div>
            ) : (
              <p className={styles.emptyNote}>{copy.partner_not_selected}</p>
            )}
          </article>

          <article className={styles.card}>
            <h2>{copy.target}</h2>
            {target ? (
              <div className={styles.profile}>
                <strong>{target.company_name}</strong>
                <p>
                  {target.level} · {target.niche} · {target.geo}
                </p>
                <div className={styles.tags}>
                  <span>{target.budget}</span>
                  <span>{target.verified ? common.verified_yes : common.verified_no}</span>
                </div>
                <div className={styles.list}>
                  {target.services?.map((service) => (
                    <div className={styles.row} key={service.name}>
                      <span>{service.name}</span>
                      <strong>{service.price_range}</strong>
                    </div>
                  ))}
                </div>
              </div>
            ) : (
              <p className={styles.emptyNote}>{copy.partner_not_selected}</p>
            )}
          </article>
        </section>

        <WebFooter />
      </main>
    </div>
  )
}
