class User < ApplicationRecord
  has_many :appointments, dependent: :destroy
  has_many :professionals, through: :appointments

  validates :name, presence: true
  validates :email, presence: true, uniqueness: true
end
