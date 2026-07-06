import { Head, Link, useForm } from '@inertiajs/react'

import WebFooter from '../../../components/web_footer'
import { ru } from '../../../lib/i18n'
import styles from './index.module.css'

const fieldDefaults = {
  company_name: '',
  website: '',
  inn: '',
  description: '',
  contact_email: '',
  contact_phone: '',
  telegram_username: '',
  collaboration_budget: '',
  niche_id: '',
  location_id: '',
  level: 'local',
  partner_type: 'owner',
  average_check: '',
  nps_score: '',
  deal_cycle_days: '',
  monthly_clients: '',
  conversion_rate: '',
  service_name: '',
  service_price_from: '',
  service_price_to: '',
  service_duration_days: '',
  llm_assistance_enabled: false
}

function normalizeDraft(draft = {}) {
  const llmEnabled = draft.llm_assistance_enabled === true || ['1', 'true', 'on'].includes(draft.llm_assistance_enabled)
  return { ...fieldDefaults, ...draft, llm_assistance_enabled: llmEnabled }
}

export default function OnboardingIndex({ draft = {}, profile = null, options = {}, status = {} }) {
  const copy = ru.onboarding
  const common = ru.common
  const initialData = normalizeDraft(draft)
  const form = useForm({ onboarding: initialData })

  const setField = (key, value) => {
    form.setData('onboarding', {
      ...form.data.onboarding,
      [key]: value
    })
  }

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
          <Link href="#telegram">{common.telegram}</Link>
        </nav>
        <Link className={styles.primaryLink} href="/partners">
          {common.open_catalog}
        </Link>
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div>
            <p className={styles.kicker}>{copy.hero_kicker}</p>
            <h1>{copy.hero_title}</h1>
            <p className={styles.heroText}>{copy.hero_text}</p>
          </div>

          <aside className={styles.statusCard}>
            <span>{status.title}</span>
            <strong>{status.text}</strong>
            <div className={styles.statusPills}>
              <span>{copy.status.draft}</span>
              <span>{copy.status.profile}</span>
              <span>{copy.status.resume}</span>
            </div>
          </aside>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>{copy.company.title}</h2>
                <p>{copy.company.text}</p>
              </div>
              <div className={styles.inlineActions}>
                <button
                  className={styles.secondaryButton}
                  type="button"
                  onClick={() => form.post('/onboarding/draft', { preserveScroll: true })}
                  disabled={form.processing}
                >
                  {copy.company.save_draft}
                </button>
                <button
                  className={styles.primaryButton}
                  type="button"
                  onClick={() => form.post('/onboarding/submit', { preserveScroll: true })}
                  disabled={form.processing}
                >
                  {copy.company.save_profile}
                </button>
              </div>
            </div>

            <div className={styles.formGrid}>
              <label>
                {copy.company.name}
                <input value={form.data.onboarding.company_name} onChange={(event) => setField('company_name', event.target.value)} />
              </label>

              <label>
                {copy.company.website}
                <input value={form.data.onboarding.website} onChange={(event) => setField('website', event.target.value)} />
              </label>

              <label>
                {copy.company.inn}
                <input value={form.data.onboarding.inn} onChange={(event) => setField('inn', event.target.value)} />
              </label>

              <label>
                {copy.company.email}
                <input type="email" value={form.data.onboarding.contact_email} onChange={(event) => setField('contact_email', event.target.value)} />
              </label>

              <label>
                {copy.company.phone}
                <input value={form.data.onboarding.contact_phone} onChange={(event) => setField('contact_phone', event.target.value)} />
              </label>

              <label>
                {copy.company.telegram}
                <input value={form.data.onboarding.telegram_username} onChange={(event) => setField('telegram_username', event.target.value)} />
              </label>

              <label className={styles.fullWidth}>
                {copy.company.description}
                <textarea rows="4" value={form.data.onboarding.description} onChange={(event) => setField('description', event.target.value)} />
              </label>
            </div>
          </article>

          <article className={styles.card}>
            <h2>{copy.market.title}</h2>
            <div className={styles.formGrid}>
              <label>
                {copy.market.niche}
                <select value={form.data.onboarding.niche_id} onChange={(event) => setField('niche_id', event.target.value)}>
                  <option value="">{copy.market.choose_niche}</option>
                  {options.niches?.map(([id, name]) => (
                    <option key={id} value={id}>
                      {name}
                    </option>
                  ))}
                </select>
              </label>

              <label>
                {copy.market.geo}
                <select value={form.data.onboarding.location_id} onChange={(event) => setField('location_id', event.target.value)}>
                  <option value="">{copy.market.choose_geo}</option>
                  {options.locations?.map(([id, name]) => (
                    <option key={id} value={id}>
                      {name}
                    </option>
                  ))}
                </select>
              </label>

              <label>
                {copy.market.level}
                <select value={form.data.onboarding.level} onChange={(event) => setField('level', event.target.value)}>
                  {options.levels?.map(([label, value]) => (
                    <option key={value} value={value}>
                      {label}
                    </option>
                  ))}
                </select>
              </label>

              <label>
                {copy.market.user_type}
                <select value={form.data.onboarding.partner_type} onChange={(event) => setField('partner_type', event.target.value)}>
                  {options.partner_types?.map(([label, value]) => (
                    <option key={value} value={value}>
                      {label}
                    </option>
                  ))}
                </select>
              </label>

              <label>
                {copy.market.budget}
                <input type="number" min="0" value={form.data.onboarding.collaboration_budget} onChange={(event) => setField('collaboration_budget', event.target.value)} />
              </label>

              <label>
                {copy.market.avg_check}
                <input type="number" min="0" value={form.data.onboarding.average_check} onChange={(event) => setField('average_check', event.target.value)} />
              </label>

              <label>
                {copy.market.nps}
                <input type="number" min="0" max="100" value={form.data.onboarding.nps_score} onChange={(event) => setField('nps_score', event.target.value)} />
              </label>

              <label>
                {copy.market.deal_cycle}
                <input type="number" min="1" value={form.data.onboarding.deal_cycle_days} onChange={(event) => setField('deal_cycle_days', event.target.value)} />
              </label>

              <label>
                {copy.market.monthly_clients}
                <input type="number" min="0" value={form.data.onboarding.monthly_clients} onChange={(event) => setField('monthly_clients', event.target.value)} />
              </label>

              <label>
                {copy.market.conversion}
                <input type="number" min="0" max="100" step="0.1" value={form.data.onboarding.conversion_rate} onChange={(event) => setField('conversion_rate', event.target.value)} />
              </label>
            </div>
          </article>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <h2>{copy.service.title}</h2>
            <div className={styles.formGrid}>
              <label className={styles.fullWidth}>
                {copy.service.name}
                <input value={form.data.onboarding.service_name} onChange={(event) => setField('service_name', event.target.value)} />
              </label>

              <label>
                {copy.service.price_from}
                <input type="number" min="0" value={form.data.onboarding.service_price_from} onChange={(event) => setField('service_price_from', event.target.value)} />
              </label>

              <label>
                {copy.service.price_to}
                <input type="number" min="0" value={form.data.onboarding.service_price_to} onChange={(event) => setField('service_price_to', event.target.value)} />
              </label>

              <label>
                {copy.service.duration}
                <input type="number" min="1" value={form.data.onboarding.service_duration_days} onChange={(event) => setField('service_duration_days', event.target.value)} />
              </label>
            </div>

            <label className={styles.consentField}>
              <input
                type="checkbox"
                checked={form.data.onboarding.llm_assistance_enabled}
                onChange={(event) => setField('llm_assistance_enabled', event.target.checked)}
              />
              <span>
                <strong>{copy.ai.title}</strong>
                <small>{copy.ai.text}</small>
              </span>
            </label>
          </article>

          <article className={styles.card}>
            <h2>{copy.saved.title}</h2>
            {profile ? (
              <div className={styles.profileBox}>
                <strong>{profile.company_name}</strong>
                <p>
                  {profile.niche} · {profile.geo} · {profile.level}
                </p>
                <div className={styles.profileRows}>
                  <div>
                    <span>{copy.saved.budget}</span>
                    <strong>{profile.budget}</strong>
                  </div>
                  <div>
                    <span>{copy.saved.contact}</span>
                    <strong>{profile.contact_email}</strong>
                  </div>
                  <div>
                    <span>{copy.saved.verification}</span>
                    <strong>{profile.verified ? copy.saved.yes : copy.saved.no}</strong>
                  </div>
                  <div>
                    <span>{copy.saved.ai_assistant}</span>
                    <strong>{profile.llm_assistance_enabled ? copy.saved.enabled : copy.saved.disabled}</strong>
                  </div>
                </div>

                <div className={styles.profileRows}>
                  <div>
                    <span>{copy.saved.avg_check}</span>
                    <strong>{profile.kpi?.average_check || '—'}</strong>
                  </div>
                  <div>
                    <span>{copy.saved.nps}</span>
                    <strong>{profile.kpi?.nps_score || '—'}</strong>
                  </div>
                  <div>
                    <span>{copy.saved.deal_cycle}</span>
                    <strong>{profile.kpi?.deal_cycle_days || '—'}</strong>
                  </div>
                </div>

                <div className={styles.savedServices}>
                  {profile.services?.map((service) => (
                    <div key={service.name} className={styles.savedService}>
                      <span>{service.name}</span>
                      <strong>{service.price_range}</strong>
                    </div>
                  ))}
                </div>
              </div>
            ) : (
              <div className={styles.emptyState}>
                <p>{copy.saved.empty}</p>
              </div>
            )}

            <div className={styles.footerActions}>
              <Link className={styles.secondaryLink} href="/calculator">
                {copy.saved.check_roi}
              </Link>
              <Link className={styles.secondaryLink} href="/partners">
                {copy.saved.open_catalog}
              </Link>
              <button className={styles.resetButton} type="button" onClick={() => form.delete('/onboarding', { preserveScroll: true })} disabled={form.processing}>
                {copy.saved.reset}
              </button>
            </div>
          </article>
        </section>

        <WebFooter />
      </main>
    </div>
  )
}
