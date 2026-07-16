# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Web game assistant' do
  let(:moderator) { create(:partner, :complete, company_name: 'Moderator Studio') }
  let(:joiner) { create(:partner, :complete, company_name: 'Guest Studio') }
  let!(:session) do
    game_session = create(:game_session, moderator: moderator)
    game_session.add_participant(moderator)
    game_session.add_participant(joiner)
    game_session
  end

  it 'returns an optional LLM hint for a room participant' do
    moderator.update!(llm_consent_at: Time.current)
    allow(LlmIdeationService).to receive(:call).and_return(
      collaboration_hint: 'Запустите недельный пилот и измерьте число заявок.'
    )

    post "/game/#{session.id}/assistant_hint", params: { partner_id: moderator.id }, as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to include(
      'llm_assisted' => true,
      'source' => 'llm',
      'fallback_reason' => nil,
      'hint' => 'Запустите недельный пилот и измерьте число заявок.'
    )
  end

  it 'keeps a deterministic hint when the provider is unavailable' do
    allow(LlmIdeationService).to receive(:call).and_return({})

    post "/game/#{session.id}/assistant_hint", params: { partner_id: moderator.id }, as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body['llm_assisted']).to be(false)
    expect(response.parsed_body['source']).to eq('fallback')
    expect(response.parsed_body['fallback_reason']).to eq('llm_consent_missing')
    expect(response.parsed_body['hint']).to include('пилот')
  end

  it 'rejects a partner who is not in the room' do
    outsider = create(:partner, :complete)

    post "/game/#{session.id}/assistant_hint", params: { partner_id: outsider.id }, as: :json

    expect(response).to have_http_status(:forbidden)
  end
end
