# frozen_string_literal: true

# Обработка раунда игры
#
# Вызывается после голосования, подсчитывает результаты
#
class ProcessGameRoundJob < ApplicationJob
  queue_as :default

  def perform(game_session_id)
    game_session = GameSession.find_by(id: game_session_id)
    return unless game_session&.status_voting?

    ActiveRecord::Base.transaction do
      # Подсчитываем голоса за текущий раунд
      process_votes(game_session)

      # Переходим к следующему раунду или завершаем игру
      if game_session.current_round >= game_session.max_rounds
        finish_game(game_session)
      else
        start_next_round(game_session)
      end
    end
  end

  private

  def process_votes(game_session)
    round = game_session.current_round

    # Получаем коллаборации текущего раунда
    collaborations = game_session.collaborations.where(round: round)

    collaborations.each do |collab|
      votes_count = collab.votes.where(round: round).count

      # Начисляем фишки за голоса
      if votes_count.positive?
        participant = game_session.game_participants.find_by(partner_id: collab.initiator_id)
        participant&.add_chips!(votes_count)
      end
    end

    # Определяем лучшую коллаборацию раунда
    best_collab = collaborations.max_by(&:votes_count)
    if best_collab
      Rails.logger.info("Round #{round} winner: #{best_collab.title} with #{best_collab.votes_count} votes")
    end
  end

  def start_next_round(game_session)
    game_session.increment!(:current_round)
    game_session.activate! # Возвращаем в активное состояние

    # Уведомляем участников
    game_session.game_participants.each do |participant|
      SendTelegramNotificationJob.perform_later(
        participant.partner_id,
        :game_starting,
        join_code: game_session.join_code,
        participants: game_session.game_participants.count
      )
    end
  end

  def finish_game(game_session)
    game_session.finish!

    # Подсчитываем итоговые результаты
    results = game_session.game_participants
                          .order(chips: :desc)
                          .each_with_index
                          .map { |p, i| { participant: p, place: i + 1 } }

    # Начисляем фишки на основной счёт партнёров
    results.each do |result|
      participant = result[:participant]
      partner = participant.partner

      # Переносим фишки из игры
      partner.add_chips!(participant.chips)

      # Уведомляем
      SendTelegramNotificationJob.perform_later(
        partner.id,
        :game_finished,
        chips: participant.chips,
        place: result[:place]
      )
    end

    Rails.logger.info("Game #{game_session.id} finished. Winner: #{results.first[:participant].partner.company_name}")
  end
end
