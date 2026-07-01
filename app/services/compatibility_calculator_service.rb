# frozen_string_literal: true

# Сервис расчета совместимости партнеров
#
# Формула:
# Совместимость = (Niche × 0.3) + (Geo × 0.2) + (KPI × 0.2) + (Services × 0.3)
#
# @example
#   result = CompatibilityCalculatorService.call(partner1, partner2)
#   result[:score] # => 0.85
#   result[:details] # => { niche_match: 0.8, geo_match: 1.0, ... }
#
class CompatibilityCalculatorService < ApplicationService
  # Веса компонентов (можно вынести в конфиг)
  WEIGHTS = {
    niche: 0.3,
    geo: 0.2,
    kpi: 0.2,
    services: 0.3
  }.freeze

  # Коэффициенты для расчета совпадения ниш
  NICHE_SCORES = {
    same: 1.0,           # Та же ниша
    sibling: 0.8,        # Смежная ниша (общий родитель)
    complementary: 0.6,  # Комплементарная ниша
    compatible: 0.4,     # Совместимые, но разные
    different: 0.3       # Разные ниши
  }.freeze

  # Коэффициенты для расчета совпадения географии
  GEO_SCORES = {
    same_city: 1.0,
    same_region: 0.8,
    same_country: 0.5,
    both_global: 0.4,
    different: 0.2
  }.freeze

  def initialize(partner1, partner2, options = {})
    @partner1 = partner1
    @partner2 = partner2
    @options = options
  end

  def call
    details = {
      niche_match: calculate_niche_match,
      geo_match: calculate_geo_match,
      kpi_match: calculate_kpi_match,
      service_complementarity: calculate_service_complementarity
    }

    score = (details[:niche_match] * WEIGHTS[:niche]) +
            (details[:geo_match] * WEIGHTS[:geo]) +
            (details[:kpi_match] * WEIGHTS[:kpi]) +
            (details[:service_complementarity] * WEIGHTS[:services])

    {
      score: score.round(4).to_f,
      percentage: (score * 100).round(2).to_f,
      details: details,
      recommendation: generate_recommendation(score),
      weights_used: WEIGHTS
    }
  end

  private

  # Расчет совпадения ниш
  def calculate_niche_match
    niches1 = @partner1.niches.pluck(:id)
    niches2 = @partner2.niches.pluck(:id)

    return 0.3 if niches1.empty? || niches2.empty?

    # Прямое совпадение
    return NICHE_SCORES[:same] if (niches1 & niches2).any?

    # Смежные ниши (общий родитель)
    parents1 = @partner1.niches.where.not(parent_id: nil).pluck(:parent_id)
    parents2 = @partner2.niches.where.not(parent_id: nil).pluck(:parent_id)
    return NICHE_SCORES[:sibling] if (parents1 & parents2).any?

    # Проверка комплементарности через таблицу связей
    complementary = NicheComplementarity.where(
      niche_id: niches1,
      complementary_niche_id: niches2
    ).or(
      NicheComplementarity.where(
        niche_id: niches2,
        complementary_niche_id: niches1
      )
    )

    if complementary.exists?
      # Берем максимальный score комплементарности
      max_score = complementary.maximum(:compatibility_score) || NICHE_SCORES[:complementary]
      return [max_score, NICHE_SCORES[:complementary]].max
    end

    # Базовый коэффициент для разных ниш
    NICHE_SCORES[:different]
  end

  # Расчет совпадения географии
  def calculate_geo_match
    locations1 = @partner1.locations
    locations2 = @partner2.locations

    return 0.5 if locations1.empty? || locations2.empty?

    # Проверка совпадения городов
    cities1 = locations1.where(location_type: :city).pluck(:id)
    cities2 = locations2.where(location_type: :city).pluck(:id)
    return GEO_SCORES[:same_city] if (cities1 & cities2).any?

    # Проверка совпадения регионов
    regions1 = locations1.where(location_type: :region).pluck(:id)
    regions2 = locations2.where(location_type: :region).pluck(:id)
    return GEO_SCORES[:same_region] if (regions1 & regions2).any?

    # Проверка города в том же регионе
    city_regions1 = locations1.where(location_type: :city).pluck(:parent_id).compact
    city_regions2 = locations2.where(location_type: :city).pluck(:parent_id).compact
    return GEO_SCORES[:same_region] if (city_regions1 & regions2).any? || (city_regions2 & regions1).any?

    # Проверка страны
    countries1 = locations1.where(location_type: :country).pluck(:id)
    countries2 = locations2.where(location_type: :country).pluck(:id)
    return GEO_SCORES[:same_country] if (countries1 & countries2).any?

    # Оба работают глобально
    return GEO_SCORES[:both_global] if @partner1.level_global? && @partner2.level_global?

    GEO_SCORES[:different]
  end

  # Расчет совпадения KPI по скорости цикла сделки
  def calculate_kpi_match
    kpi1 = @partner1.current_kpi
    kpi2 = @partner2.current_kpi

    # Нет данных - средний балл
    return 0.5 unless kpi1 && kpi2

    base_score = calculate_speed_match(kpi1, kpi2)
    bonus = calculate_kpi_bonuses(kpi1, kpi2)

    [base_score + bonus, 1.0].min
  end

  def calculate_speed_match(kpi1, kpi2)
    cycle1 = kpi1.deal_cycle_days
    cycle2 = kpi2.deal_cycle_days

    return 0.5 unless cycle1 && cycle2

    max_cycle = [cycle1, cycle2].max
    return 1.0 if max_cycle.zero?

    diff = (cycle1 - cycle2).abs
    1.0 - (diff.to_f / max_cycle)
  end

  def calculate_kpi_bonuses(kpi1, kpi2)
    bonus = 0.0

    # Бонус за близкий средний чек (±20%)
    if kpi1.average_check && kpi2.average_check
      min_check = [kpi1.average_check, kpi2.average_check].min
      max_check = [kpi1.average_check, kpi2.average_check].max
      check_ratio = max_check.positive? ? min_check / max_check : 0
      bonus += 0.1 if check_ratio >= 0.8
    end

    # Бонус за высокий NPS обоих (>70)
    if kpi1.nps_score && kpi2.nps_score
      bonus += 0.1 if kpi1.nps_score >= 70 && kpi2.nps_score >= 70
    end

    # Бонус за схожую конверсию (±10%)
    if kpi1.conversion_rate && kpi2.conversion_rate
      conv_diff = (kpi1.conversion_rate - kpi2.conversion_rate).abs
      bonus += 0.05 if conv_diff <= 10
    end

    bonus
  end

  # Расчет дополняемости услуг
  def calculate_service_complementarity
    services1 = @partner1.services.active
    services2 = @partner2.services.active

    return 0.4 if services1.empty? || services2.empty?

    niche_ids1 = @partner1.niches.pluck(:id)
    niche_ids2 = @partner2.niches.pluck(:id)

    niche_complementarity = NicheComplementarity.where(
      niche_id: niche_ids1,
      complementary_niche_id: niche_ids2
    ).or(
      NicheComplementarity.where(
        niche_id: niche_ids2,
        complementary_niche_id: niche_ids1
      )
    )

    if niche_complementarity.exists?
      max_score = niche_complementarity.maximum(:compatibility_score) || 0.6
      return [max_score, 0.6].max
    end

    # Получаем ниши услуг
    niche_ids1 = services1.pluck(:niche_id).compact
    niche_ids2 = services2.pluck(:niche_id).compact

    # Проверка цепочки услуг (chain)
    chain_exists = NicheComplementarity.where(
      niche_id: niche_ids1,
      complementary_niche_id: niche_ids2,
      relationship: 'chain'
    ).exists?
    return 1.0 if chain_exists

    # Проверка синергии
    synergy_exists = NicheComplementarity.where(
      niche_id: niche_ids1,
      complementary_niche_id: niche_ids2,
      relationship: 'synergy'
    ).exists?
    return 0.8 if synergy_exists

    # Проверка кросс-продаж
    cross_sell_exists = NicheComplementarity.where(
      niche_id: niche_ids1,
      complementary_niche_id: niche_ids2,
      relationship: 'cross_sell'
    ).exists?
    return 0.6 if cross_sell_exists

    # Проверка пересечения ниш (конкуренция)
    overlap = niche_ids1 & niche_ids2
    return 0.3 if overlap.any?

    # Ценовая совместимость
    price_compatibility = calculate_price_compatibility(services1, services2)

    # Базовый для несвязанных (потенциал для креатива) + модификатор цены
    [0.4 + (price_compatibility * 0.2), 0.6].min
  end

  def calculate_price_compatibility(services1, services2)
    avg1 = services1.map(&:average_price).compact
    avg2 = services2.map(&:average_price).compact

    return 0.5 if avg1.empty? || avg2.empty?

    mean1 = avg1.sum / avg1.size
    mean2 = avg2.sum / avg2.size

    return 1.0 if mean1.zero? && mean2.zero?

    max_mean = [mean1, mean2].max
    diff = (mean1 - mean2).abs

    1.0 - [diff / max_mean, 1.0].min
  end

  # Генерация рекомендации на основе score
  def generate_recommendation(score)
    case score
    when 0.85..1.0
      {
        level: 'excellent',
        message: 'Идеальная совместимость! Рекомендуем начать переговоры.',
        synergy_multiplier: 2.0
      }
    when 0.7...0.85
      {
        level: 'good',
        message: 'Отличная совместимость. Высокий потенциал для коллаборации.',
        synergy_multiplier: 1.5
      }
    when 0.5...0.7
      {
        level: 'moderate',
        message: 'Хорошая совместимость. Стоит рассмотреть варианты сотрудничества.',
        synergy_multiplier: 1.15
      }
    when 0.3...0.5
      {
        level: 'low',
        message: 'Средняя совместимость. Потребуется креативный подход.',
        synergy_multiplier: 1.0
      }
    else
      {
        level: 'minimal',
        message: 'Низкая совместимость. Возможна неочевидная коллаборация.',
        synergy_multiplier: 1.0
      }
    end
  end
end
