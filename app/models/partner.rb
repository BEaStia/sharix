# frozen_string_literal: true

# Партнер/Бизнес - основная сущность платформы
class Partner < ApplicationRecord
  include Devise::JWT::RevocationStrategies::JTIMatcher
  alias_attribute :email, :contact_email

  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :trackable,
         :jwt_authenticatable, jwt_revocation_strategy: self

  # Enums
  enum :partner_type, { owner: 0, marketing: 1, self_employed: 2 }, prefix: true
  enum :level, { local: 0, city: 1, federal: 2, global: 3 }, prefix: true

  # Associations
  has_many :partner_niches, dependent: :destroy
  has_many :niches, through: :partner_niches

  has_many :partner_locations, dependent: :destroy
  has_many :locations, through: :partner_locations

  has_many :services, dependent: :destroy
  has_many :partner_kpis, dependent: :destroy

  has_many :initiated_collaborations, class_name: 'Collaboration',
                                      foreign_key: 'initiator_id',
                                      dependent: :destroy,
                                      inverse_of: :initiator

  has_many :received_collaborations, class_name: 'Collaboration',
                                     foreign_key: 'target_id',
                                     dependent: :nullify,
                                     inverse_of: :target

  has_many :game_participants, dependent: :destroy
  has_many :game_sessions, through: :game_participants

  has_many :moderated_sessions, class_name: 'GameSession',
                                foreign_key: 'moderator_id',
                                dependent: :nullify,
                                inverse_of: :moderator

  has_many :partner_quests, dependent: :destroy
  has_many :quests, through: :partner_quests
  has_many :llm_usage_events, dependent: :destroy

  has_many :votes, class_name: 'CollaborationVote',
                   foreign_key: 'voter_id',
                   dependent: :destroy,
                   inverse_of: :voter

  # Validations
  validates :company_name, presence: true
  validates :contact_email, presence: true, uniqueness: { case_sensitive: false }
  validates :telegram_id, uniqueness: true, allow_nil: true
  validates :inn, uniqueness: true, allow_nil: true
  validates :collaboration_budget, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :rating, numericality: { in: 0..5 }

  # Scopes
  scope :verified, -> { where(verified: true) }
  scope :active, -> { where(active: true) }
  scope :by_level, ->(level) { where(level: level) }
  scope :with_budget_range, ->(min, max) { where(collaboration_budget: min..max) }

  scope :in_niches, lambda { |niche_ids|
    joins(:partner_niches).where(partner_niches: { niche_id: niche_ids }).distinct
  }

  scope :in_locations, lambda { |location_ids|
    joins(:partner_locations).where(partner_locations: { location_id: location_ids }).distinct
  }

  # Methods
  def current_kpi
    partner_kpis.order(recorded_at: :desc).first
  end

  def primary_niche
    partner_niches.find_by(primary: true)&.niche || niches.first
  end

  def primary_location
    partner_locations.find_by(primary: true)&.location || locations.first
  end

  def all_collaborations
    Collaboration.where('initiator_id = ? OR target_id = ?', id, id)
  end

  def collaboration_success_rate
    return 0.0 if total_collaborations_count.zero?

    (completed_collaborations_count.to_f / total_collaborations_count * 100).round(2)
  end

  def add_chips!(amount)
    increment!(:chips_count, amount)
  end

  def jwt_payload
    { 'partner_id' => id }
  end
end
