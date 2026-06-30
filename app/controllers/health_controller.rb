# frozen_string_literal: true

class HealthController < ApplicationController
  skip_before_action :authenticate_partner!, raise: false

  def show
    render json: {
      status: 'ok',
      timestamp: Time.current,
      version: '1.0.0',
      database: database_status
    }
  end

  private

  def database_status
    ActiveRecord::Base.connection.active? ? 'connected' : 'disconnected'
  rescue StandardError
    'error'
  end
end
