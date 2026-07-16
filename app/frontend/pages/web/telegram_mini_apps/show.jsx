import { Head, Link } from '@inertiajs/react'
import { useEffect, useMemo, useState } from 'react'

import { ru } from '../../../lib/i18n'
import styles from './show.module.css'

const TELEGRAM_SCRIPT_SRC = 'https://telegram.org/js/telegram-web-app.js'

function csrfToken() {
  return document.querySelector('meta[name="csrf-token"]')?.content || ''
}

function ensureTelegramScript() {
  if (window.Telegram?.WebApp) return Promise.resolve()

  return new Promise((resolve, reject) => {
    const existing = document.querySelector(`script[src="${TELEGRAM_SCRIPT_SRC}"]`)
    if (existing) {
      existing.addEventListener('load', resolve, { once: true })
      existing.addEventListener('error', reject, { once: true })
      return
    }

    const script = document.createElement('script')
    script.src = TELEGRAM_SCRIPT_SRC
    script.async = true
    script.onload = resolve
    script.onerror = reject
    document.head.appendChild(script)
  })
}

export default function TelegramMiniAppShow({
  join_code: joinCode = '',
  game_path: gamePath = '/game',
  onboarding_path: onboardingPath = '/onboarding',
  session_path: sessionPath = '/telegram-mini-app/session',
}) {
  const copy = ru.telegram_mini_app
  const [status, setStatus] = useState('loading')
  const [message, setMessage] = useState(copy.loading)

  const fallbackGamePath = useMemo(() => {
    const query = joinCode ? `?join_code=${encodeURIComponent(joinCode)}` : ''
    return `${gamePath}${query}`
  }, [gamePath, joinCode])

  useEffect(() => {
    let cancelled = false

    async function bootstrap() {
      try {
        await ensureTelegramScript()
        if (cancelled) return

        const webApp = window.Telegram?.WebApp
        webApp?.ready()
        webApp?.expand()

        const initData = webApp?.initData
        if (!initData) {
          setStatus('manual')
          setMessage(copy.manual)
          return
        }

        const response = await fetch(sessionPath, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'X-CSRF-Token': csrfToken(),
            Accept: 'application/json',
          },
          body: JSON.stringify({
            init_data: initData,
            join_code: joinCode,
          }),
        })

        const payload = await response.json()
        if (!response.ok) {
          setStatus('error')
          setMessage(payload.error || copy.error)
          return
        }

        setStatus('ready')
        setMessage(copy.ready.replace('{company}', payload.partner.company_name))
        window.location.assign(payload.redirect_path)
      } catch (_error) {
        setStatus('manual')
        setMessage(copy.manual)
      }
    }

    bootstrap()

    return () => {
      cancelled = true
    }
  }, [copy, joinCode, sessionPath])

  return (
    <div className={styles.page}>
      <Head title={copy.title} />

      <main className={styles.shell}>
        <div className={styles.appBadge}>
          <span>🎮</span>
          <strong>Sharix</strong>
        </div>

        <section className={styles.hero}>
          <p className={styles.kicker}>{copy.kicker}</p>
          <h1>{copy.heading}</h1>
          <p className={styles.text}>{message}</p>
        </section>

        <div className={styles.status} data-status={status}>
          {copy.status[status] || copy.status.loading}
        </div>

        {joinCode ? (
          <div className={styles.joinCode}>
            <span>{copy.join_code}</span>
            <strong>{joinCode}</strong>
          </div>
        ) : null}

        <div className={styles.actions}>
          <Link className={styles.primary} href={fallbackGamePath}>
            {copy.open_game}
          </Link>
          <Link className={styles.secondary} href={onboardingPath}>
            {copy.open_onboarding}
          </Link>
        </div>
      </main>
    </div>
  )
}
