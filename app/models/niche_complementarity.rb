# frozen_string_literal: true

# Связь дополняющих друг друга ниш
class NicheComplementarity < ApplicationRecord
  RELATIONSHIPS = %w[chain synergy cross_sell].freeze

  belongs_to :niche
  belongs_to :complementary_niche, class_name: 'Niche'

  # Validations
  validates :complementary_niche_id, uniqueness: { scope: :niche_id }
  validates :compatibility_score, numericality: { in: 0..1 }
  validates :relationship, inclusion: { in: RELATIONSHIPS }, allow_nil: true

  # chain - услуга A ведет к услуге B
  # synergy - A + B усиливают друг друга
  # cross_sell - услуги для одной ЦА, кросс-продажи

  # Scopes
  scope :by_relationship, ->(rel) { where(relationship: rel) }
  scope :high_compatibility, -> { where('compatibility_score >= ?', 0.7) }
end
