# frozen_string_literal: true

# Услуга партнера
class Service < ApplicationRecord
  belongs_to :partner
  belongs_to :niche, optional: true

  # Validations
  validates :name, presence: true
  validates :price_from, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :price_to, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :duration_days, numericality: { greater_than: 0 }, allow_nil: true
  validate :price_range_valid

  # Scopes
  scope :active, -> { where(active: true) }
  scope :by_price_range, ->(min, max) { where('price_from >= ? AND price_to <= ?', min, max) }

  def price_range
    return nil unless price_from || price_to

    "#{price_from || '?'} - #{price_to || '?'} ₽"
  end

  def average_price
    return nil unless price_from && price_to

    (price_from + price_to) / 2
  end

  private

  def price_range_valid
    return unless price_from && price_to && price_from > price_to

    errors.add(:price_to, 'должна быть больше или равна начальной цене')
  end
end
