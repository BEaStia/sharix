# frozen_string_literal: true

require 'spec_helper'
require_relative '../../config/environment'

RSpec.describe 'ActiveAdmin controller stack' do
  it 'uses the browser controller stack for Devise screens' do
    expect(ActiveAdmin::Devise::SessionsController).to be < ApplicationController
  end

  it 'provides layout support for ActiveAdmin Devise screens' do
    expect(ActiveAdmin::Devise::SessionsController).to respond_to(:layout)
  end

  it 'keeps application API controllers on ActionController::API' do
    expect(Api::V1::BaseController).to be < ActionController::API
  end

  it 'does not add the browser controller stack to the public API' do
    expect(Api::V1::BaseController).not_to be < ActionController::Base
  end
end
