import { Head, Link, useForm } from '@inertiajs/react'

import styles from './show.module.css'

export default function GamesShow({ room = null, current_partner: currentPartner = null, can_join: canJoin = false, can_start: canStart = false, actions = {} }) {
  const joinForm = useForm({
    join: {
      join_code: room?.join_code || ''
    },
    partner_id: currentPartner?.id
  })

  if (!room) return null

  return (
    <div className={styles.page}>
      <Head title={`Collabix game — ${room.name}`} />

      <header className={styles.header}>
        <Link className={styles.brand} href="/game">
          ← Rooms
        </Link>
        <nav className={styles.nav}>
          <Link href="/">Главная</Link>
          <Link href="/partners">Каталог</Link>
          <Link href="/onboarding">Onboarding</Link>
        </nav>
        <Link className={styles.primaryLink} href="/game">
          Back to rooms
        </Link>
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div>
            <p className={styles.kicker}>Game room</p>
            <h1>{room.name}</h1>
            <p className={styles.heroText}>
              Live room state is already backed by server state. This shell is the place where websocket updates will
              later paint turn changes, timers and voting.
            </p>
          </div>

          <aside className={styles.metaCard}>
            <div>
              <span>Join code</span>
              <strong>{room.join_code}</strong>
            </div>
            <div>
              <span>Status</span>
              <strong>{room.status}</strong>
            </div>
            <div>
              <span>Round</span>
              <strong>{room.current_round}/{room.max_rounds}</strong>
            </div>
            <div>
              <span>Participants</span>
              <strong>{room.participants_count}/{room.max_participants}</strong>
            </div>
          </aside>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Participants</h2>
                <p>Комната и очерёдность участников приходят с backend.</p>
              </div>
            </div>

            <div className={styles.participantList}>
              {room.participants?.map((participant) => (
                <div className={styles.participantRow} key={participant.id}>
                  <div>
                    <strong>{participant.partner.company_name}</strong>
                    <p>
                      position {participant.position} · level {participant.level} · chips {participant.chips}
                    </p>
                  </div>
                  <span>{participant.is_current_turn ? 'current turn' : `#${participant.turn_order}`}</span>
                </div>
              ))}
            </div>
          </article>

          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Current turn</h2>
                <p>Серверная state machine, готовая к websocket delivery.</p>
              </div>
            </div>

            {room.current_turn ? (
              <div className={styles.highlight}>
                <strong>{room.current_turn.company_name}</strong>
                <p>
                  position {room.current_turn.position} · level {room.current_turn.level}
                </p>
              </div>
            ) : (
              <div className={styles.highlight}>
                <strong>Нет активного хода</strong>
                <p>Комната ещё ждёт старта или пока не назначен current turn.</p>
              </div>
            )}

            <div className={styles.actionStack}>
              {canJoin ? (
                <button className={styles.secondaryButton} type="button" onClick={() => joinForm.post(actions.join_path || '/game/join', { preserveScroll: true })} disabled={joinForm.processing}>
                  Join room
                </button>
              ) : null}
              {canStart ? (
                <div className={styles.note}>
                  Модератор может начать игру через существующий API; этот экран уже готов к подключению live action.
                </div>
              ) : null}
              <Link className={styles.secondaryLink} href="/game">
                Open room list
              </Link>
            </div>
          </article>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Leaderboard</h2>
                <p>Пока это серверный snapshot; позже сюда придут realtime updates.</p>
              </div>
            </div>

            <div className={styles.list}>
              {room.leaderboard?.length > 0 ? room.leaderboard.map((entry, index) => (
                <div className={styles.listRow} key={`${entry.partner_id}-${index}`}>
                  <span>#{index + 1}</span>
                  <strong>{entry.company_name}</strong>
                  <span>{entry.chips} chips</span>
                </div>
              )) : (
                <div className={styles.emptyState}>Нет данных leaderboard.</div>
              )}
            </div>
          </article>

          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Room state</h2>
                <p>Минимальный набор полей, который нужен для reconnect и будущих websocket updates.</p>
              </div>
            </div>

            <div className={styles.stateGrid}>
              <div>
                <span>Session id</span>
                <strong>{room.id}</strong>
              </div>
              <div>
                <span>Started</span>
                <strong>{room.state?.started_at || '—'}</strong>
              </div>
              <div>
                <span>Finished</span>
                <strong>{room.state?.finished_at || '—'}</strong>
              </div>
              <div>
                <span>Special cells</span>
                <strong>{room.special_cells?.length || 0}</strong>
              </div>
            </div>
          </article>
        </section>

        <section className={styles.card}>
          <div className={styles.sectionHeader}>
            <div>
              <h2>Round collaborations</h2>
              <p>Сейчас показываем snapshot текущего круга; websocket слой позже будет пушить changes.</p>
            </div>
          </div>

          <div className={styles.collaborationGrid}>
            {room.round_collaborations?.length > 0 ? room.round_collaborations.map((collaboration) => (
              <article className={styles.collaborationCard} key={collaboration.id}>
                <h3>{collaboration.title}</h3>
                <p>{collaboration.description}</p>
                <div className={styles.collabMeta}>
                  <span>{collaboration.initiator?.company_name}</span>
                  <span>{collaboration.target?.company_name}</span>
                  <span>{collaboration.votes_count} votes</span>
                </div>
              </article>
            )) : (
              <div className={styles.emptyState}>Пока нет коллабораций текущего раунда.</div>
            )}
          </div>
        </section>
      </main>
    </div>
  )
}
