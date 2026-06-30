# Архитектура платформы "Коллабикс"

## Обзор

Коллабикс — цифровая платформа для поиска и организации бизнес-партнёрств через игровые механики. Авторская бизнес-игра Виктории Викторовой «Коллаборация» — трёхчасовой мозговой штурм в компании предпринимателей и маркетолога с акцентом на сотрудничество и развитие бизнеса/проекта.

**Цель проекта:** создание цифровой платформы для поиска и организации бизнес-партнёрств через игровые механики, повышающие вовлеченность и эффективность взаимодействия.

**Целевая аудитория:**
- Владельцы/директора бизнеса
- Отделы маркетинга
- Самозанятые (микробизнес, эксперты, блогеры)

## Компоненты системы

```
┌─────────────────────────────────────────────────────────────────┐
│                        Клиенты                                  │
├─────────────────┬───────────────────┬───────────────────────────┤
│   Web App       │   Telegram Bot    │    Mobile App (future)    │
│   (React/Vue)   │   (Ruby)          │                           │
└────────┬────────┴─────────┬─────────┴───────────────────────────┘
         │                  │
         ▼                  ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Rails API (JSON)                              │
├─────────────────────────────────────────────────────────────────┤
│  Controllers: Partners, Quests, Collaborations, Game, Telegram  │
├─────────────────────────────────────────────────────────────────┤
│  Services:                                                      │
│  ├── CompatibilityCalculator   (расчет совместимости)           │
│  ├── RoiCalculator             (расчет ROI)                     │
│  ├── PartnerMatcher            (подбор партнеров)               │
│  ├── QuestGenerator            (генерация квестов)              │
│  ├── GameEngine                (игровая механика)               │
│  └── TelegramBot               (Telegram бот + верификация)     │
├─────────────────────────────────────────────────────────────────┤
│  Jobs: Sidekiq (контакты, уведомления, ROI, рейтинги, cleanup) │
├─────────────────────────────────────────────────────────────────┤
│  Models: Partner, Niche, Service, Location, Quest, Card, etc.   │
└─────────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────────┐
│                     PostgreSQL Database                          │
│                     Redis (Sidekiq + Cache)                      │
└─────────────────────────────────────────────────────────────────┘
```

## Модели данных

### Основные сущности

#### Partner (Партнер/Бизнес)
```
Partner
├── id: uuid
├── company_name: string        # Название компании
├── website: string             # Сайт
├── inn: string                 # ИНН (для верификации)
├── contact_email: string       # Email
├── contact_phone: string       # Телефон
├── telegram_id: string         # Telegram ID
├── telegram_username: string   # Telegram username
├── partner_type: enum          # owner, marketing, self_employed
├── collaboration_budget: decimal # Бюджет на коллаборации
├── verified: boolean           # Верифицирован ли
├── level: enum                 # local, city, federal, global
├── rating: decimal             # Рейтинг партнера (0-5)
├── chips_count: integer        # Количество фишек (игровая валюта)
└── timestamps
```

#### Niche (Ниша)
```
Niche
├── id: uuid
├── name: string                # Название ниши
├── level: enum                 # local, city, federal, global
├── parent_id: uuid             # Родительская ниша (иерархия)
└── description: text
```

#### Service (Услуга)
```
Service
├── id: uuid
├── partner_id: uuid
├── name: string
├── description: text
├── price_from: decimal
├── price_to: decimal
├── duration_days: integer
└── timestamps
```

#### PartnerKpi (KPI партнера)
```
PartnerKpi
├── id: uuid
├── partner_id: uuid
├── average_check: decimal      # Средний чек
├── nps_score: decimal          # NPS клиентов (0-100)
├── deal_cycle_days: integer    # Скорость цикла сделки
├── monthly_clients: integer    # Клиентов в месяц
├── conversion_rate: decimal    # Конверсия (%)
└── recorded_at: datetime       # Дата записи метрик
```

### Игровые сущности

#### Card (Карточка для игры)
```
Card
├── id: uuid
├── name: string                # Название на карточке
├── level: enum                 # local, city, federal, global
├── niche_id: uuid              # Связь с нишей
├── description: text
├── image_url: string
├── special: boolean            # Специальная карточка
├── special_type: string        # Тип спец. карточки
├── partner_example: string     # Пример партнера
└── collaboration_hint: text    # Подсказка для коллаборации
```

**Типы специальных карточек:**
| Тип | Описание |
|-----|----------|
| `neighbor_left` | Коллаборация с соседом слева |
| `neighbor_right` | Коллаборация с соседом справа |
| `moderator_choice` | Модератор выбирает партнера |
| `free_choice` | Свободный выбор партнера |
| `swap_card` | Обмен карточками с другим игроком |
| `double_chips` | Удвоение фишек за этот ход |
| `extra_turn` | Дополнительный ход |
| `challenge` | Придумать коллаборацию за 2 минуты |
| `team_collab` | Командная коллаборация с соседями |
| `wildcard` | Джокер — карточка любого уровня |

#### GameSession (Игровая сессия)
```
GameSession
├── id: uuid
├── status: enum                # waiting, active, voting, finished
├── current_round: integer
├── max_rounds: integer
├── max_participants: integer
├── moderator_id: uuid
├── join_code: string           # Код для присоединения
├── is_final_round: boolean     # Флаг финального раунда
├── started_at: datetime
├── finished_at: datetime
└── timestamps
```

#### GameParticipant (Участник игры)
```
GameParticipant
├── id: uuid
├── game_session_id: uuid
├── partner_id: uuid
├── position: integer           # Позиция на поле (1-40)
├── chips: integer              # Заработанные фишки
├── current_level: enum         # local, city, federal, global
├── turn_order: integer         # Порядок хода
├── is_current_turn: boolean
├── extra_turns: integer        # Дополнительные ходы
└── drawn_card_ids: jsonb       # ID вытянутых карточек (без дубликатов)
```

### Коллаборации

#### Collaboration (Коллаборация)
```
Collaboration
├── id: uuid
├── initiator_id: uuid          # Кто предложил
├── target_id: uuid             # Кому предложено
├── card_id: uuid               # Карточка (если из игры)
├── quest_id: uuid              # Квест (если из квеста)
├── game_session_id: uuid
├── title: string
├── description: text
├── hypotheses: jsonb           # Гипотезы синергии [{title, description}]
├── status: enum                # draft→proposed→negotiating→agreed→completed / rejected
├── estimated_roi: decimal
├── actual_roi: decimal
├── roi_calculation: jsonb
├── agreement_text: text        # Текст договоренности (финальный раунд)
├── agreement_signed: boolean
├── agreement_signed_at: datetime
└── timestamps
```

## Уровни партнеров

| Уровень | Клетки | Кол-во карточек | Примеры |
|---------|--------|-----------------|---------|
| Локальный | 1-10 | 40 | Психолог, нутрициолог, фотограф, коуч, барбер |
| Городской | 11-20 | 40 | Кафе, кинотеатр, фитнес-центр, коворкинг, стоматология |
| Федеральный | 21-30 | 40 | Сбер, Аэрофлот, МТС, Яндекс, Ozon, Wildberries |
| Глобальный | 31-40 | 40 | Nike, Apple, Tesla, Джонни Депп, Илон Маск |

## Специальные клетки на поле

| Клетка | Событие | Описание |
|--------|---------|----------|
| 3 | Обмен карточками | Обменяйтесь с другим игроком |
| 5 | Сосед слева | Коллаборация с соседом слева |
| 8 | Удвоение фишек | +1 бонусная фишка за ход |
| 12 | Дополнительный ход | Ходите ещё раз |
| 15 | Сосед справа | Коллаборация с соседом справа |
| 18 | Вызов | 2 минуты вместо 5 |
| 22 | Командная | Коллаборация с обоими соседями |
| 25 | Выбор модератора | Модератор назначает партнера |
| 28 | Джокер | Карточка любого уровня |
| 33 | Обмен карточками | Обменяйтесь с другим игроком |
| 35 | Свободный выбор | Любой партнер |
| 38 | Удвоение фишек | +1 бонусная фишка за ход |

## Типы квестов

### 1. Коллаборация (collaboration)
- Система выдает карточку из смежной/рандомной ниши
- 5 минут на придумывание коллаборации
- **После выполнения → контакты до 3 реальных партнеров из ниши карточки**

### 2. Нетворкинг (networking)
- Система предлагает конкретного партнера + вопросы для старта общения
- Задание: написать и обсудить коллаборацию
- Награда за установленный контакт

### 3. Неочевидная коллаборация (unconventional)
- Карточка из совершенно другой сферы
- **Нужно описать 3 гипотезы синергии:**
  1. Совместный продукт
  2. Обмен аудиторией
  3. Совместный контент
- **После выполнения → контакты до 3 реальных партнеров + бонусные фишки**

## API Endpoints

### Partners
- `GET /api/v1/partners` — список партнеров с фильтрами
- `GET /api/v1/partners/:id` — детали партнера
- `POST /api/v1/partners` — регистрация
- `PUT /api/v1/partners/:id` — обновление профиля
- `GET /api/v1/partners/:id/matches` — подходящие партнеры
- `GET /api/v1/partners/:id/kpis` — KPI партнера
- `GET /api/v1/partners/search` — поиск по фильтрам

### Collaborations
- `GET /api/v1/collaborations` — список коллабораций
- `POST /api/v1/collaborations` — создать предложение
- `POST /api/v1/collaborations/:id/propose` — предложить
- `POST /api/v1/collaborations/:id/accept` — принять
- `POST /api/v1/collaborations/:id/reject` — отклонить
- `GET /api/v1/collaborations/:id/roi` — расчет ROI

### Quests
- `GET /api/v1/quests` — доступные квесты + активные квесты игрока
- `GET /api/v1/quests/:id` — детали квеста
- `POST /api/v1/quests/:id/start` — начать квест
- `POST /api/v1/quests/:id/complete` — завершить квест (→ контакты)

### Game Sessions
- `GET /api/v1/game/sessions` — список игр (filter: joinable/active/my)
- `POST /api/v1/game/sessions` — создать игру
- `GET /api/v1/game/sessions/:id` — детали
- `GET /api/v1/game/sessions/:id/state` — полное состояние игры
- `POST /api/v1/game/sessions/:id/join` — присоединиться
- `POST /api/v1/game/sessions/:id/start` — начать игру (модератор)
- `POST /api/v1/game/sessions/:id/roll` — бросить кубик
- `POST /api/v1/game/sessions/:id/submit_collaboration` — подать коллаборацию
- `POST /api/v1/game/sessions/:id/vote` — проголосовать
- `POST /api/v1/game/sessions/:id/swap_card` — обменять карточки
- `POST /api/v1/game/sessions/:id/propose_final` — предложить финальную коллаборацию
- `POST /api/v1/game/sessions/:id/sign_agreement` — подписать договоренность

### Game Cards
- `GET /api/v1/game/cards` — список карточек (фильтры: level, regular_only, special_only)
- `GET /api/v1/game/cards/:id` — детали карточки

### Calculator
- `POST /api/v1/calculator/compatibility` — расчет совместимости
- `POST /api/v1/calculator/roi` — расчет ROI
- `POST /api/v1/calculator/partner_score` — итоговый score партнера

### References
- `GET /api/v1/niches` — список ниш
- `GET /api/v1/locations` — список локаций
- `GET /api/v1/services` — список услуг

### Telegram
- `POST /api/v1/telegram/webhook` — webhook для бота

## Telegram Bot команды

| Команда | Описание |
|---------|----------|
| `/start` | Регистрация/вход |
| `/verify` | Верификация бизнеса (анкета 10 шагов) |
| `/profile` | Профиль и KPI |
| `/quest` | Получить квест (выбор типа) |
| `/find` | Найти партнера (топ-5) |
| `/game` | Игровые сессии |
| `/collab` | Мои коллаборации |
| `/help` | Справка |

## Распределение фишек

| Событие | Фишки | Описание |
|---------|-------|----------|
| Переход на новый уровень | +1 | От модератора |
| Победа в голосовании раунда | +1 | За лучшую коллаборацию |
| Спец. клетка: удвоение | +1 | Бонусная фишка |
| Выполнение квеста (easy) | +1 | |
| Выполнение квеста (medium) | +2 | |
| Выполнение квеста (hard) | +3 | |
| Подписанная договоренность (финал) | +2 | Обеим сторонам |

## Верификация через Telegram

Пошаговая анкета (10 шагов):
1. Название компании
2. Сайт (или «нет»)
3. ИНН (или «нет» для самозанятых)
4. Контакт (телефон/email)
5. Основная ниша (выбор из кнопок)
6. Бюджет на коллаборации (кнопки или число)
7. Город/регион работы
8. KPI: средний чек
9. KPI: NPS (или «нет»)
10. KPI: цикл сделки в днях (или «нет»)

Состояние анкеты хранится в Redis cache (TTL 30 мин).
