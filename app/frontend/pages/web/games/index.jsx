import { Head, Link, useForm } from '@inertiajs/react'

import styles from './index.module.css'

export default function GamesIndex({
  current_partner: currentPartner = null,
  room_options: roomOptions = {},
  joinable_sessions: joinableSessions = [],
  recent_sessions: recentSessions = [],
}) {
  const createForm = useForm({
    game_session: {
      name: 'Collabix room',
      max_rounds: roomOptions.max_rounds?.[1] || 8,
      max_participants: roomOptions.max_participants?.[1] || 6
    },
    partner_id: currentPartner?.id
  })

  const joinForm = useForm({
    join: {
      join_code: ''
    },
    partner_id: currentPartner?.id
  })

  return (
    <div className={styles.page}>
      <Head title="Collabix — game rooms" />

      <header className={styles.header}>
        <Link className={styles.brand} href="/">
          Collabix
        </Link>
        <nav className={styles.nav}>
          <Link href="/">Главная</Link>
          <Link href="/onboarding">Onboarding</Link>
          <Link href="/partners">Каталог</Link>
          <Link href="/calculator">Калькулятор</Link>
        </nav>
        <Link className={styles.primaryLink} href="/game">
          Refresh rooms
        </Link>
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div>
            <p className={styles.kicker}>Game room</p>
            <h1>Создайте комнату, войдите по коду и соберите участников в одном месте.</h1>
            <p className={styles.heroText}>
              Пока это REST-first shell, но уже с live-ready структурой: комнаты, участники, join code и стартовая
              конфигурация готовы к websocket layer.
            </p>
          </div>

          <aside className={styles.partnerCard}>
            <span>Текущий профиль</span>
            {currentPartner ? (
              <>
                <strong>{currentPartner.company_name}</strong>
                <p>
                  {currentPartner.level} · chips {currentPartner.chips_count}
                </p>
                <div className={styles.partnerMeta}>
                  <span>{currentPartner.verified ? 'verified' : 'unverified'}</span>
                  <span>{currentPartner.contact_email}</span>
                </div>
              </>
            ) : (
              <p>Профиль не найден. Сначала пройдите onboarding.</p>
            )}
          </aside>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Создать комнату</h2>
                <p>Модератор создаёт room и автоматически становится участником.</p>
              </div>
            </div>

            <form
              className={styles.form}
              onSubmit={(event) => {
                event.preventDefault()
                createForm.post('/game', { preserveScroll: true })
              }}
            >
              <label>
                Название
                <input
                  value={createForm.data.game_session.name}
                  onChange={(event) =>
                    createForm.setData('game_session', { ...createForm.data.game_session, name: event.target.value })
                  }
                />
              </label>

              <label>
                Раундов
                <select
                  value={createForm.data.game_session.max_rounds}
                  onChange={(event) =>
                    createForm.setData('game_session', {
                      ...createForm.data.game_session,
                      max_rounds: event.target.value
                    })
                  }
                >
                  {roomOptions.max_rounds?.map((value) => (
                    <option key={value} value={value}>
                      {value}
                    </option>
                  ))}
                </select>
              </label>

              <label>
                Макс. участников
                <select
                  value={createForm.data.game_session.max_participants}
                  onChange={(event) =>
                    createForm.setData('game_session', {
                      ...createForm.data.game_session,
                      max_participants: event.target.value
                    })
                  }
                >
                  {roomOptions.max_participants?.map((value) => (
                    <option key={value} value={value}>
                      {value}
                    </option>
                  ))}
                </select>
              </label>

              <button className={styles.primaryButton} type="submit" disabled={createForm.processing}>
                Создать room
              </button>
            </form>
          </article>

          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Войти по коду</h2>
                <p>Участник вставляет join code и попадает в существующую комнату.</p>
              </div>
            </div>

            <form
              className={styles.form}
              onSubmit={(event) => {
                event.preventDefault()
                joinForm.post('/game/join', { preserveScroll: true })
              }}
            >
              <label>
                Join code
                <input
                  value={joinForm.data.join.join_code}
                  onChange={(event) => joinForm.setData('join', { join_code: event.target.value })}
                  placeholder="ABC123"
                />
              </label>

              <button className={styles.secondaryButton} type="submit" disabled={joinForm.processing}>
                Присоединиться
              </button>
            </form>
          </article>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Joinable rooms</h2>
                <p>Комнаты, которые ещё ждут участников.</p>
              </div>
            </div>

            <div className={styles.list}>
              {joinableSessions.length > 0 ? joinableSessions.map((session) => (
                <Link className={styles.roomRow} href={`/game/${session.id}`} key={session.id}>
                  <div>
                    <strong>{session.name}</strong>
                    <p>
                      {session.join_code} · {session.participants_count}/{session.max_participants} · {session.status}
                    </p>
                  </div>
                  <span>Open</span>
                </Link>
              )) : (
                <div className={styles.emptyState}>Нет доступных комнат. Создайте новую.</div>
              )}
            </div>
          </article>

          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Recent rooms</h2>
                <p>Последние игровые комнаты для просмотра и быстрого входа.</p>
              </div>
            </div>

            <div className={styles.list}>
              {recentSessions.length > 0 ? recentSessions.map((session) => (
                <Link className={styles.roomRow} href={`/game/${session.id}`} key={session.id}>
                  <div>
                    <strong>{session.name}</strong>
                    <p>
                      {session.join_code} · {session.participants_count}/{session.max_participants} · round {session.current_round}
                    </p>
                  </div>
                  <span>{session.status}</span>
                </Link>
              )) : (
                <div className={styles.emptyState}>Пока нет комнат.</div>
              )}
            </div>
          </article>
        </section>
      </main>
    </div>
  )
}
