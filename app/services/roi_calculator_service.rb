# frozen_string_literal: true

# Сервис расчета ROI коллаборации
#
# Формула:
# ROI = ((Projected_Revenue - Total_Cost) / Total_Cost) × 100%
#
# Projected_Revenue = (Cross_Audience + New_Product + Brand_Exposure) × Synergy_Multiplier
#
# @example
#   result = RoiCalculatorService.call(partner1, partner2, collaboration)
#   result[:roi] # => 189.5
#   result[:details] # => { projected_revenue: 135356, total_cost: 46768, ... }
#
class RoiCalculatorService < ApplicationService
  # Дефолтные значения для расчетов
  DEFAULTS = {
    conversion_rate: 0.03,           # 3% конверсия по умолчанию
    brand_lift_coefficient: 1.2,     # Коэффициент влияния на бренд
    cpm_equivalent: 50,              # Эквивалент CPM в рублях
    platform_commission_rate: 0.05,  # Комиссия платформы 5%
    hourly_rate: 1000,               # Стоимость часа работы
    default_hours: 20,               # Часов на организацию
    profit_margin: 0.5               # Маржинальность по умолчанию
  }.freeze

  # Множители синергии
  SYNERGY_MULTIPLIERS = {
    excellent: 2.0,   # compatibility > 0.95
    high: 1.5,        # compatibility > 0.85
    good: 1.3,        # compatibility > 0.7
    moderate: 1.15,   # compatibility > 0.5
    low: 1.0          # compatibility <= 0.5
  }.freeze

  def initialize(initiator, target, collaboration = nil, options = {})
    @initiator = initiator
    @target = target
    @collaboration = collaboration
    @options = DEFAULTS.merge(options)
  end

  def call
    # Расчет совместимости
    compatibility = CompatibilityCalculatorService.call(@initiator, @target)
    synergy_multiplier = calculate_synergy_multiplier(compatibility[:score])

    # Компоненты дохода
    cross_audience = calculate_cross_audience_value
    new_product = calculate_new_product_value
    brand_exposure = calculate_brand_exposure_value

    # Общий прогнозируемый доход
    gross_revenue = cross_audience + new_product + brand_exposure
    projected_revenue = gross_revenue * synergy_multiplier

    # Затраты
    costs = calculate_total_costs(projected_revenue)
    total_cost = costs.values.sum

    # ROI
    roi = total_cost.positive? ? ((projected_revenue - total_cost) / total_cost * 100).round(2) : 0
    projected_revenue = projected_revenue.round(2).to_f
    total_cost = total_cost.round(2).to_f
    net_profit = projected_revenue - total_cost

    {
      roi: roi.to_f,
      projected_revenue: projected_revenue,
      total_cost: total_cost,
      net_profit: net_profit,
      details: {
        revenue_components: {
          cross_audience_value: cross_audience.round(2).to_f,
          new_product_value: new_product.round(2).to_f,
          brand_exposure_value: brand_exposure.round(2).to_f,
          gross_revenue: gross_revenue.round(2).to_f
        },
        synergy: {
          compatibility_score: compatibility[:score],
          multiplier: synergy_multiplier
        },
        costs: costs.transform_values { |v| v.round(2) }
      },
      recommendation: generate_recommendation(roi),
      payback_estimate: estimate_payback(projected_revenue, total_cost)
    }
  end

  private

  # Доступ к аудитории партнера
  def calculate_cross_audience_value
    target_kpi = @target.current_kpi
    initiator_kpi = @initiator.current_kpi

    return 0 unless target_kpi && initiator_kpi

    monthly_clients = target_kpi.monthly_clients || 0
    conversion = @options[:conversion_rate]
    average_check = initiator_kpi.average_check || 0

    # Для инициатора: аудитория таргета × конверсия × свой средний чек
    initiator_value = monthly_clients * conversion * average_check

    # Обратный расчет для таргета
    initiator_clients = initiator_kpi.monthly_clients || 0
    target_check = target_kpi.average_check || 0
    target_value = initiator_clients * conversion * target_check

    # Возвращаем сумму (обе стороны получают ценность)
    initiator_value + target_value
  end

  # Ценность совместного продукта/услуги
  def calculate_new_product_value
    # Берем услуги обоих партнеров
    initiator_services = @initiator.services.active
    target_services = @target.services.active

    return 0 if initiator_services.empty? || target_services.empty?

    # Средняя цена услуг
    avg_initiator = average_service_price(initiator_services)
    avg_target = average_service_price(target_services)

    return 0 if avg_initiator.zero? && avg_target.zero?

    # Прогноз: совместный продукт = сумма средних × маржа × прогноз продаж
    combined_price = avg_initiator + avg_target
    projected_sales = estimate_projected_sales
    margin = @options[:profit_margin]

    combined_price * projected_sales * margin
  end

  # Ценность узнаваемости бренда
  def calculate_brand_exposure_value
    target_kpi = @target.current_kpi
    initiator_kpi = @initiator.current_kpi

    # Охват аудитории
    target_reach = target_kpi&.audience_reach || estimate_audience_reach(@target)
    initiator_reach = initiator_kpi&.audience_reach || estimate_audience_reach(@initiator)

    total_reach = target_reach + initiator_reach
    cpm = @options[:cpm_equivalent]
    brand_lift = @options[:brand_lift_coefficient]

    # CPM formula: (reach / 1000) * cpm * brand_lift
    (total_reach.to_f / 1000) * cpm * brand_lift
  end

  # Расчет общих затрат
  def calculate_total_costs(projected_revenue)
    {
      time_investment: calculate_time_investment,
      marketing_budget: calculate_marketing_budget,
      operational_costs: calculate_operational_costs,
      platform_commission: projected_revenue * @options[:platform_commission_rate]
    }
  end

  def calculate_time_investment
    hours = @options[:hours] || @options[:default_hours]
    rate = @options[:hourly_rate]
    hours * rate
  end

  def calculate_marketing_budget
    # Берем из опций или рассчитываем как % от бюджета коллаборации
    @options[:marketing_budget] || calculate_default_marketing_budget
  end

  def calculate_default_marketing_budget
    budget1 = @initiator.collaboration_budget || 0
    budget2 = @target.collaboration_budget || 0
    total_budget = budget1 + budget2

    # 30% от общего бюджета на маркетинг
    total_budget * 0.3
  end

  def calculate_operational_costs
    @options[:operational_costs] || 5000 # Дефолт 5000 рублей
  end

  # Вспомогательные методы
  def calculate_synergy_multiplier(compatibility_score)
    case compatibility_score
    when 0.95..1.0 then SYNERGY_MULTIPLIERS[:excellent]
    when 0.85...0.95 then SYNERGY_MULTIPLIERS[:high]
    when 0.7...0.85 then SYNERGY_MULTIPLIERS[:good]
    when 0.5...0.7 then SYNERGY_MULTIPLIERS[:moderate]
    else SYNERGY_MULTIPLIERS[:low]
    end
  end

  def average_service_price(services)
    prices = services.map(&:average_price).compact
    return 0 if prices.empty?

    prices.sum / prices.size
  end

  def estimate_projected_sales
    # Оценка продаж на основе KPI
    initiator_kpi = @initiator.current_kpi
    target_kpi = @target.current_kpi

    initiator_clients = initiator_kpi&.monthly_clients || 10
    target_clients = target_kpi&.monthly_clients || 10

    # 5-10% от меньшей аудитории могут купить совместный продукт
    [initiator_clients, target_clients].min * 0.07
  end

  def estimate_audience_reach(partner)
    kpi = partner.current_kpi
    monthly_clients = kpi&.monthly_clients || 100

    # Охват примерно в 10 раз больше клиентской базы
    monthly_clients * 10
  end

  def generate_recommendation(roi)
    case roi
    when 200..Float::INFINITY
      {
        level: 'excellent',
        message: 'Отличный ROI! Коллаборация высоко рекомендуется.',
        action: 'proceed'
      }
    when 100...200
      {
        level: 'good',
        message: 'Хороший ROI. Стоит рассмотреть коллаборацию.',
        action: 'consider'
      }
    when 50...100
      {
        level: 'moderate',
        message: 'Умеренный ROI. Рекомендуется детальный анализ.',
        action: 'analyze'
      }
    when 0...50
      {
        level: 'low',
        message: 'Низкий ROI. Требуется оптимизация затрат.',
        action: 'optimize'
      }
    else
      {
        level: 'negative',
        message: 'Отрицательный ROI. Коллаборация не рекомендуется в текущем виде.',
        action: 'reconsider'
      }
    end
  end

  def estimate_payback(revenue, cost)
    return nil if revenue.zero?

    # Месяцев до окупаемости (предполагаем равномерный доход)
    months = (cost / (revenue / 12.0)).ceil
    {
      months: months,
      description: months <= 3 ? 'Быстрая окупаемость' : (months <= 6 ? 'Средняя окупаемость' : 'Длительная окупаемость')
    }
  end
end
