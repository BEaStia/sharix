# Формулы расчета Коллабикс

## 1. Расчет совместимости партнеров (Compatibility Score)

### Основная формула

```
Совместимость = (Niche × 0.3) + (Geo × 0.2) + (KPI × 0.2) + (Services × 0.3)
```

Результат: значение от 0.0 до 1.0 (или 0% — 100%)

---

### 1.1 Совпадение ниш (Niche Match)

| Условие | Коэффициент | Описание |
|---------|-------------|----------|
| Одинаковая ниша | 1.0 | Оба партнера в одной нише |
| Смежная ниша | 0.8 | Общая родительская категория |
| Комплементарная | 0.6 | Услуги дополняют друг друга |
| Разные, но совместимые | 0.4 | Есть потенциал для креатива |
| Несовместимые | 0.1 | Минимальный базовый балл |

**Алгоритм:**
```ruby
def calculate_niche_match(partner1, partner2)
  niches1 = partner1.niches.pluck(:id)
  niches2 = partner2.niches.pluck(:id)
  
  # Прямое совпадение
  direct_match = (niches1 & niches2).any?
  return 1.0 if direct_match
  
  # Смежные ниши (общий родитель)
  parents1 = partner1.niches.map(&:parent_id).compact
  parents2 = partner2.niches.map(&:parent_id).compact
  sibling_match = (parents1 & parents2).any?
  return 0.8 if sibling_match
  
  # Комплементарность через таблицу связей
  complementary = NicheComplementarity.exists?(
    niche_id: niches1, complementary_niche_id: niches2
  )
  return 0.6 if complementary
  
  # Базовый коэффициент для разных ниш
  0.3
end
```

---

### 1.2 Совпадение географии (Geo Match)

| Условие | Коэффициент | Описание |
|---------|-------------|----------|
| Один город | 1.0 | Максимальная локальная синергия |
| Один регион | 0.8 | Региональное партнерство |
| Одна страна | 0.5 | Федеральный охват |
| Разные страны (оба глобальные) | 0.4 | Международная коллаборация |
| Разные страны (один локальный) | 0.2 | Ограниченная совместимость |

**Алгоритм:**
```ruby
def calculate_geo_match(partner1, partner2)
  locations1 = partner1.locations
  locations2 = partner2.locations
  
  # Проверка совпадения городов
  cities1 = locations1.where(location_type: 'city').pluck(:id)
  cities2 = locations2.where(location_type: 'city').pluck(:id)
  return 1.0 if (cities1 & cities2).any?
  
  # Проверка совпадения регионов
  regions1 = locations1.where(location_type: 'region').pluck(:id)
  regions2 = locations2.where(location_type: 'region').pluck(:id)
  return 0.8 if (regions1 & regions2).any?
  
  # Проверка страны
  countries1 = locations1.where(location_type: 'country').pluck(:id)
  countries2 = locations2.where(location_type: 'country').pluck(:id)
  return 0.5 if (countries1 & countries2).any?
  
  # Оба работают глобально
  both_global = partner1.level == 'global' && partner2.level == 'global'
  return 0.4 if both_global
  
  0.2
end
```

---

### 1.3 Совпадение KPI по скорости (KPI Speed Match)

Сравниваем скорость цикла сделки — чем ближе, тем лучше для синхронизации процессов.

**Формула:**
```
KPI_Match = 1 - (|Cycle1 - Cycle2| / max(Cycle1, Cycle2))
```

**Пример:**
- Партнер 1: цикл сделки 14 дней
- Партнер 2: цикл сделки 21 день
- KPI_Match = 1 - (7 / 21) = 1 - 0.33 = 0.67

**Дополнительные факторы:**

| Фактор | Влияние | Описание |
|--------|---------|----------|
| Близкий средний чек (±20%) | +0.1 | Схожая ценовая категория |
| Высокий NPS обоих (>70) | +0.1 | Качественные партнеры |
| Схожая конверсия (±10%) | +0.05 | Похожая эффективность |

**Алгоритм:**
```ruby
def calculate_kpi_match(partner1, partner2)
  kpi1 = partner1.current_kpi
  kpi2 = partner2.current_kpi
  
  return 0.5 unless kpi1 && kpi2  # Нет данных — средний балл
  
  # Основной расчет по скорости
  cycle1 = kpi1.deal_cycle_days
  cycle2 = kpi2.deal_cycle_days
  max_cycle = [cycle1, cycle2].max
  
  speed_match = 1.0 - ((cycle1 - cycle2).abs.to_f / max_cycle)
  
  # Бонусы
  bonus = 0.0
  
  # Близкий средний чек
  check_ratio = [kpi1.average_check, kpi2.average_check].min / 
                [kpi1.average_check, kpi2.average_check].max
  bonus += 0.1 if check_ratio >= 0.8
  
  # Высокий NPS
  bonus += 0.1 if kpi1.nps_score >= 70 && kpi2.nps_score >= 70
  
  [speed_match + bonus, 1.0].min  # Максимум 1.0
end
```

---

### 1.4 Дополняемость услуг (Service Complementarity)

Оцениваем, насколько услуги партнеров дополняют друг друга.

| Критерий | Коэффициент | Описание |
|----------|-------------|----------|
| Услуги создают цепочку | 1.0 | A → B (одна ведет к другой) |
| Услуги усиливают друг друга | 0.8 | A + B > A, B по отдельности |
| Услуги для одной ЦА, но разные | 0.6 | Кросс-продажи возможны |
| Услуги пересекаются | 0.3 | Конкуренция |
| Услуги не связаны | 0.4 | Нужен креатив |

**Алгоритм:**
```ruby
def calculate_service_complementarity(partner1, partner2)
  services1 = partner1.services
  services2 = partner2.services
  
  # Проверяем через таблицу комплементарности услуг
  complementary_pairs = ServiceComplementarity.where(
    service_id: services1.pluck(:id),
    complementary_service_id: services2.pluck(:id)
  )
  
  return 1.0 if complementary_pairs.where(relationship: 'chain').exists?
  return 0.8 if complementary_pairs.where(relationship: 'synergy').exists?
  return 0.6 if complementary_pairs.where(relationship: 'cross_sell').exists?
  
  # Проверка пересечения (конкуренция)
  overlap = services1.pluck(:niche_id) & services2.pluck(:niche_id)
  return 0.3 if overlap.any?
  
  0.4  # Базовый для несвязанных (потенциал для креатива)
end
```

---

## 2. Расчет ROI коллаборации

### Основная формула

```
ROI = ((Projected_Revenue - Total_Cost) / Total_Cost) × 100%
```

---

### 2.1 Прогнозируемый доход (Projected Revenue)

```
Projected_Revenue = Cross_Audience + New_Product + Brand_Exposure
                    × Synergy_Multiplier
```

#### Cross-Audience Value (Доступ к аудитории партнера)

```ruby
cross_audience_value = 
  partner.monthly_clients ×      # Аудитория партнера
  estimated_conversion ×         # Ожидаемая конверсия (2-5%)
  own.average_check              # Свой средний чек
```

**Пример:**
- Партнер имеет 1000 клиентов/месяц
- Ожидаемая конверсия: 3%
- Свой средний чек: 5000₽
- Cross_Audience = 1000 × 0.03 × 5000 = 150,000₽

#### New Product Value (Ценность нового продукта)

```ruby
new_product_value = 
  projected_sales_units ×        # Прогноз продаж
  combined_price ×               # Цена совместного продукта
  profit_margin                  # Маржинальность
```

#### Brand Exposure Value (Узнаваемость бренда)

```ruby
brand_exposure_value = 
  partner.audience_reach ×       # Охват партнера
  cpm_equivalent ×               # Эквивалент CPM (стоимость 1000 показов)
  brand_lift_coefficient         # Коэффициент влияния на бренд
```

---

### 2.2 Коэффициент синергии (Synergy Multiplier)

| Совместимость | Множитель | Описание |
|---------------|-----------|----------|
| < 0.5 | 1.0 | Базовый уровень |
| 0.5 — 0.7 | 1.15 | Хорошая совместимость |
| 0.7 — 0.85 | 1.3 | Отличная совместимость |
| 0.85 — 0.95 | 1.5 | Сильная синергия |
| > 0.95 | 2.0 | Идеальное партнерство |

```ruby
def synergy_multiplier(compatibility_score)
  case compatibility_score
  when 0.95..1.0 then 2.0
  when 0.85...0.95 then 1.5
  when 0.7...0.85 then 1.3
  when 0.5...0.7 then 1.15
  else 1.0
  end
end
```

---

### 2.3 Общие затраты (Total Cost)

```
Total_Cost = Time_Investment + Marketing_Budget + 
             Operational_Costs + Platform_Commission
```

| Компонент | Формула | Описание |
|-----------|---------|----------|
| Time Investment | hours × hourly_rate | Время на организацию |
| Marketing Budget | Согласованный бюджет | На продвижение коллаборации |
| Operational Costs | Производство, логистика | Операционные расходы |
| Platform Commission | revenue × 0.05-0.15 | Комиссия платформы |

---

### 2.4 Пример полного расчета ROI

**Исходные данные:**
- Партнер A: Фитнес-студия, 500 клиентов/мес, чек 3000₽
- Партнер B: Нутрициолог, 200 клиентов/мес, чек 5000₽
- Совместимость: 0.82

**Расчет для Партнера A:**

```
Cross_Audience = 200 × 0.04 × 3000 = 24,000₽
New_Product (совместная программа) = 20 × 8000 × 0.5 = 80,000₽
Brand_Exposure = 2000 × 0.05 × 1.2 = 120₽

Synergy_Multiplier = 1.3 (совместимость 0.82)

Projected_Revenue = (24,000 + 80,000 + 120) × 1.3 = 135,356₽

Total_Cost:
- Time: 20 hours × 1000₽ = 20,000₽
- Marketing: 15,000₽
- Operations: 5,000₽
- Commission: 135,356 × 0.05 = 6,768₽
Total = 46,768₽

ROI = ((135,356 - 46,768) / 46,768) × 100% = 189%
```

---

## 3. Формула подбора "идеального партнера"

### Итоговый Score

```
Partner_Score = 
  Compatibility × 0.4 +           # Совместимость
  ROI_Potential × 0.3 +           # Потенциал ROI
  Reliability × 0.2 +             # Надежность
  Activity × 0.1                  # Активность на платформе
```

### Reliability Score (Надежность)

```ruby
reliability = 
  verified_bonus +                # +0.2 если верифицирован
  completed_collabs_ratio +       # Доля успешных коллабораций
  nps_normalized +                # NPS / 100
  rating_normalized               # Рейтинг / 5
```

### Activity Score (Активность)

```ruby
activity = 
  logins_last_30_days / 30 +      # Частота входов
  quests_completed / 10 +         # Выполненные квесты
  proposals_sent / 5              # Отправленные предложения
```

---

## 4. Игровые механики

### Механика хода

1. Игрок бросает кубик (1-6)
2. Перемещается на поле (позиция 1-40, макс. 40)
3. Проверяется переход на новый уровень → +1 фишка от модератора
4. Проверяется спец-клетка → спец-событие
5. Вытягивается карточка соответствующего уровня (без повторов в рамках сессии)
6. 5 минут на придумывание коллаборации (2 мин при challenge, 7 мин при team_collab)
7. Подача коллаборации → переход хода (или доп. ход при extra_turn)
8. После полного круга → голосование → победитель получает фишку
9. После max_rounds → финальный раунд

### Специальные клетки

| Клетка | Событие | Эффект |
|--------|---------|--------|
| 3, 33 | `swap_card` | Обмен последней карточкой с другим игроком |
| 5 | `neighbor_left` | Коллаборация с соседом слева |
| 8, 38 | `double_chips` | +1 бонусная фишка + обычная карточка |
| 12 | `extra_turn` | Дополнительный ход после текущего |
| 15 | `neighbor_right` | Коллаборация с соседом справа |
| 18 | `challenge` | Обычная карточка, но только 2 минуты! |
| 22 | `team_collab` | Командная коллаборация с обоими соседями (7 мин) |
| 25 | `moderator_choice` | Модератор выбирает партнера |
| 28 | `wildcard` | Джокер — игрок выбирает карточку любого уровня |
| 35 | `free_choice` | Свободный выбор любого партнера |

### Финальный раунд

1. После последнего раунда голосования → `is_final_round = true`
2. Игроки предлагают коллаборации **друг другу** (не по карточкам)
3. Для каждой предложенной коллаборации автоматически считается ROI
4. Партнеры могут подписать договоренность (`agreement_text`)
5. За подписание → +2 фишки обеим сторонам
6. Победитель определяется по общему количеству фишек

### Распределение фишек

| Событие | Фишки | Источник |
|---------|-------|----------|
| Переход на новый уровень | +1 | Автоматически (от модератора) |
| Победа в голосовании раунда | +1 | За лучшую коллаборацию в раунде |
| Спец. клетка `double_chips` | +1 | Автоматически при подаче коллаборации |
| Выполнение квеста (easy) | +1 | За завершение квеста |
| Выполнение квеста (medium) | +2 | За завершение квеста |
| Выполнение квеста (hard) | +3 | За завершение квеста |
| Подписание договоренности (финал) | +2 | Обеим сторонам |

---

## 5. Настраиваемые коэффициенты

Все коэффициенты можно настроить через конфигурацию:

```yaml
# config/compatibility_weights.yml
compatibility:
  niche_weight: 0.3
  geo_weight: 0.2
  kpi_weight: 0.2
  service_weight: 0.3

roi:
  conversion_rate_default: 0.03
  brand_lift_default: 1.2
  platform_commission: 0.05

synergy:
  level_1: { min: 0.0, max: 0.5, multiplier: 1.0 }
  level_2: { min: 0.5, max: 0.7, multiplier: 1.15 }
  level_3: { min: 0.7, max: 0.85, multiplier: 1.3 }
  level_4: { min: 0.85, max: 0.95, multiplier: 1.5 }
  level_5: { min: 0.95, max: 1.0, multiplier: 2.0 }
```

---

## 6. Квесты и контакты

### Механика выдачи контактов после квеста

Для квестов типа `collaboration` и `unconventional`:

1. Игрок выполняет квест (описывает коллаборацию / 3 гипотезы)
2. Система находит до 3 верифицированных партнеров из ниши карточки
3. Если в нише мало партнеров — расширяется на смежные ниши (общий родитель)
4. Контакты сохраняются в `partner_quest.response` (JSON)
5. `SendQuestContactsJob` отправляет контакты через Telegram:
   - Название компании
   - Email
   - Telegram username
   - Ниши

### Шаблон гипотез для unconventional

Минимум 3 гипотезы:
1. **Совместный продукт** — какой продукт/услугу можно создать вместе?
2. **Обмен аудиторией** — как привлечь клиентов друг друга?
3. **Совместный контент** — какой контент создать для продвижения?
