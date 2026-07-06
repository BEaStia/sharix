# Аудит соответствия исходному заданию

- Дата проверки: 2026-07-01
- Требования: [`docs/source/product_brief.md`](source/product_brief.md)
- Проверенный снимок: commit `c8238a09eb8c3a236ce46afacfc042c813d82612` плюс текущие документальные изменения.
- Обозначения: `готово`, `частично`, `нет`, `расхождение`.

## Итог

Backend-домен и основная игровая механика реализованы заметно глубже простого scaffold. Однако это ещё не продуктовый MVP: отсутствуют пользовательский web-клиент, договорные шаблоны, реальная монетизация, внутренняя коммуникация, модерация и доказанный пилот. Полный Rails test suite сейчас не загружается, поэтому даже реализованные ветки нельзя считать подтверждёнными end-to-end.

LLM в текущей реализации отсутствует. Исходное задание не делает его обязательным; это отдельное улучшение для творческих подсказок, а не замена расчётам.

## Матрица соответствия

| Требование | Статус | Доказательство | Что осталось |
|---|---|---|---|
| Несколько ниш, географий, услуг и KPI у партнёра | готово | модели и связи в [`Partner`](../app/models/partner.rb), [`Service`](../app/models/service.rb), [`PartnerKpi`](../app/models/partner_kpi.rb) | Подтвердить миграции и API полным suite |
| Типы пользователей: владелец, маркетинг, самозанятый | частично | `partner_type` в [`Partner`](../app/models/partner.rb) | Нет организаций, нескольких сотрудников и RBAC внутри бизнеса |
| Поиск по нише, гео и бюджету | готово | [`PartnersController#apply_filters`](../app/controllers/api/v1/partners_controller.rb) | Нужны request specs после ремонта Rails boot |
| Поиск по KPI и ценам услуг | нет | текущие фильтры ограничены нишами, гео, уровнем и `collaboration_budget` | Добавить KPI/service-price filters и контракт OpenAPI |
| Бесплатная база контактов | частично | каталог партнёров есть, но [`PartnerSerializer`](../app/serializers/partner_serializer.rb) не выдаёт телефон/email; контакты также выдаются как reward квеста | Зафиксировать политику доступа и защиту от выгрузки |
| Формула совместимости 30/20/20/30 | готово | [`CompatibilityCalculatorService`](../app/services/compatibility_calculator_service.rb) | Калибровать коэффициенты на пилоте |
| KPI влияют на совместимость | готово | цикл сделки — базовый score; средний чек, NPS и конверсия дают bonuses | Сейчас отсутствие KPI даёт нейтральные `0.5`; проверить бизнес-смысл |
| ROI до старта | частично | [`RoiCalculatorService`](../app/services/roi_calculator_service.rb) считает доходы, затраты, synergy multiplier и комиссию как cost | Нет подтверждения предположений данными; нет сценария bundle из 3+ услуг |
| Итоговый PartnerScore | готово | [`CalculatorController`](../app/controllers/api/v1/calculator_controller.rb) использует 0.4/0.3/0.2/0.1 | Надёжность и активность требуют продуктовой валидации |
| Telegram-опрос из 10 шагов | готово | [`TelegramBotService#complete_verification`](../app/services/telegram_bot_service.rb) сохраняет профиль, нишу, гео и KPI | Тестовый suite бота не подтверждён из-за общего boot failure |
| Реальная верификация бизнеса | нет | заполнение формы сразу ставит `verified: true` | Проверка контакта/ИНН, статусы review, решение модератора |
| Три типа квестов | готово | [`QuestGeneratorService`](../app/services/quest_generator_service.rb), Telegram callbacks и seeded quests | Нужны end-to-end tests и продуктовая оценка качества заданий |
| Контакты как награда за квест | готово | [`PartnerQuest`](../app/models/partner_quest.rb) и `SendQuestContactsJob` | Проверить согласие на раскрытие и abuse controls |
| Вариативные AI-подсказки и гипотезы | нет, необязательно для исходного MVP | starters и рекомендации заданы шаблонами и условиями | Опциональная LLM-задача с fallback и лимитами |
| Кубик, уровни 1–40 и карточка уровня | готово | [`GameParticipant`](../app/models/game_participant.rb), [`Card`](../app/models/card.rb), [`GameEngineService`](../app/services/game_engine_service.rb) | Подтвердить интеграционными тестами |
| По 40 карточек каждого уровня | готово по seed | по 40 элементов в каждом массиве [`db/seeds.rb`](../db/seeds.rb) | Добавить invariant test `40 × 4` |
| Пять минут на идею | частично | API возвращает `time_limit`, квесты имеют `expires_at` | Для игрового хода нет серверного deadline/enforcement |
| Голосование после круга и одна фишка автору | готово | [`CollaborationVote`](../app/models/collaboration_vote.rb), [`GameEngineService#vote!`](../app/services/game_engine_service.rb) | Проверить exactly-one-vote-per-round и переход состояния |
| Фишка за переход уровня | готово | [`GameParticipant#roll_dice!`](../app/models/game_participant.rb) | Формально начисляется системой, а не действием модератора — для digital flow приемлемо после подтверждения |
| Специальные клетки | частично | 12 клеток объявлены в [`GameEngineService`](../app/services/game_engine_service.rb) | Автоматически обработаны не все эффекты; neighbor/moderator/team/wildcard требуют полного workflow |
| Советы игроков и модератора | нет | сущностей сообщений, комментариев и feedback нет | Реализовать обсуждение и модераторские подсказки либо интеграцию внешнего чата |
| Финальная договорённость | частично | текст и признак подписи сохраняются через `sign_agreement!` | Один участник сразу ставит общий `agreement_signed`; нет подтверждения обеих сторон |
| Шаблоны договоров | нет | модели template/version/render отсутствуют | Добавить шаблоны, реквизиты, версии, экспорт и legal disclaimer |
| Web-сайт платформы | нет | репозиторий содержит API, ActiveAdmin и Swagger, но не пользовательский frontend | Создать web MVP или принять no-code client поверх API |
| No-code технологическая основа | расхождение | текущий backend — Rails API | Зафиксировать архитектурное решение |
| Модерация и защита от злоупотреблений | нет | ActiveAdmin управляет данными, но нет report/ban/suspension/audit workflow | Добавить trust-and-safety контур |
| Подписки и комиссия со сделок | нет | комиссия существует только как параметр ROI; billing/payment/subscription отсутствуют | Определить модель и интегрировать платёжный контур |
| Тестирование на 200+ пользователях | нет | нет аналитики, experiment tracking и evidence пилота | События, consent, dashboards, план набора и критерии успеха |
| Production-ready quality baseline | нет | targeted docs tests проходят; полный RSpec и RuboCop не запускаются | Выполнить [`TASK-0002`](../.tasks/ready-for-release/0002-stabilize-quality-baseline.md) |

## Что уже можно считать ядром MVP

- профиль партнёра и справочники;
- каталог услуг и KPI;
- детерминированная совместимость, ROI и PartnerScore;
- backend-поиск партнёров;
- Telegram onboarding и квесты;
- основная модель игры, голосование, фишки и финальная договорённость;
- ActiveAdmin, OpenAPI и deploy scaffold.

## Критический путь до демонстрируемого MVP

1. Починить quality baseline и сделать полный suite исполняемым.
2. Закрыть game-rule invariants и двустороннее подтверждение договорённости.
3. Доделать поиск по KPI/ценам и определить доступ к контактам.
4. Добавить минимальный пользовательский интерфейс.
5. Реализовать доверие: подтверждение контакта, business review, жалобы и блокировки.
6. Добавить договорные шаблоны и внутреннюю коммуникацию.
7. Только затем подключать монетизацию, аналитику пилота и, при подтверждённой пользе, LLM.
