# frozen_string_literal: true

# Browser controller base used by ActiveAdmin and Devise.
class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception
end
