# frozen_string_literal: true

# Асинхронный расчёт ROI коллаборации
#
# Запускается при создании или обновлении коллаборации
#
class CalculateCollaborationRoiJob < ApplicationJob
  queue_as :default

  def perform(collaboration_id)
    collaboration = Collaboration.find_by(id: collaboration_id)
    return unless collaboration

    # Рассчитываем ROI
    result = RoiCalculatorService.call(collaboration)

    # Сохраняем результат
    collaboration.update!(
      estimated_roi: result[:roi_percentage],
      roi_calculation: result
    )

    Rails.logger.info(
      "ROI calculated for collaboration #{collaboration_id}: #{result[:roi_percentage]}%"
    )
  end
end
