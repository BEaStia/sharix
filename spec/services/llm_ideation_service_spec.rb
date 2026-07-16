# frozen_string_literal: true

require 'rails_helper'

RSpec.describe LlmIdeationService do
  let(:partner) { create(:partner, :complete, company_name: 'WellFit Studio') }
  let(:card) { create(:card, niche: partner.niches.first) }
  let(:quest) { create(:quest, :unconventional, title: 'Идея коллаборации') }
  let(:target_partner) { create(:partner, :complete, company_name: 'Studio Pulse') }
  let(:provider) { instance_double('Llm::Provider', enabled?: true) }

  let(:valid_output) do
    {
      collaboration_hint: 'Сделайте тестовую совместную акцию на 7 дней.',
      conversation_starters: ['Какой быстрый пилот вам интересен?', 'Как измерим результат?'],
      hypotheses_template: [
        { title: 'Пилот', hint: 'Запустите общий спецпроект' },
        { title: 'Аудитория', hint: 'Обменяйтесь полезным контентом' },
        { title: 'Метрика', hint: 'Сравните число заявок' }
      ],
      moderator_hints: ['Попросите назвать измеримый результат'],
      match_explanation: 'Ниши дополняют друг друга'
    }
  end

  describe '.call' do
    it 'returns empty payload without explicit partner consent' do
      allow(provider).to receive(:generate)

      result = described_class.call(
        partner,
        quest_type: :unconventional,
        quest: quest,
        card: card,
        target_partner: target_partner,
        provider: provider
      )

      expect(result).to eq({})
      expect(provider).not_to have_received(:generate)
    end

    it 'accepts schema-valid suggestions and applies a bounded token budget' do
      partner.update!(llm_consent_at: Time.current)
      allow(provider).to receive(:generate).and_return(valid_output)

      result = described_class.call(partner, quest_type: :unconventional, quest: quest, card: card, provider: provider)

      expect(result[:collaboration_hint]).to eq('Сделайте тестовую совместную акцию на 7 дней.')
      expect(provider).to have_received(:generate).with(hash_including(max_tokens: 1200))
    end

    it 'does not send direct identifiers or free-form company descriptions' do
      partner.update!(
        llm_consent_at: Time.current,
        contact_email: 'private@example.test',
        telegram_username: 'private_handle',
        description: 'PRIVATE_DESCRIPTION_MARKER'
      )
      allow(provider).to receive(:generate).and_return(valid_output)

      described_class.call(partner, quest_type: :unconventional, quest: quest, target_partner: target_partner, provider: provider)

      expect(provider).to have_received(:generate) do |payload|
        prompt = payload.fetch(:user_prompt)
        expect(prompt).not_to include('WellFit Studio', 'Studio Pulse', 'private@example.test', 'private_handle', 'PRIVATE_DESCRIPTION_MARKER')
        expect(prompt).to include('Тип квеста', 'Ниша', 'Гео')
        expect(prompt).to include('готовая идея коллаборации', 'название концепции', 'формат пилота', 'измеримая метрика')
      end
    end

    it 'rejects output that does not match the schema' do
      partner.update!(llm_consent_at: Time.current)
      allow(provider).to receive(:generate).and_return(valid_output.merge(conversation_starters: ['Только один вопрос']))

      result = described_class.call(partner, quest_type: :unconventional, quest: quest, provider: provider)

      expect(result).to eq({})
    end

    it 'logs provider diagnostics without exposing prompts or secrets' do
      partner.update!(llm_consent_at: Time.current)
      error = Llm::OpenAiCompatibleProvider::ProviderError.new(
        'LLM response has no content',
        response_status: 200,
        response_body: { type: 'json', error: 'model unavailable' }
      )
      allow(provider).to receive(:generate).and_raise(error)
      allow(Rails.logger).to receive(:warn)

      result = described_class.call(partner, quest_type: :unconventional, quest: quest, provider: provider)

      expect(result).to eq({})
      expect(Rails.logger).to have_received(:warn) do |payload|
        data = JSON.parse(payload)
        expect(data).to include(
          'event' => 'llm.ideation.provider_error',
          'error_class' => 'Llm::OpenAiCompatibleProvider::ProviderError',
          'error_message' => 'LLM response has no content'
        )
        expect(data.dig('diagnostics', 'response_body', 'error')).to eq('model unavailable')
        expect(payload).not_to include('system', 'user', 'test-key')
      end
    end

    it 'stops calling the provider after the daily request budget is exhausted' do
      partner.update!(llm_consent_at: Time.current)
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('SHARIX_LLM_DAILY_REQUEST_LIMIT', 20).and_return('1')
      allow(provider).to receive(:generate).and_return(valid_output)

      first = described_class.call(partner, quest_type: :unconventional, quest: quest, provider: provider)
      second = described_class.call(partner, quest_type: :unconventional, quest: quest, provider: provider)

      expect(first).to be_present
      expect(second).to eq({})
      expect(provider).to have_received(:generate).once
      expect(LlmUsageEvent.where(partner: partner).pluck(:status)).to contain_exactly('success')
    end
  end
end
