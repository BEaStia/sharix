import { Head } from '@inertiajs/react'

import styles from './index.module.css'

function formatValue(value) {
  if (!value) return '—'
  return value
}

export default function Home({ stats = [], hero_partner = null, partner_cards = [], game_cards = [], footer_note = '' }) {
  return (
    <div className={styles.page}>
      <Head title="Collabix — web MVP" />

      <header className={styles.header}>
        <div className={styles.brand}>Collabix</div>
        <nav className={styles.nav}>
          <a href="/onboarding">Onboarding</a>
          <a href="/partners">Каталог</a>
          <a href="#catalog">Лендинг</a>
          <a href="/game">Игра</a>
          <a href="/calculator">Калькулятор</a>
          <a href="#telegram">Telegram</a>
        </nav>
        <a className={styles.loginButton} href="#telegram">
          Войти
        </a>
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div className={styles.heroCopy}>
            <h1>Находите партнёров, считайте синергию, запускайте коллаборации.</h1>
            <p>
              Collabix объединяет каталог партнёров, ROI-расчёты, игровые квесты и Telegram onboarding в одном web-интерфейсе.
              Поиск работает по нишам, географии, бюджету, KPI и услугам.
            </p>
            <div className={styles.ctaRow}>
              <a className={styles.primaryCta} href="/partners">
                Открыть каталог
              </a>
              <a className={styles.secondaryCta} href="/onboarding">
                Начать onboarding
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
                <p>Профиль и расчёт</p>
                <h2>{formatValue(hero_partner?.company_name)}</h2>
              </div>
              <span className={styles.panelFlag}>{hero_partner?.contact_policy || 'Контакты по правилам доступа'}</span>
            </div>

            <div className={styles.filterGrid}>
              {['Ниша', 'Гео', 'Бюджет', 'KPI'].map((label) => (
                <div className={styles.filterChip} key={label}>
                  {label}
                </div>
              ))}
            </div>

            <div className={styles.previewGrid}>
              <div className={styles.previewBlock}>
                <span>Ниша</span>
                <strong>{formatValue(hero_partner?.niche)}</strong>
              </div>
              <div className={styles.previewBlock}>
                <span>Гео</span>
                <strong>{formatValue(hero_partner?.geo)}</strong>
              </div>
              <div className={styles.previewBlock}>
                <span>Бюджет</span>
                <strong>{formatValue(hero_partner?.budget)}</strong>
              </div>
              <div className={styles.previewBlock}>
                <span>Рейтинг</span>
                <strong>{formatValue(hero_partner?.rating?.toFixed?.(1) || hero_partner?.rating)}</strong>
              </div>
            </div>

            <div className={styles.kpiRow}>
              <div className={styles.kpiPill}>Средний чек: {formatValue(hero_partner?.kpi?.average_check)}</div>
              <div className={styles.kpiPill}>NPS: {formatValue(hero_partner?.kpi?.nps_score)}</div>
              <div className={styles.kpiPill}>Цикл сделки: {formatValue(hero_partner?.kpi?.deal_cycle_days)}</div>
            </div>

            <div className={styles.roiCard}>
              <div>
                <span>Синергия</span>
                <strong>ROI-предпросмотр</strong>
              </div>
              <div className={styles.roiValue}>72%</div>
              <p>
                Неплохая точка входа для коллаборации: добавьте кросс-промо, один совместный продукт и отдельный контактный слот.
              </p>
            </div>
          </aside>
        </section>

        <section className={styles.discoverySection} id="catalog">
          <div className={styles.sectionHeader}>
            <h2>Каталог партнёров</h2>
            <p>Карточки подтягиваются из текущего backend и готовы к будущим фильтрам по KPI и цене услуг.</p>
          </div>

          <div className={styles.partnerGrid}>
            {partner_cards.map((partner, index) => (
              <article className={styles.partnerCard} key={`${partner.company_name}-${index}`}>
                {index === 0 ? <div className={styles.matchLabel}>Лучший матч</div> : null}
                <div className={styles.partnerTop}>
                  <div>
                    <h3>{partner.company_name}</h3>
                    <p>
                      {partner.niche} · {partner.geo}
                    </p>
                  </div>
                  <span className={partner.verified ? styles.verified : styles.pending}>
                    {partner.verified ? 'Проверен' : 'На проверке'}
                  </span>
                </div>

                <div className={styles.partnerMeta}>
                  <div>
                    <span>Бюджет</span>
                    <strong>{partner.budget}</strong>
                  </div>
                  <div>
                    <span>Уровень</span>
                    <strong>{partner.level}</strong>
                  </div>
                  <div>
                    <span>Рейтинг</span>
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
                  <span>Средний чек: {partner.kpi?.average_check}</span>
                  <span>NPS: {partner.kpi?.nps_score}</span>
                  <span>Цикл сделки: {partner.kpi?.deal_cycle_days}</span>
                </div>
              </article>
            ))}
          </div>
        </section>

        <section className={styles.gameSection} id="game">
          <div className={styles.sectionHeader}>
            <h2>Как работает игра</h2>
            <p>Три ядра продукта, из которых дальше растут квесты, голосование и финальная договорённость.</p>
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
            <h2>Telegram остаётся быстрым входом</h2>
            <p>
              Веб-версия берёт на себя каталог и расчёты, а бот — первичную регистрацию, квесты и короткие игровые шаги.
            </p>
          </div>
          <div className={styles.telegramCard}>
            <strong>Onboarding через Telegram</strong>
            <p>{footer_note}</p>
          </div>
        </section>
      </main>
    </div>
  )
}
