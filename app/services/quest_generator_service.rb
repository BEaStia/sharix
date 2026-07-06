# frozen_string_literal: true

# Сервис генерации квестов для партнеров
#
# Типы квестов:
# 1. collaboration - придумать коллаборацию с партнером из карточки (смежная ниша)
#    → после выполнения: контакты реальных партнеров из ниши карточки
#
# 2. networking - написать потенциальному партнеру и обсудить коллаборацию
#    → награда после подтверждения контакта
#
# 3. unconventional - неочевидная коллаборация с компанией из другой сферы
#    → описать 3 гипотезы синергии
#    → после выполнения: контакты реальных партнеров из ниши карточки
#
class QuestGeneratorService < ApplicationService
  def initialize(partner, options = {})
    @partner = partner
    @quest_type = options[:quest_type]&.to_sym
    @difficulty = options[:difficulty]&.to_sym || :medium
  end

  def call
    quest_type = @quest_type || select_quest_type
    quest = find_or_create_quest(quest_type)

    return { error: 'Нет доступных квестов' } unless quest

    partner_quest = assign_quest(quest, quest_type)

    {
      partner_quest: partner_quest,
      quest: quest,
      assignment: build_assignment_details(partner_quest, quest_type)
    }
  end

  private

  def select_quest_type
    weights = {
      collaboration: 50,
      networking: 30,
      unconventional: 20
    }

    total = weights.values.sum
    random = rand(total)
    cumulative = 0

    weights.each do |type, weight|
      cumulative += weight
      return type if random < cumulative
    end

    :collaboration
  end

  def find_or_create_quest(quest_type)
    Quest.active.by_type(quest_type).by_difficulty(@difficulty).sample ||
      Quest.active.by_type(quest_type).sample
  end

  def assign_quest(quest, quest_type)
    options = build_assignment_options(quest_type)
    quest.assign_to(@partner, options)
  end

  def build_assignment_options(quest_type)
    case quest_type
    when :collaboration
      { assigned_card: find_collaboration_card }
    when :networking
      { assigned_partner: find_networking_partner }
    when :unconventional
      { assigned_card: find_unconventional_card }
    end
  end

  # Карточка для коллаборации (смежная/рандомная ниша)
  def find_collaboration_card
    partner_niche_ids = @partner.niches.pluck(:id)
    parent_ids = @partner.niches.pluck(:parent_id).compact

    # Карточки из смежных ниш (общий родитель)
    sibling_niche_ids = Niche.where(parent_id: parent_ids)
                             .where.not(id: partner_niche_ids)
                             .pluck(:id)

    card = Card.regular.where(niche_id: sibling_niche_ids).sample

    # Если нет смежных, берем случайную подходящую по уровню
    card || Card.regular.by_level(@partner.level).sample || Card.regular.sample
  end

  # Партнер для нетворкинга
  def find_networking_partner
    candidates = Partner.verified
                        .active
                        .where.not(id: @partner.id)

    # Предпочитаем партнеров со схожим уровнем
    same_level = candidates.by_level(@partner.level)
    return same_level.sample if same_level.exists?

    # Или со схожей географией
    partner_location_ids = @partner.locations.pluck(:id)
    same_geo = candidates.in_locations(partner_location_ids)
    return same_geo.sample if same_geo.exists?

    candidates.sample
  end

  # Карточка для неочевидной коллаборации (совсем другая сфера)
  def find_unconventional_card
    partner_niche_ids = @partner.niches.pluck(:id)
    parent_ids = @partner.niches.pluck(:parent_id).compact

    # Исключаем свои ниши и смежные
    sibling_niche_ids = Niche.where(parent_id: parent_ids).pluck(:id)
    excluded_ids = partner_niche_ids + sibling_niche_ids

    # Карточки из совершенно других ниш
    Card.regular.where.not(niche_id: excluded_ids).sample || Card.regular.sample
  end

  def build_assignment_details(partner_quest, quest_type)
    assistant = llm_ideation(partner_quest, quest_type)
    base = {
      type: quest_type,
      time_limit_minutes: partner_quest.quest.time_limit_minutes,
      reward_chips: partner_quest.quest.reward_chips,
      expires_at: partner_quest.expires_at,
      llm_assisted: assistant.present?
    }

    case quest_type
    when :collaboration
      base.merge(
        card: card_details(partner_quest.assigned_card),
        instructions: [partner_quest.quest.instructions,
                       assistant[:collaboration_hint]].compact_blank.join("\n\n").presence ||
          'Придумайте коллаборацию с партнером из карточки. ' \
          'После выполнения вы получите контакты реальных партнеров из этой ниши.',
        reward_type: 'contacts',
        reward_description: 'Контакты до 3 реальных партнеров из ниши карточки',
        moderator_hints: assistant[:moderator_hints]
      )
    when :networking
      base.merge(
        partner: partner_details(partner_quest.assigned_partner),
        instructions: [partner_quest.quest.instructions,
                       assistant[:collaboration_hint]].compact_blank.join("\n\n").presence ||
          'Напишите этому партнеру и обсудите возможную коллаборацию. ' \
          'Награда начисляется после подтверждения контакта.',
        reward_type: 'chips',
        reward_description: "#{partner_quest.quest.reward_chips} фишек",
        conversation_starters: assistant[:conversation_starters].presence || generate_conversation_starters(partner_quest),
        moderator_hints: assistant[:moderator_hints]
      )
    when :unconventional
      base.merge(
        card: card_details(partner_quest.assigned_card),
        instructions: [partner_quest.quest.instructions,
                       assistant[:collaboration_hint]].compact_blank.join("\n\n").presence ||
          'Придумайте коллаборацию с компанией из совершенно другой сферы. ' \
          'Опишите 3 гипотезы синергии. Награда увеличена за креативность!',
        reward_type: 'contacts',
        reward_description: 'Контакты до 3 реальных партнеров + бонусные фишки за креативность',
        hypotheses_required: 3,
        hypotheses_template: assistant[:hypotheses_template].presence || default_hypotheses_template,
        moderator_hints: assistant[:moderator_hints]
      )
    end
  end

  def default_hypotheses_template
    [
      { title: 'Совместный продукт', hint: 'Какой продукт/услугу вы могли бы создать вместе?' },
      { title: 'Обмен аудиторией', hint: 'Как привлечь клиентов друг друга?' },
      { title: 'Совместный контент', hint: 'Какой контент создать вместе для продвижения?' }
    ]
  end

  def card_details(card)
    return nil unless card

    {
      id: card.id,
      name: card.name,
      description: card.description,
      level: card.level,
      niche: card.niche&.name,
      collaboration_hint: card.collaboration_hint,
      partner_example: card.partner_example
    }
  end

  def partner_details(partner)
    return nil unless partner

    {
      id: partner.id,
      company_name: partner.company_name,
      niches: partner.niches.pluck(:name),
      level: partner.level,
      telegram_username: partner.telegram_username
    }
  end

  # Генерация вопросов для начала общения (нетворкинг)
  def generate_conversation_starters(partner_quest)
    target = partner_quest.assigned_partner
    return [] unless target

    starters = [
      "Привет! Я #{@partner.company_name}, мы занимаемся #{@partner.primary_niche&.name || 'бизнесом'}. Давно искал партнера из вашей сферы!",
      "Здравствуйте! Увидел вас на платформе Коллабикс. Интересно обсудить возможное сотрудничество."
    ]

    # Добавляем персонализированный стартер если есть общая ниша
    partner_niches = @partner.niches.pluck(:name)
    target_niches = target.niches.pluck(:name)
    common = partner_niches & target_niches

    if common.any?
      starters << "Мы оба работаем в #{common.first} — давайте обсудим, как усилить друг друга?"
    end

    starters
  end

  def llm_ideation(partner_quest, quest_type)
    LlmIdeationService.call(
      @partner,
      quest_type: quest_type,
      quest: partner_quest.quest,
      card: partner_quest.assigned_card,
      target_partner: partner_quest.assigned_partner
    )
  end
end
