import { Head, Link } from '@inertiajs/react'

import styles from './index.module.css'

function buildParams(selection = {}) {
  const params = new URLSearchParams()
  if (selection.initiator_id) params.set('initiator_id', selection.initiator_id)
  if (selection.target_id) params.set('target_id', selection.target_id)
  const query = params.toString()
  return query ? `?${query}` : ''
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
  return (
    <div className={styles.page}>
      <Head title="Collabix — калькулятор" />

      <header className={styles.header}>
        <Link className={styles.brand} href="/">
          Collabix
        </Link>
        <nav className={styles.nav}>
          <Link href="/">Главная</Link>
          <Link href="/onboarding">Onboarding</Link>
          <Link href="/partners">Каталог</Link>
          <Link href="/game">Игра</Link>
          <a href="#calculator">Калькулятор</a>
        </nav>
        <Link className={styles.primaryLink} href="/#telegram">
          Telegram onboarding
        </Link>
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div>
            <p className={styles.kicker}>Compatibility & ROI</p>
            <h1>Выбирайте две компании и считайте совместимость и ROI без дублирования формул в клиенте.</h1>
            <p className={styles.heroText}>
              Веб-экран использует backend-сервисы расчёта, поэтому формулы остаются единой точкой правды для API,
              Telegram и будущих сценариев.
            </p>
          </div>
          <div className={styles.summaryPanel}>
            <div>
              <span>Выбор 1</span>
              <strong>{initiator?.company_name || '—'}</strong>
            </div>
            <div>
              <span>Выбор 2</span>
              <strong>{target?.company_name || '—'}</strong>
            </div>
            <div>
              <span>Статус</span>
              <strong>{compatibility ? 'Расчёт готов' : 'Выберите пару'}</strong>
            </div>
          </div>
        </section>

        <section className={styles.grid} id="calculator">
          <article className={styles.card}>
            <h2>Пара партнёров</h2>
            <form className={styles.form} method="get">
              <label>
                Инициатор
                <select name="initiator_id" defaultValue={selection.initiator_id || ''}>
                  <option value="">Выберите партнёра</option>
                  {partnerOptions.map((partner) => (
                    <option key={partner.id} value={partner.id}>
                      {partner.label} · {partner.level}
                    </option>
                  ))}
                </select>
              </label>

              <label>
                Таргет-партнёр
                <select name="target_id" defaultValue={selection.target_id || ''}>
                  <option value="">Выберите партнёра</option>
                  {partnerOptions.map((partner) => (
                    <option key={partner.id} value={partner.id}>
                      {partner.label} · {partner.level}
                    </option>
                  ))}
                </select>
              </label>

              <div className={styles.actions}>
                <button className={styles.applyButton} type="submit">
                  Рассчитать
                </button>
                <Link className={styles.resetButton} href="/calculator">
                  Сбросить
                </Link>
              </div>
            </form>
          </article>

          <article className={styles.card}>
            <h2>Onboarding bridge</h2>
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
            <h2>Совместимость</h2>
            {compatibility ? (
              <>
                <div className={styles.bigValue}>{Math.round(compatibility.percentage)}%</div>
                <p className={styles.lead}>{compatibility.recommendation?.message}</p>
                <div className={styles.breakdown}>
                  <div>
                    <span>Niche</span>
                    <strong>{compatibility.details?.niche_match}</strong>
                  </div>
                  <div>
                    <span>Geo</span>
                    <strong>{compatibility.details?.geo_match}</strong>
                  </div>
                  <div>
                    <span>KPI</span>
                    <strong>{compatibility.details?.kpi_match}</strong>
                  </div>
                  <div>
                    <span>Services</span>
                    <strong>{compatibility.details?.service_complementarity}</strong>
                  </div>
                </div>
              </>
            ) : (
              <p className={styles.emptyNote}>Выберите двух партнёров, чтобы увидеть score и рекомендации.</p>
            )}
          </article>

          <article className={styles.card}>
            <h2>ROI</h2>
            {roi ? (
              <>
                <div className={styles.bigValue}>{roi.roi}%</div>
                <p className={styles.lead}>{roi.recommendation?.message}</p>
                <div className={styles.breakdown}>
                  <div>
                    <span>Выручка</span>
                    <strong>{roi.projected_revenue}</strong>
                  </div>
                  <div>
                    <span>Затраты</span>
                    <strong>{roi.total_cost}</strong>
                  </div>
                  <div>
                    <span>Чистая прибыль</span>
                    <strong>{roi.net_profit}</strong>
                  </div>
                  <div>
                    <span>Окупаемость</span>
                    <strong>{roi.payback_estimate?.description || '—'}</strong>
                  </div>
                </div>
              </>
            ) : (
              <p className={styles.emptyNote}>ROI появится после выбора пары партнёров.</p>
            )}
          </article>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <h2>Инициатор</h2>
            {initiator ? (
              <div className={styles.profile}>
                <strong>{initiator.company_name}</strong>
                <p>
                  {initiator.level} · {initiator.niche} · {initiator.geo}
                </p>
                <div className={styles.tags}>
                  <span>{initiator.budget}</span>
                  <span>{initiator.verified ? 'verified' : 'unverified'}</span>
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
              <p className={styles.emptyNote}>Партнёр не выбран.</p>
            )}
          </article>

          <article className={styles.card}>
            <h2>Таргет-партнёр</h2>
            {target ? (
              <div className={styles.profile}>
                <strong>{target.company_name}</strong>
                <p>
                  {target.level} · {target.niche} · {target.geo}
                </p>
                <div className={styles.tags}>
                  <span>{target.budget}</span>
                  <span>{target.verified ? 'verified' : 'unverified'}</span>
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
              <p className={styles.emptyNote}>Партнёр не выбран.</p>
            )}
          </article>
        </section>
      </main>
    </div>
  )
}
