# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Web::Home', type: :request do
  it 'renders the Inertia home page' do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(inertia).to be_inertia_response
    expect(inertia).to render_component('web/home/index')
    expect(inertia.props['stats']).to be_an(Array)
    expect(inertia.props['hero_partner']).to be_a(Hash)
    expect(inertia.props['partner_cards']).to be_an(Array)
    expect(inertia.props['game_cards']).to be_an(Array)
  end
end
