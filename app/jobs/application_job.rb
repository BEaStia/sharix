# frozen_string_literal: true

class ApplicationJob < ActiveJob::Base
  # Автоматический retry при ошибках
  retry_on StandardError, wait: :polynomially_longer, attempts: 3

  # Логирование
  around_perform do |job, block|
    Rails.logger.info("[JOB START] #{job.class.name} with args: #{job.arguments.inspect}")
    start_time = Time.current

    block.call

    duration = Time.current - start_time
    Rails.logger.info("[JOB END] #{job.class.name} completed in #{duration.round(2)}s")
  rescue StandardError => e
    Rails.logger.error("[JOB ERROR] #{job.class.name}: #{e.message}")
    raise
  end
end
