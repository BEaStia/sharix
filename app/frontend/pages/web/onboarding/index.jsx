import { Head, Link, useForm } from '@inertiajs/react'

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
  service_duration_days: ''
}

function normalizeDraft(draft = {}) {
  return { ...fieldDefaults, ...draft }
}

export default function OnboardingIndex({ draft = {}, profile = null, options = {}, status = {} }) {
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
      <Head title="Collabix — onboarding" />

      <header className={styles.header}>
        <Link className={styles.brand} href="/">
          Collabix
        </Link>
        <nav className={styles.nav}>
          <Link href="/">Главная</Link>
          <Link href="/partners">Каталог</Link>
          <Link href="/calculator">Калькулятор</Link>
        </nav>
        <Link className={styles.primaryLink} href="/partners">
          Перейти в каталог
        </Link>
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div>
            <p className={styles.kicker}>Onboarding</p>
            <h1>Создайте профиль компании и сохраните черновик прямо в браузере.</h1>
            <p className={styles.heroText}>
              Этот экран не притворяется полноценным кабинетом: он просто даёт пользователю стабильную точку входа,
              сохраняет draft в session и создаёт реальный профиль в backend, когда вы готовы отправить форму.
            </p>
          </div>

          <aside className={styles.statusCard}>
            <span>{status.title}</span>
            <strong>{status.text}</strong>
            <div className={styles.statusPills}>
              <span>draft → session</span>
              <span>submit → partner</span>
              <span>resume → same browser</span>
            </div>
          </aside>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Профиль компании</h2>
                <p>Базовые данные, которые потом используются в каталоге и расчётах.</p>
              </div>
              <div className={styles.inlineActions}>
                <button
                  className={styles.secondaryButton}
                  type="button"
                  onClick={() => form.post('/onboarding/draft', { preserveScroll: true })}
                  disabled={form.processing}
                >
                  Сохранить черновик
                </button>
                <button
                  className={styles.primaryButton}
                  type="button"
                  onClick={() => form.post('/onboarding/submit', { preserveScroll: true })}
                  disabled={form.processing}
                >
                  Сохранить профиль
                </button>
              </div>
            </div>

            <div className={styles.formGrid}>
              <label>
                Название компании
                <input value={form.data.onboarding.company_name} onChange={(event) => setField('company_name', event.target.value)} />
              </label>

              <label>
                Сайт
                <input value={form.data.onboarding.website} onChange={(event) => setField('website', event.target.value)} />
              </label>

              <label>
                ИНН
                <input value={form.data.onboarding.inn} onChange={(event) => setField('inn', event.target.value)} />
              </label>

              <label>
                Контактный email
                <input type="email" value={form.data.onboarding.contact_email} onChange={(event) => setField('contact_email', event.target.value)} />
              </label>

              <label>
                Телефон
                <input value={form.data.onboarding.contact_phone} onChange={(event) => setField('contact_phone', event.target.value)} />
              </label>

              <label>
                Telegram
                <input value={form.data.onboarding.telegram_username} onChange={(event) => setField('telegram_username', event.target.value)} />
              </label>

              <label className={styles.fullWidth}>
                Описание
                <textarea rows="4" value={form.data.onboarding.description} onChange={(event) => setField('description', event.target.value)} />
              </label>
            </div>
          </article>

          <article className={styles.card}>
            <h2>Рынок и KPI</h2>
            <div className={styles.formGrid}>
              <label>
                Ниша
                <select value={form.data.onboarding.niche_id} onChange={(event) => setField('niche_id', event.target.value)}>
                  <option value="">Выберите нишу</option>
                  {options.niches?.map(([id, name]) => (
                    <option key={id} value={id}>
                      {name}
                    </option>
                  ))}
                </select>
              </label>

              <label>
                Гео
                <select value={form.data.onboarding.location_id} onChange={(event) => setField('location_id', event.target.value)}>
                  <option value="">Выберите гео</option>
                  {options.locations?.map(([id, name]) => (
                    <option key={id} value={id}>
                      {name}
                    </option>
                  ))}
                </select>
              </label>

              <label>
                Уровень
                <select value={form.data.onboarding.level} onChange={(event) => setField('level', event.target.value)}>
                  {options.levels?.map(([label, value]) => (
                    <option key={value} value={value}>
                      {label}
                    </option>
                  ))}
                </select>
              </label>

              <label>
                Тип пользователя
                <select value={form.data.onboarding.partner_type} onChange={(event) => setField('partner_type', event.target.value)}>
                  {options.partner_types?.map(([label, value]) => (
                    <option key={value} value={value}>
                      {label}
                    </option>
                  ))}
                </select>
              </label>

              <label>
                Бюджет на коллаборации
                <input type="number" min="0" value={form.data.onboarding.collaboration_budget} onChange={(event) => setField('collaboration_budget', event.target.value)} />
              </label>

              <label>
                Средний чек
                <input type="number" min="0" value={form.data.onboarding.average_check} onChange={(event) => setField('average_check', event.target.value)} />
              </label>

              <label>
                NPS
                <input type="number" min="0" max="100" value={form.data.onboarding.nps_score} onChange={(event) => setField('nps_score', event.target.value)} />
              </label>

              <label>
                Цикл сделки, дней
                <input type="number" min="1" value={form.data.onboarding.deal_cycle_days} onChange={(event) => setField('deal_cycle_days', event.target.value)} />
              </label>

              <label>
                Клиентов в месяц
                <input type="number" min="0" value={form.data.onboarding.monthly_clients} onChange={(event) => setField('monthly_clients', event.target.value)} />
              </label>

              <label>
                Конверсия, %
                <input type="number" min="0" max="100" step="0.1" value={form.data.onboarding.conversion_rate} onChange={(event) => setField('conversion_rate', event.target.value)} />
              </label>
            </div>
          </article>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <h2>Первичная услуга</h2>
            <div className={styles.formGrid}>
              <label className={styles.fullWidth}>
                Название услуги
                <input value={form.data.onboarding.service_name} onChange={(event) => setField('service_name', event.target.value)} />
              </label>

              <label>
                Цена от
                <input type="number" min="0" value={form.data.onboarding.service_price_from} onChange={(event) => setField('service_price_from', event.target.value)} />
              </label>

              <label>
                Цена до
                <input type="number" min="0" value={form.data.onboarding.service_price_to} onChange={(event) => setField('service_price_to', event.target.value)} />
              </label>

              <label>
                Длительность, дней
                <input type="number" min="1" value={form.data.onboarding.service_duration_days} onChange={(event) => setField('service_duration_days', event.target.value)} />
              </label>
            </div>
          </article>

          <article className={styles.card}>
            <h2>Saved profile state</h2>
            {profile ? (
              <div className={styles.profileBox}>
                <strong>{profile.company_name}</strong>
                <p>
                  {profile.niche} · {profile.geo} · {profile.level}
                </p>
                <div className={styles.profileRows}>
                  <div>
                    <span>Budget</span>
                    <strong>{profile.budget}</strong>
                  </div>
                  <div>
                    <span>Contact</span>
                    <strong>{profile.contact_email}</strong>
                  </div>
                  <div>
                    <span>Verified</span>
                    <strong>{profile.verified ? 'yes' : 'no'}</strong>
                  </div>
                </div>

                <div className={styles.profileRows}>
                  <div>
                    <span>Average check</span>
                    <strong>{profile.kpi?.average_check || '—'}</strong>
                  </div>
                  <div>
                    <span>NPS</span>
                    <strong>{profile.kpi?.nps_score || '—'}</strong>
                  </div>
                  <div>
                    <span>Deal cycle</span>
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
                <p>Пока профиль не сохранён. Заполните поля и нажмите "Сохранить профиль".</p>
              </div>
            )}

            <div className={styles.footerActions}>
              <Link className={styles.secondaryLink} href="/calculator">
                Проверить ROI
              </Link>
              <Link className={styles.secondaryLink} href="/partners">
                Открыть каталог
              </Link>
              <button className={styles.resetButton} type="button" onClick={() => form.delete('/onboarding', { preserveScroll: true })} disabled={form.processing}>
                Сбросить состояние
              </button>
            </div>
          </article>
        </section>
      </main>
    </div>
  )
}
