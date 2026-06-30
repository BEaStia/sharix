# frozen_string_literal: true

class AdminUser < ApplicationRecord
  devise :database_authenticatable,
         :recoverable, :rememberable, :validatable, :trackable

  validates :email, presence: true, uniqueness: { case_sensitive: false }
end
