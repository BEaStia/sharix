# frozen_string_literal: true

# Базовый сериализатор с поддержкой Oj
#
# Пример использования:
#   PartnerSerializer.new(partner).as_json
#   PartnerSerializer.new(partner, include_services: true).as_json
#   PartnerSerializer.render(partners) # для коллекций
#
class BaseSerializer
  attr_reader :object, :options

  def initialize(object, options = {})
    @object = object
    @options = options
  end

  def as_json
    serialize(object)
  end

  def to_json(*_args)
    Oj.dump(as_json, mode: :compat)
  end

  # Сериализация коллекции
  def self.render(collection, options = {})
    collection.map { |item| new(item, options).as_json }
  end

  # Сериализация одного объекта
  def self.one(object, options = {})
    new(object, options).as_json
  end

  protected

  def serialize(_object)
    raise NotImplementedError, 'Subclasses must implement #serialize'
  end

  # Хелпер для опциональных полей
  def include?(key)
    options[key] == true
  end

  # Форматирование денег
  def money(amount)
    return nil unless amount

    amount.to_i
  end

  # Форматирование даты
  def date(value)
    return nil unless value

    value.iso8601
  end

  # Форматирование процентов
  def percentage(value, precision: 1)
    return nil unless value

    value.round(precision)
  end
end
