# frozen_string_literal: true

# Базовый класс для всех сервисов
class ApplicationService
  def self.call(...)
    new(...).call
  end

  def call
    raise NotImplementedError, "#{self.class} должен реализовать метод #call"
  end
end
