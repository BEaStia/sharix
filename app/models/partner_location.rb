# frozen_string_literal: true

# Связь партнера с локациями
class PartnerLocation < ApplicationRecord
  belongs_to :partner
  belongs_to :location

  validates :location_id, uniqueness: { scope: :partner_id }

  scope :primary, -> { where(primary: true) }

  after_save :ensure_single_primary

  private

  def ensure_single_primary
    return unless primary?

    partner.partner_locations.where.not(id: id).update_all(primary: false) # rubocop:disable Rails/SkipsModelValidations
  end
end
