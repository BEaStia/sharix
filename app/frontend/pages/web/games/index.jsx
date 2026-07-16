import { Head, Link, useForm } from '@inertiajs/react'

import WebFooter from '../../../components/web_footer'
import { ru } from '../../../lib/i18n'
import styles from './index.module.css'

function formatChipsCount(value, zeroText = '') {
  if (!value) return zeroText
  return `${value} фишек`
}

function humanValue(values, value) {
  return values?.[value] || value || '—'
}

export default function GamesIndex({
  current_partner: currentPartner = null,
  mini_app: miniApp = false,
  initial_join_code: initialJoinCode = '',
  room_options: roomOptions = {},
  joinable_sessions: joinableSessions = [],
  recent_sessions: recentSessions = [],
}) {
  const copy = ru.games.index
  const common = ru.common
  const pageClassName = miniApp ? `${styles.page} ${styles.miniAppPage}` : styles.page
  const gameIndexPath = miniApp && currentPartner?.id ? `/game?mini_app=1&partner_id=${currentPartner.id}` : '/game'
  const roomPath = (sessionId) => {
    const params = new URLSearchParams()
    if (currentPartner?.id) params.set('partner_id', currentPartner.id)
    if (miniApp) params.set('mini_app', '1')
    const query = params.toString()
    return `/game/${sessionId}${query ? `?${query}` : ''}`
  }
  const createForm = useForm({
    game_session: {
      name: 'Комната Sharix',
      max_rounds: roomOptions.max_rounds?.[1] || 8,
      max_participants: roomOptions.max_participants?.[1] || 6
    },
    partner_id: currentPartner?.id
  })

  const joinForm = useForm({
    join: {
      join_code: initialJoinCode || ''
    },
    partner_id: currentPartner?.id
  })

  return (
    <div className={pageClassName}>
      <Head title={copy.title} />

      <header className={styles.header}>
        <Link className={styles.brand} href="/">
          Sharix
        </Link>
        <nav className={styles.nav} aria-label="Основная навигация">
          <Link href="/">{common.home}</Link>
          <Link href="/partners">{common.partners}</Link>
          <Link href="/game">{common.game}</Link>
          <Link href="/calculator">{common.calculator}</Link>
          <Link href="#telegram">{common.telegram}</Link>
        </nav>
        <Link className={styles.primaryLink} href={gameIndexPath}>
          {copy.refresh}
        </Link>
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div>
            <p className={styles.kicker}>{miniApp ? copy.mini_app.kicker : copy.hero_kicker}</p>
            <h1>{miniApp ? copy.mini_app.title : copy.hero_title}</h1>
            <p className={styles.heroText}>{miniApp ? copy.mini_app.text : copy.hero_text}</p>
          </div>

          <aside className={styles.partnerCard}>
            <span>{copy.current_profile}</span>
            {currentPartner ? (
              <>
                <strong>{currentPartner.company_name}</strong>
                <p>
                  {humanValue(common.level_values, currentPartner.level)}
                  {currentPartner.chips_count
                    ? ` · ${formatChipsCount(currentPartner.chips_count)}`
                    : ` · ${copy.chips_zero}`}
                </p>
                <div className={styles.partnerMeta}>
                  <span>{currentPartner.verified ? common.verified_yes : common.verified_no}</span>
                  <span>{currentPartner.contact_email}</span>
                </div>
              </>
            ) : (
              <p>{copy.room_not_found}</p>
            )}
          </aside>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>{copy.create_room.title}</h2>
                <p>{copy.create_room.text}</p>
                <p className={styles.sectionNote}>{copy.create_room.room_size_note}</p>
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
                {copy.create_room.name}
                <input
                  value={createForm.data.game_session.name}
                  onChange={(event) =>
                    createForm.setData('game_session', { ...createForm.data.game_session, name: event.target.value })
                  }
                />
              </label>

              <label>
                {copy.create_room.rounds}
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
                {copy.create_room.participants}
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
                <span className={styles.formHint}>{copy.create_room.participants_hint}</span>
              </label>

              <button className={styles.primaryButton} type="submit" disabled={createForm.processing}>
                {copy.create_room.submit}
              </button>
            </form>
          </article>

          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>{copy.join_room.title}</h2>
                <p>{copy.join_room.text}</p>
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
                {copy.join_room.code}
                <input
                  value={joinForm.data.join.join_code}
                  onChange={(event) => joinForm.setData('join', { join_code: event.target.value })}
                  placeholder="ABC123"
                />
              </label>

              <button className={styles.secondaryButton} type="submit" disabled={joinForm.processing}>
                {copy.join_room.submit}
              </button>
            </form>
          </article>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>{copy.available_rooms.title}</h2>
                <p>{copy.available_rooms.text}</p>
              </div>
            </div>

            <div className={styles.list}>
              {joinableSessions.length > 0 ? joinableSessions.map((session) => (
                <Link className={styles.roomRow} href={roomPath(session.id)} key={session.id}>
                  <div>
                    <strong>{session.name}</strong>
                    <p>
                      {session.join_code} · {session.participants_count}/{session.max_participants} · {session.status}
                    </p>
                  </div>
                  <span>{copy.available_rooms.open}</span>
                </Link>
              )) : (
                <div className={styles.emptyState}>{copy.available_rooms.empty}</div>
              )}
            </div>
          </article>

          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>{copy.recent_rooms.title}</h2>
                <p>{copy.recent_rooms.text}</p>
              </div>
            </div>

            <div className={styles.list}>
              {recentSessions.length > 0 ? recentSessions.map((session) => (
                <Link className={styles.roomRow} href={roomPath(session.id)} key={session.id}>
                  <div>
                    <strong>{session.name}</strong>
                    <p>
                      {session.join_code} · {session.participants_count}/{session.max_participants} · round {session.current_round}
                    </p>
                  </div>
                  <span>{session.status}</span>
                </Link>
              )) : (
                <div className={styles.emptyState}>{copy.recent_rooms.empty}</div>
              )}
            </div>
          </article>
        </section>

        <WebFooter />
      </main>
    </div>
  )
}
