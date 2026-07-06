# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'test database isolation' do
  it 'never reuses the development database from DATABASE_URL' do
    expect(ActiveRecord::Base.connection_db_config.database).to eq('collab_test')
  end
end
