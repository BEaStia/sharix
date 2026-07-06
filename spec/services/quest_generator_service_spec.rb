# frozen_string_literal: true

require 'rails_helper'

RSpec.describe QuestGeneratorService do
  let(:partner) { create(:partner, :complete, company_name: 'WellFit Studio') }
  let!(:target_partner) { create(:partner, :complete, company_name: 'Studio Pulse') }
  let!(:networking_quest) { create(:quest, :networking, title: 'Нетворкинг-квест', difficulty: :medium) }
  let!(:unconventional_quest) { create(:quest, :unconventional, title: 'Неочевидная коллаборация', difficulty: :medium) }

  describe '.call' do
    it 'falls back to deterministic hints when LLM returns nothing' do
      allow(LlmIdeationService).to receive(:call).and_return({})

      result = described_class.call(partner, quest_type: :networking)

      expect(result[:assignment][:conversation_starters]).to be_present
      expect(result[:assignment][:llm_assisted]).to be(false)
    end

    it 'uses LLM conversation starters when available' do
      allow(LlmIdeationService).to receive(:call).and_return(
        conversation_starters: ['Проверим гипотезу через короткий созвон.'],
        moderator_hints: ['Держите фокус на одном результате']
      )

      result = described_class.call(partner, quest_type: :networking)

      expect(result[:assignment][:conversation_starters]).to eq(['Проверим гипотезу через короткий созвон.'])
      expect(result[:assignment][:llm_assisted]).to be(true)
    end

    it 'uses LLM hypotheses when available' do
      allow(LlmIdeationService).to receive(:call).and_return(
        hypotheses_template: [{ title: 'Проверка канала', hint: 'Запустите совместный лендинг' }],
        collaboration_hint: 'Сделайте короткий пилот на неделю.'
      )

      result = described_class.call(partner, quest_type: :unconventional)

      expect(result[:assignment][:hypotheses_template]).to eq([{ title: 'Проверка канала', hint: 'Запустите совместный лендинг' }])
      expect(result[:assignment][:instructions]).to include('Сделайте короткий пилот на неделю.')
      expect(result[:assignment][:llm_assisted]).to be(true)
    end
  end
end
