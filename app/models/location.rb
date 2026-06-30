# frozen_string_literal: true

# Географическое расположение
class Location < ApplicationRecord
  enum :location_type, { city: 0, region: 1, country: 2, global: 3 }, prefix: true

  # Self-referential for hierarchy
  belongs_to :parent, class_name: 'Location', optional: true
  has_many :children, class_name: 'Location', foreign_key: 'parent_id', dependent: :nullify, inverse_of: :parent

  # Associations
  has_many :partner_locations, dependent: :destroy
  has_many :partners, through: :partner_locations

  # Validations
  validates :name, presence: true

  # Scopes
  scope :cities, -> { where(location_type: :city) }
  scope :regions, -> { where(location_type: :region) }
  scope :countries, -> { where(location_type: :country) }

  def full_path
    path = [name]
    current = parent
    while current
      path.unshift(current.name)
      current = current.parent
    end
    path.join(', ')
  end
end
