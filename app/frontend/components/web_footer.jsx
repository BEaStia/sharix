import { ru } from '../lib/i18n'
import styles from './web_footer.module.css'

export default function WebFooter() {
  const common = ru.common

  return (
    <footer className={styles.footer}>
      <div className={styles.inner}>
        <strong>{common.footer_title}</strong>
        <p>{common.footer_text}</p>
      </div>
    </footer>
  )
}
