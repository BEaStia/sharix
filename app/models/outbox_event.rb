# frozen_string_literal: true

# Durable record for external side effects that need retry and diagnostics.
class OutboxEvent < ApplicationRecord
  STATUSES = %w[pending processing delivered failed].freeze

  validates :event_type, :aggregate_type, :aggregate_id, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :attempts_count, numericality: { greater_than_or_equal_to: 0 }

  scope :available, -> { where(status: %w[pending failed]).where(available_at: ..Time.current) }

  def mark_processing!
    update!(status: 'processing', attempts_count: attempts_count + 1, last_error: nil)
  end

  def mark_delivered!
    update!(status: 'delivered', delivered_at: Time.current, last_error: nil)
  end

  def mark_failed!(error)
    update!(status: 'failed', last_error: error.message.presence || error.class.name)
  end
end
