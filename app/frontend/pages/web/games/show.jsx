import { Head, Link, router, useForm } from '@inertiajs/react'
import { createConsumer } from '@rails/actioncable'
import { useEffect, useMemo, useState } from 'react'

import WebFooter from '../../../components/web_footer'
import { ru } from '../../../lib/i18n'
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

function formatChipsCount(value, zeroText = 'Фишки появятся после первого раунда') {
  if (!value) return zeroText
  return `${value} фишек`
}

function formatTemplate(template, values = {}) {
  return template.replace(/\{(\w+)\}/g, (_, key) => (values[key] !== undefined ? String(values[key]) : `{${key}}`))
}

function humanValue(values, value) {
  return values?.[value] || value || '—'
}

function csrfToken() {
  return document.querySelector('meta[name="csrf-token"]')?.content || ''
}

export default function GamesShow({
  room = null,
  current_partner: currentPartner = null,
  can_join: canJoin = false,
  can_start: canStart = false,
  actions = {}
}) {
  const copy = ru.games.show
  const common = ru.common
  const [roomState, setRoomState] = useState(room)
  const [banner, setBanner] = useState(null)
  const [now, setNow] = useState(Date.now())
  const [socketStatus, setSocketStatus] = useState('connecting')
  const [moderatorTargetId, setModeratorTargetId] = useState('')
  const [votingCollaborationId, setVotingCollaborationId] = useState(null)
  const [assistant, setAssistant] = useState(null)
  const [assistantLoading, setAssistantLoading] = useState(false)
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

  const requestAssistantHint = () => {
    if (!actions.assistant_hint_path || !currentPartner?.id) return

    setAssistantLoading(true)
    fetch(actions.assistant_hint_path, {
      method: 'POST',
      credentials: 'same-origin',
      headers: {
        Accept: 'application/json',
        'Content-Type': 'application/json',
        'X-CSRF-Token': csrfToken()
      },
      body: JSON.stringify({ partner_id: currentPartner.id })
    })
      .then((response) => response.json().then((payload) => ({ ok: response.ok, payload })))
      .then(({ ok, payload }) => {
        if (!ok) {
          setAssistant({
            llm_assisted: false,
            hint: payload.error || copy.assistant.error,
            moderator_hints: []
          })
          return
        }

        setAssistant(payload)
      })
      .catch(() => {
        setAssistant({
          llm_assisted: false,
          hint: copy.assistant.error,
          moderator_hints: []
        })
      })
      .finally(() => setAssistantLoading(false))
  }

  const assistantFallbackText = assistant?.fallback_reason
    ? copy.assistant.fallback_reasons?.[assistant.fallback_reason] || copy.assistant.fallback_reasons?.llm_unavailable
    : null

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
      <Head title={formatTemplate(copy.page_title, { name: roomState.name })} />

      <header className={styles.header}>
        <Link className={styles.brand} href="/game">
          {common.back_to_rooms}
        </Link>
        <nav className={styles.nav}>
          <Link href="/">{common.home}</Link>
          <Link href="/partners">{common.partners}</Link>
          <Link href="/onboarding">{common.onboarding}</Link>
        </nav>
        <Link className={styles.primaryLink} href="/game">
          {copy.room_list}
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
            {socketStatus === 'connected'
              ? copy.network_connected
              : socketStatus === 'disconnected'
                ? copy.network_disconnected
                : socketStatus === 'rejected'
                  ? copy.network_rejected
                  : copy.network_connecting}
          </span>
          <button className={styles.secondaryButton} type="button" onClick={refreshRoomState}>
            {copy.refresh}
          </button>
        </div>

        <section className={styles.hero}>
          <div>
            <p className={styles.kicker}>{copy.hero_kicker}</p>
            <h1>{roomState.name}</h1>
            <p className={styles.heroText}>{copy.hero_text}</p>
          </div>

          <aside className={styles.metaCard}>
            <div>
              <span>{copy.join_code}</span>
              <strong>{roomState.join_code}</strong>
            </div>
            <div>
              <span>{copy.status}</span>
              <strong>{humanValue(copy.status_values, roomState.status)}</strong>
            </div>
            <div>
              <span>{copy.phase}</span>
              <strong>{humanValue(copy.phase_values, roomState.phase || roomState.status)}</strong>
            </div>
            <div>
              <span>{copy.round}</span>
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
                <h2>{copy.participants}</h2>
                <p>{copy.participants_text}</p>
              </div>
            </div>

            <div className={styles.participantList}>
              {roomState.participants?.map((participant) => (
                <div className={styles.participantRow} key={participant.id}>
                  <div>
                    <strong>{participant.partner.company_name}</strong>
                    <p>
                      {copy.position} {participant.position} · {copy.level} {humanValue(common.level_values, participant.level)}
                      {participant.chips
                        ? ` · ${formatChipsCount(participant.chips, copy.participant_chips_live)}`
                        : ` · ${copy.participant_chips_zero}`}
                    </p>
                  </div>
                  <span>
                    {participant.is_current_turn
                      ? copy.current_turn_badge
                      : formatTemplate(copy.turn_order, { order: participant.turn_order })}
                  </span>
                </div>
              ))}
            </div>
          </article>

          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>{copy.current_turn}</h2>
                <p>{copy.current_turn_text}</p>
              </div>
            </div>

            {currentTurn ? (
              <div className={styles.highlight}>
                <strong>{currentTurn.company_name}</strong>
                <p>
                  {copy.position} {currentTurn.position} · {copy.level} {humanValue(common.level_values, currentTurn.level)}
                </p>
                <div className={styles.timerRow}>
                  <span>{copy.time_left}</span>
                  <strong className={turnExpired ? styles.timerExpired : ''}>
                    {secondsLeft === null ? '—' : formatCountdown(secondsLeft)}
                  </strong>
                </div>
                <div className={styles.timerRow}>
                  <span>{copy.turn_start}</span>
                  <strong>
                    {currentTurn.turn_started_at ? new Date(currentTurn.turn_started_at).toLocaleTimeString('ru-RU') : '—'}
                  </strong>
                </div>
                {turnExpired ? (
                  <p className={styles.expiredNote}>{copy.turn_expired}</p>
                ) : null}
              </div>
            ) : (
              <div className={styles.highlight}>
                <strong>{copy.no_turn}</strong>
                <p>{copy.no_turn_text}</p>
              </div>
            )}

            <div className={styles.actionStack}>
              {actions.assistant_hint_path ? (
                <>
                  <button
                    className={styles.aiButton}
                    type="button"
                    onClick={requestAssistantHint}
                    disabled={assistantLoading || !currentPartner?.id}
                  >
                    {assistantLoading ? copy.assistant.loading : copy.assistant.button}
                  </button>

                  {assistant ? (
                    <div className={styles.assistantBox}>
                      <div className={styles.assistantTopRow}>
                        <strong>{copy.assistant.title}</strong>
                        <span data-assisted={assistant.llm_assisted ? 'true' : 'false'}>
                          {assistant.llm_assisted ? copy.assistant.ai_badge : copy.assistant.fallback_badge}
                        </span>
                      </div>
                      <p>{assistant.hint}</p>
                      {!assistant.llm_assisted && assistantFallbackText ? (
                        <p className={styles.assistantMeta}>{assistantFallbackText}</p>
                      ) : null}
                      {assistant.moderator_hints?.length > 0 ? (
                        <ul>
                          {assistant.moderator_hints.map((hint) => (
                            <li key={hint}>{hint}</li>
                          ))}
                        </ul>
                      ) : null}
                    </div>
                  ) : null}
                </>
              ) : null}

              {canJoin ? (
                <button
                  className={styles.secondaryButton}
                  type="button"
                  onClick={() => joinForm.post(actions.join_path || '/game/join', { preserveScroll: true })}
                  disabled={joinForm.processing}
                >
                  {joinForm.processing ? copy.joining : copy.join}
                </button>
              ) : null}
              {canStart ? (
                <div className={styles.note}>
                  {copy.can_start_note}
                </div>
              ) : null}
              <Link className={styles.secondaryLink} href="/game">
                {copy.room_list}
              </Link>
            </div>
          </article>
        </section>

        {isVoting ? (
          <section className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>{copy.voting.title}</h2>
                <p>{copy.voting.text}</p>
              </div>
              <span className={styles.pill}>{copy.voting.pill}</span>
            </div>

            <div className={styles.collaborationGrid}>
              {roundCollaborations.length > 0 ? (
                roundCollaborations.map((collaboration) => (
                  <article className={styles.collaborationCard} key={collaboration.id}>
                    <div className={styles.collaborationTopRow}>
                      <h3>{collaboration.title}</h3>
                      <span>{collaboration.votes_count} {copy.voting.votes}</span>
                    </div>
                    <p>{collaboration.description}</p>
                    <div className={styles.collabMeta}>
                      <span>{collaboration.initiator?.company_name}</span>
                      <span>{collaboration.target?.company_name || copy.voting.no_target}</span>
                      <span>{copy.voting.roi} {collaboration.estimated_roi || '—'}</span>
                    </div>
                    <button
                      className={styles.voteButton}
                      type="button"
                      disabled={votingCollaborationId !== null}
                      onClick={() => submitVote(collaboration.id)}
                    >
                      {votingCollaborationId === collaboration.id ? copy.voting.voting : copy.voting.vote}
                    </button>
                  </article>
                ))
              ) : (
                <div className={styles.emptyState}>{copy.voting.empty}</div>
              )}
            </div>
          </section>
        ) : null}

        {isFinalRound ? (
          <section className={styles.grid}>
            <article className={styles.card}>
              <div className={styles.sectionHeader}>
                <div>
                  <h2>{copy.final.title}</h2>
                  <p>{copy.final.text}</p>
                </div>
                <span className={styles.pill}>{copy.final.pill}</span>
              </div>

              <div className={styles.formStack}>
                <label className={styles.field}>
                  <span>{copy.final.partner}</span>
                  <select
                    value={finalForm.data.target_partner_id}
                    onChange={(event) => finalForm.setData('target_partner_id', event.target.value)}
                  >
                    <option value="">{copy.final.choose_partner}</option>
                    {participantOptions.map((participant) => (
                      <option key={participant.partner.id} value={participant.partner.id}>
                        {participant.partner.company_name}
                      </option>
                    ))}
                  </select>
                </label>

                <label className={styles.field}>
                  <span>{copy.final.offer_title}</span>
                  <input
                    type="text"
                    value={finalForm.data.title}
                    onChange={(event) => finalForm.setData('title', event.target.value)}
                    placeholder={copy.final.offer_placeholder}
                  />
                </label>

                <label className={styles.field}>
                  <span>{copy.final.description}</span>
                  <textarea
                    rows={4}
                    value={finalForm.data.description}
                    onChange={(event) => finalForm.setData('description', event.target.value)}
                    placeholder={copy.final.description_placeholder}
                  />
                </label>

                <div className={styles.inlineGrid}>
                  {finalForm.data.hypotheses.map((hypothesis, index) => (
                    <label className={styles.field} key={`hypothesis-${index}`}>
                      <span>{copy.final.hypothesis.replace('{index}', index + 1)}</span>
                      <input
                        type="text"
                        value={hypothesis}
                        onChange={(event) =>
                          finalForm.setData('hypotheses', updateArrayField(finalForm.data.hypotheses, index, event.target.value))
                        }
                        placeholder={formatTemplate(copy.final.hypothesis_placeholder, { index: index + 1 })}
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
                  {finalForm.processing ? copy.final.submitting : copy.final.submit}
                </button>
              </div>
            </article>

            <article className={styles.card}>
              <div className={styles.sectionHeader}>
                <div>
                  <h2>{copy.final.agreement_title}</h2>
                  <p>{copy.final.agreement_text}</p>
                </div>
              </div>

              <div className={styles.formStack}>
                <label className={styles.field}>
                  <span>{copy.final.collaboration}</span>
                  <select
                    value={agreementForm.data.collaboration_id}
                    onChange={(event) => agreementForm.setData('collaboration_id', event.target.value)}
                  >
                    <option value="">{copy.final.choose_collaboration}</option>
                    {signableCollaborations.map((collaboration) => (
                      <option key={collaboration.id} value={collaboration.id}>
                        {collaboration.title}
                      </option>
                    ))}
                  </select>
                </label>

                <label className={styles.field}>
                  <span>{copy.final.agreement_body}</span>
                  <textarea
                    rows={5}
                    value={agreementForm.data.agreement_text}
                    onChange={(event) => agreementForm.setData('agreement_text', event.target.value)}
                    placeholder={copy.final.agreement_placeholder}
                  />
                </label>

                <button
                  className={styles.primaryButton}
                  type="button"
                  onClick={submitAgreement}
                  disabled={agreementForm.processing || !agreementForm.data.collaboration_id || !agreementForm.data.agreement_text}
                >
                  {agreementForm.processing ? copy.final.signing : copy.final.sign}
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
                        <span>{agreement.estimated_roi || copy.final.roi}</span>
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
                <h2>{copy.leaderboard.title}</h2>
                <p>{copy.leaderboard.text}</p>
              </div>
            </div>

            <div className={styles.list}>
              {roomState.leaderboard?.length > 0 ? (
                roomState.leaderboard.map((entry, index) => (
                  <div className={styles.listRow} key={`${entry.partner_id}-${index}`}>
                    <span>{formatTemplate(copy.turn_order, { order: index + 1 })}</span>
                    <strong>{entry.company_name}</strong>
                    <span>{formatChipsCount(entry.chips, copy.leaderboard.chips_zero)}</span>
                  </div>
                ))
              ) : (
                <div className={styles.emptyState}>{copy.leaderboard.empty}</div>
              )}
            </div>
          </article>

          <article className={styles.card}>
            <div className={styles.sectionHeader}>
              <div>
                <h2>{copy.state.title}</h2>
                <p>{copy.state.text}</p>
              </div>
            </div>

            <div className={styles.stateGrid}>
              <div>
                <span>{copy.state.session_id}</span>
                <strong>{roomState.id}</strong>
              </div>
              <div>
                <span>{copy.state.started}</span>
                <strong>{roomState.state?.started_at || '—'}</strong>
              </div>
              <div>
                <span>{copy.state.finished}</span>
                <strong>{roomState.state?.finished_at || '—'}</strong>
              </div>
              <div>
                <span>{copy.state.turn_ends}</span>
                <strong>
                  {currentTurn?.turn_ends_at ? new Date(currentTurn.turn_ends_at).toLocaleTimeString('ru-RU') : '—'}
                </strong>
              </div>
              <div>
                <span>{copy.state.special_cells}</span>
                <strong>{roomState.special_cells?.length || 0}</strong>
              </div>
              <div>
                <span>{copy.state.my_profile}</span>
                <strong>{currentPartner?.company_name || '—'}</strong>
              </div>
              <div>
                <span>{copy.state.blocked}</span>
                <strong>{roomState.blocked_partner_ids?.length || 0}</strong>
              </div>
            </div>

            {isModerator ? (
              <div className={styles.moderatorControls}>
                <div className={styles.sectionHeader}>
                  <div>
                    <h2>{copy.moderator.title}</h2>
                    <p>{copy.moderator.text}</p>
                  </div>
                  <span className={styles.pill}>{copy.moderator.pill}</span>
                </div>

                <label className={styles.field}>
                  <span>{copy.moderator.participant}</span>
                  <select value={moderatorTargetId} onChange={(event) => setModeratorTargetId(event.target.value)}>
                    <option value="">{copy.moderator.choose_participant}</option>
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
                    {copy.moderator.kick}
                  </button>
                  <button
                    className={styles.dangerButton}
                    type="button"
                    onClick={() => moderateParticipant(actions.ban_path)}
                    disabled={!moderatorTargetId}
                  >
                    {copy.moderator.ban}
                  </button>
                  <button className={styles.primaryButton} type="button" onClick={forceAdvance}>
                    {copy.moderator.advance}
                  </button>
                </div>
              </div>
            ) : null}
          </article>
        </section>

        <section className={styles.card}>
          <div className={styles.sectionHeader}>
            <div>
              <h2>{copy.round_collaborations.title}</h2>
              <p>{copy.round_collaborations.text}</p>
            </div>
          </div>

          <div className={styles.collaborationGrid}>
            {roundCollaborations.length > 0 ? (
              roundCollaborations.map((collaboration) => (
                <article className={styles.collaborationCard} key={collaboration.id}>
                  <div className={styles.collaborationTopRow}>
                    <h3>{collaboration.title}</h3>
                    <span>{collaboration.votes_count} {copy.round_collaborations.votes}</span>
                  </div>
                  <p>{collaboration.description}</p>
                  <div className={styles.collabMeta}>
                    <span>{collaboration.initiator?.company_name}</span>
                    <span>{collaboration.target?.company_name || copy.round_collaborations.no_target}</span>
                    <span>{copy.round_collaborations.roi} {collaboration.estimated_roi || '—'}</span>
                  </div>
                </article>
              ))
            ) : (
              <div className={styles.emptyState}>{copy.round_collaborations.empty}</div>
            )}
          </div>
        </section>
      </main>

      <WebFooter />
    </div>
  )
}
