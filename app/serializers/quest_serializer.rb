# frozen_string_literal: true

class QuestSerializer < BaseSerializer
  protected

  def serialize(quest)
    {
      id: quest.id,
      title: quest.title,
      description: quest.description,
      instructions: quest.instructions,
      quest_type: quest.quest_type,
      difficulty: quest.difficulty,
      time_limit_minutes: quest.time_limit_minutes,
      reward_chips: quest.reward_chips,
      active: quest.active,
      target_niche: quest.target_niche&.name
    }
  end
end
