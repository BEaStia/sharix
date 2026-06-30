# frozen_string_literal: true

# KPI метрики партнера
class PartnerKpi < ApplicationRecord
  belongs_to :partner

  # Validations
  validates :recorded_at, presence: true
  validates :average_check, numericality: { greater_than: 0 }, allow_nil: true
  validates :nps_score, numericality: { in: 0..100 }, allow_nil: true
  validates :deal_cycle_days, numericality: { greater_than: 0 }, allow_nil: true
  validates :monthly_clients, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :conversion_rate, numericality: { in: 0..100 }, allow_nil: true

  # Scopes
  scope :recent, -> { order(recorded_at: :desc) }
  scope :in_period, ->(from, to) { where(recorded_at: from..to) }

  # Callbacks
  before_validation :set_recorded_at, on: :create

  def completeness_score
    fields = %i[average_check nps_score deal_cycle_days monthly_clients conversion_rate]
    filled = fields.count { |f| send(f).present? }
    (filled.to_f / fields.count * 100).round
  end

  private

  def set_recorded_at
    self.recorded_at ||= Time.current
  end
end
