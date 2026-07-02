import { Head, Link, router, useForm } from '@inertiajs/react'
import { createConsumer } from '@rails/actioncable'
import { useEffect, useMemo, useState } from 'react'

import styles from './show.module.css'

function formatCountdown(totalSeconds) {
  const safeSeconds = Math.max(0, totalSeconds)
  const minutes = Math.floor(safeSeconds / 60)
  const seconds = safeSeconds % 60

  return `${String(minutes).padStart(2, '0')}:${String(seconds).padStart(2, '0')}`
}

function cableConsumer() {
  if (typeof window === 'undefined') return null

  const protocol = window.location.protocol === 'https:' ? 'wss' : 'ws'
  return createConsumer(`${protocol}://${window.location.host}/cable`)
}

function updateArrayField(values, index, nextValue) {
  const next = [...values]
  next[index] = nextValue
  return next
}

export default function GamesShow({
  room = null,
  current_partner: currentPartner = null,
  can_join: canJoin = false,
  can_start: canStart = false,
  actions = {}
}) {
  const [roomState, setRoomState] = useState(room)
  const [banner, setBanner] = useState(null)
  const [now, setNow] = useState(Date.now())
  const [socketStatus, setSocketStatus] = useState('connecting')
  const [moderatorTargetId, setModeratorTargetId] = useState('')
  const [votingCollaborationId, setVotingCollaborationId] = useState(null)
  const joinForm = useForm({
    join: {
      join_code: room?.join_code || ''
    },
    partner_id: currentPartner?.id
  })
  const finalForm = useForm({
    target_partner_id: '',
    title: '',
    description: '',
    hypotheses: ['', '', '']
  })
  const agreementForm = useForm({
    collaboration_id: '',
    agreement_text: ''
  })
  const consumer = useMemo(() => cableConsumer(), [])
  const isModerator = Boolean(currentPartner?.id && roomState?.moderator?.id === currentPartner.id)

  const refreshRoomState = () => {
    if (!actions.state_path) return Promise.resolve()

    return fetch(actions.state_path, {
      headers: {
        Accept: 'application/json'
      }
    })
      .then((response) => response.json())
      .then((payload) => {
        if (payload?.room) {
          setRoomState(payload.room)
        }
      })
      .catch(() => {})
  }

  useEffect(() => {
    setRoomState(room)
  }, [room])

  useEffect(() => {
    const timerId = window.setInterval(() => setNow(Date.now()), 1000)
    return () => window.clearInterval(timerId)
  }, [])

  useEffect(() => {
    if (!banner) return undefined

    const timeoutId = window.setTimeout(() => setBanner(null), 4000)
    return () => window.clearTimeout(timeoutId)
  }, [banner])

  useEffect(() => {
    if (!consumer || !roomState?.id) return undefined

    const subscription = consumer.subscriptions.create(
      { channel: 'GameRoomChannel', session_id: roomState.id },
      {
        connected: () => {
          setSocketStatus('connected')
        },
        disconnected: () => {
          setSocketStatus('disconnected')
          refreshRoomState()
        },
        rejected: () => {
          setSocketStatus('rejected')
        },
        received: (payload) => {
          if (payload?.room) {
            setRoomState(payload.room)
            setSocketStatus('connected')
          }

          if (payload?.message) {
            const meta = payload.meta || {}
            const suffix = meta?.round_winner
              ? ` Победитель раунда: ${meta.round_winner.title} (${meta.round_winner.initiator}).`
              : ''

            setBanner({
              event: payload.event || 'room_updated',
              text: `${payload.message}${suffix}`
            })
          }
        }
      }
    )

    return () => subscription.unsubscribe()
  }, [consumer, roomState?.id])

  const currentTurn = roomState?.current_turn
  const isVoting = roomState?.status === 'voting'
  const isFinalRound = roomState?.phase === 'final' || roomState?.state?.is_final_round
  const roundCollaborations = roomState?.round_collaborations || []
  const signedAgreements = roomState?.signed_agreements || []
  const participantOptions = useMemo(() => {
    const participants = roomState?.participants || []
    return participants.filter((participant) => participant.partner?.id !== currentPartner?.id)
  }, [currentPartner?.id, roomState?.participants])
  const signableCollaborations = useMemo(() => {
    const currentPartnerId = currentPartner?.id

    return roundCollaborations.filter((collaboration) => {
      const initiatorId = collaboration.initiator?.id
      const targetId = collaboration.target?.id
      return initiatorId === currentPartnerId || targetId === currentPartnerId
    })
  }, [currentPartner?.id, roundCollaborations])
  const secondsLeft = useMemo(() => {
    if (!currentTurn?.turn_ends_at) return null

    return Math.max(0, Math.ceil((new Date(currentTurn.turn_ends_at).getTime() - now) / 1000))
  }, [currentTurn?.turn_ends_at, now])
  const turnExpired = Boolean(currentTurn && secondsLeft === 0)

  if (!roomState) return null

  const submitVote = (collaborationId) => {
    if (!actions.vote_path) return

    setVotingCollaborationId(collaborationId)
    router.post(
      actions.vote_path,
      { collaboration_id: collaborationId },
      {
        preserveScroll: true,
        onFinish: () => setVotingCollaborationId(null)
      }
    )
  }

  const submitFinalOffer = () => {
    if (!actions.propose_final_path) return

    finalForm.post(actions.propose_final_path, {
      preserveScroll: true,
      onSuccess: () => finalForm.reset('target_partner_id', 'title', 'description', 'hypotheses')
    })
  }

  const submitAgreement = () => {
    if (!actions.sign_agreement_path) return

    agreementForm.post(actions.sign_agreement_path, {
      preserveScroll: true,
      onSuccess: () => agreementForm.reset('collaboration_id', 'agreement_text')
    })
  }

  const forceAdvance = () => {
    if (!actions.force_advance_path) return

    router.post(actions.force_advance_path, {}, { preserveScroll: true })
  }

  const moderateParticipant = (actionPath) => {
    if (!actionPath || !moderatorTargetId) return

    router.post(
      actionPath,
      { target_partner_id: moderatorTargetId },
      {
        preserveScroll: true,
        onSuccess: () => setModeratorTargetId('')
      }
    )
  }

  return (
    <div className={styles.page}>
      <Head title={`Collabix game — ${roomState.name}`} />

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
        {banner ? (
          <div className={styles.banner} data-event={banner.event}>
            {banner.text}
          </div>
        ) : null}

        <div className={styles.statusBar}>
          <span className={styles.statusPill} data-status={socketStatus}>
            websocket {socketStatus}
          </span>
          <button className={styles.secondaryButton} type="button" onClick={refreshRoomState}>
            Resync room
          </button>
        </div>

        <section className={styles.hero}>
          <div>
            <p className={styles.kicker}>Game room</p>
            <h1>{roomState.name}</h1>
            <p className={styles.heroText}>
              Это live-экран комнаты: голосование, финальный раунд и подпись договорённостей идут через backend и
              обновляются без ручного refresh.
            </p>
          </div>

          <aside className={styles.metaCard}>
            <div>
              <span>Join code</span>
              <strong>{roomState.join_code}</strong>
            </div>
            <div>
              <span>Status</span>
              <strong>{roomState.status}</strong>
            </div>
            <div>
              <span>Phase</span>
              <strong>{roomState.phase || roomState.status}</strong>
            </div>
            <div>
              <span>Round</span>
              <strong>
                {roomState.current_round}/{roomState.max_rounds}
              </strong>
            </div>
          </aside>
        </section>

        <section className={styles.grid}>
          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Participants</h2>
                <p>Команда комнаты, порядок ходов и фишки подтягиваются с сервера.</p>
              </div>
            </div>

            <div className={styles.participantList}>
              {roomState.participants?.map((participant) => (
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
                <p>Таймер и переходы раунда уже живут в backend state machine.</p>
              </div>
            </div>

            {currentTurn ? (
              <div className={styles.highlight}>
                <strong>{currentTurn.company_name}</strong>
                <p>
                  position {currentTurn.position} · level {currentTurn.level}
                </p>
                <div className={styles.timerRow}>
                  <span>Time left</span>
                  <strong className={turnExpired ? styles.timerExpired : ''}>
                    {secondsLeft === null ? '—' : formatCountdown(secondsLeft)}
                  </strong>
                </div>
                <div className={styles.timerRow}>
                  <span>Turn start</span>
                  <strong>
                    {currentTurn.turn_started_at ? new Date(currentTurn.turn_started_at).toLocaleTimeString('ru-RU') : '—'}
                  </strong>
                </div>
                {turnExpired ? (
                  <p className={styles.expiredNote}>
                    Время хода истекло. Следующее действие должно прийти после серверного перехода.
                  </p>
                ) : null}
              </div>
            ) : (
              <div className={styles.highlight}>
                <strong>Нет активного хода</strong>
                <p>Комната уже в voting / final phase либо ждёт старта.</p>
              </div>
            )}

            <div className={styles.actionStack}>
              {canJoin ? (
                <button
                  className={styles.secondaryButton}
                  type="button"
                  onClick={() => joinForm.post(actions.join_path || '/game/join', { preserveScroll: true })}
                  disabled={joinForm.processing}
                >
                  {joinForm.processing ? 'Joining…' : 'Join room'}
                </button>
              ) : null}
              {canStart ? (
                <div className={styles.note}>
                  Модератор уже может стартовать игру. Здесь оставлен только live room shell и кнопка подключения.
                </div>
              ) : null}
              <Link className={styles.secondaryLink} href="/game">
                Open room list
              </Link>
            </div>
          </article>
        </section>

        {isVoting ? (
          <section className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Voting round</h2>
                <p>Один голос на раунд. После последнего голоса сервер сам двигает круг дальше.</p>
              </div>
              <span className={styles.pill}>live voting</span>
            </div>

            <div className={styles.collaborationGrid}>
              {roundCollaborations.length > 0 ? (
                roundCollaborations.map((collaboration) => (
                  <article className={styles.collaborationCard} key={collaboration.id}>
                    <div className={styles.collaborationTopRow}>
                      <h3>{collaboration.title}</h3>
                      <span>{collaboration.votes_count} votes</span>
                    </div>
                    <p>{collaboration.description}</p>
                    <div className={styles.collabMeta}>
                      <span>{collaboration.initiator?.company_name}</span>
                      <span>{collaboration.target?.company_name || 'No target yet'}</span>
                      <span>ROI {collaboration.estimated_roi || '—'}</span>
                    </div>
                    <button
                      className={styles.voteButton}
                      type="button"
                      disabled={votingCollaborationId !== null}
                      onClick={() => submitVote(collaboration.id)}
                    >
                      {votingCollaborationId === collaboration.id ? 'Voting…' : 'Vote this idea'}
                    </button>
                  </article>
                ))
              ) : (
                <div className={styles.emptyState}>Пока нет коллабораций текущего раунда.</div>
              )}
            </div>
          </section>
        ) : null}

        {isFinalRound ? (
          <section className={styles.grid}>
            <article className={styles.card}>
              <div className={styles.sectionHeader}>
                <div>
                  <h2>Final collaboration offer</h2>
                  <p>Здесь игрок фиксирует финальную договорённость с конкретным партнёром.</p>
                </div>
                <span className={styles.pill}>final round</span>
              </div>

              <div className={styles.formStack}>
                <label className={styles.field}>
                  <span>Partner</span>
                  <select
                    value={finalForm.data.target_partner_id}
                    onChange={(event) => finalForm.setData('target_partner_id', event.target.value)}
                  >
                    <option value="">Select a partner</option>
                    {participantOptions.map((participant) => (
                      <option key={participant.partner.id} value={participant.partner.id}>
                        {participant.partner.company_name}
                      </option>
                    ))}
                  </select>
                </label>

                <label className={styles.field}>
                  <span>Offer title</span>
                  <input
                    type="text"
                    value={finalForm.data.title}
                    onChange={(event) => finalForm.setData('title', event.target.value)}
                    placeholder="Например: кросс-промо запуск на 2 недели"
                  />
                </label>

                <label className={styles.field}>
                  <span>Description</span>
                  <textarea
                    rows={4}
                    value={finalForm.data.description}
                    onChange={(event) => finalForm.setData('description', event.target.value)}
                    placeholder="Кратко опиши формат, каналы и ожидаемый эффект"
                  />
                </label>

                <div className={styles.inlineGrid}>
                  {finalForm.data.hypotheses.map((hypothesis, index) => (
                    <label className={styles.field} key={`hypothesis-${index}`}>
                      <span>Hypothesis {index + 1}</span>
                      <input
                        type="text"
                        value={hypothesis}
                        onChange={(event) =>
                          finalForm.setData('hypotheses', updateArrayField(finalForm.data.hypotheses, index, event.target.value))
                        }
                        placeholder={`Синергия ${index + 1}`}
                      />
                    </label>
                  ))}
                </div>

                <button
                  className={styles.primaryButton}
                  type="button"
                  onClick={submitFinalOffer}
                  disabled={finalForm.processing || !finalForm.data.target_partner_id || !finalForm.data.title}
                >
                  {finalForm.processing ? 'Submitting…' : 'Propose final collaboration'}
                </button>
              </div>
            </article>

            <article className={styles.card}>
              <div className={styles.sectionHeader}>
                <div>
                  <h2>Sign agreement</h2>
                  <p>Подписание работает только для коллабораций, где вы действительно участвуете.</p>
                </div>
              </div>

              <div className={styles.formStack}>
                <label className={styles.field}>
                  <span>Collaboration</span>
                  <select
                    value={agreementForm.data.collaboration_id}
                    onChange={(event) => agreementForm.setData('collaboration_id', event.target.value)}
                  >
                    <option value="">Select a collaboration</option>
                    {signableCollaborations.map((collaboration) => (
                      <option key={collaboration.id} value={collaboration.id}>
                        {collaboration.title}
                      </option>
                    ))}
                  </select>
                </label>

                <label className={styles.field}>
                  <span>Agreement text</span>
                  <textarea
                    rows={5}
                    value={agreementForm.data.agreement_text}
                    onChange={(event) => agreementForm.setData('agreement_text', event.target.value)}
                    placeholder="Что именно стороны фиксируют и на каких условиях"
                  />
                </label>

                <button
                  className={styles.primaryButton}
                  type="button"
                  onClick={submitAgreement}
                  disabled={agreementForm.processing || !agreementForm.data.collaboration_id || !agreementForm.data.agreement_text}
                >
                  {agreementForm.processing ? 'Signing…' : 'Sign agreement'}
                </button>
              </div>

              {signedAgreements.length > 0 ? (
                <div className={styles.signedList}>
                  {signedAgreements.map((agreement) => (
                    <article className={styles.agreementCard} key={agreement.id}>
                      <strong>{agreement.title}</strong>
                      <p>{agreement.agreement_text}</p>
                      <div className={styles.collabMeta}>
                        <span>{agreement.initiator?.company_name}</span>
                        <span>{agreement.target?.company_name}</span>
                        <span>{agreement.estimated_roi || 'ROI —'}</span>
                      </div>
                    </article>
                  ))}
                </div>
              ) : null}
            </article>
          </section>
        ) : null}

        <section className={styles.grid}>
          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Leaderboard</h2>
                <p>Фишки и позиции обновляются после каждого ходового события.</p>
              </div>
            </div>

            <div className={styles.list}>
              {roomState.leaderboard?.length > 0 ? (
                roomState.leaderboard.map((entry, index) => (
                  <div className={styles.listRow} key={`${entry.partner_id}-${index}`}>
                    <span>#{index + 1}</span>
                    <strong>{entry.company_name}</strong>
                    <span>{entry.chips} chips</span>
                  </div>
                ))
              ) : (
                <div className={styles.emptyState}>Нет данных leaderboard.</div>
              )}
            </div>
          </article>

          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>Room state</h2>
                <p>Полезно для reconnect и диагностики server-side state machine.</p>
              </div>
            </div>

            <div className={styles.stateGrid}>
              <div>
                <span>Session id</span>
                <strong>{roomState.id}</strong>
              </div>
              <div>
                <span>Started</span>
                <strong>{roomState.state?.started_at || '—'}</strong>
              </div>
              <div>
                <span>Finished</span>
                <strong>{roomState.state?.finished_at || '—'}</strong>
              </div>
              <div>
                <span>Turn ends</span>
                <strong>
                  {currentTurn?.turn_ends_at ? new Date(currentTurn.turn_ends_at).toLocaleTimeString('ru-RU') : '—'}
                </strong>
              </div>
              <div>
                <span>Special cells</span>
                <strong>{roomState.special_cells?.length || 0}</strong>
              </div>
              <div>
                <span>My profile</span>
                <strong>{currentPartner?.company_name || '—'}</strong>
              </div>
              <div>
                <span>Blocked</span>
                <strong>{roomState.blocked_partner_ids?.length || 0}</strong>
              </div>
            </div>

            {isModerator ? (
              <div className={styles.moderatorControls}>
                <div className={styles.sectionHeader}>
                  <div>
                    <h2>Moderator controls</h2>
                    <p>Kick, ban и force advance действуют только для модератора комнаты.</p>
                  </div>
                  <span className={styles.pill}>moderator</span>
                </div>

                <label className={styles.field}>
                  <span>Participant</span>
                  <select value={moderatorTargetId} onChange={(event) => setModeratorTargetId(event.target.value)}>
                    <option value="">Select participant</option>
                    {(roomState.participants || [])
                      .filter((participant) => participant.partner?.id !== currentPartner?.id)
                      .map((participant) => (
                        <option key={participant.partner.id} value={participant.partner.id}>
                          {participant.partner.company_name}
                        </option>
                      ))}
                  </select>
                </label>

                <div className={styles.controlRow}>
                  <button
                    className={styles.secondaryButton}
                    type="button"
                    onClick={() => moderateParticipant(actions.kick_path)}
                    disabled={!moderatorTargetId}
                  >
                    Kick
                  </button>
                  <button
                    className={styles.dangerButton}
                    type="button"
                    onClick={() => moderateParticipant(actions.ban_path)}
                    disabled={!moderatorTargetId}
                  >
                    Ban
                  </button>
                  <button className={styles.primaryButton} type="button" onClick={forceAdvance}>
                    Force advance
                  </button>
                </div>
              </div>
            ) : null}
          </article>
        </section>

        <section className={styles.card}>
          <div className={styles.sectionHeader}>
            <div>
              <h2>Round collaborations</h2>
              <p>Snapshot текущего круга. После голосования список обновляется через ActionCable.</p>
            </div>
          </div>

          <div className={styles.collaborationGrid}>
            {roundCollaborations.length > 0 ? (
              roundCollaborations.map((collaboration) => (
                <article className={styles.collaborationCard} key={collaboration.id}>
                  <div className={styles.collaborationTopRow}>
                    <h3>{collaboration.title}</h3>
                    <span>{collaboration.votes_count} votes</span>
                  </div>
                  <p>{collaboration.description}</p>
                  <div className={styles.collabMeta}>
                    <span>{collaboration.initiator?.company_name}</span>
                    <span>{collaboration.target?.company_name || 'No target yet'}</span>
                    <span>ROI {collaboration.estimated_roi || '—'}</span>
                  </div>
                </article>
              ))
            ) : (
              <div className={styles.emptyState}>Пока нет коллабораций текущего раунда.</div>
            )}
          </div>
        </section>
      </main>
    </div>
  )
}
