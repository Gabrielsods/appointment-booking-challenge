class Appointment < ApplicationRecord
  belongs_to :user
  belongs_to :professional

  validates :start_at, presence: true
  validates :end_at, presence: true
  validates :user_id, presence: true
  validates :professional_id, presence: true

  validate :start_at_cannot_be_in_the_past, on: :create
  validate :end_at_cannot_be_before_start_at, on: :create
  validates :status, inclusion: { in: %w[scheduled canceled] }

  private

  def start_at_cannot_be_in_the_past
    if start_at.present? && start_at < Time.current
      errors.add(:start_at, "can't be in the past")
    end
  end

  def end_at_cannot_be_before_start_at
    if end_at.present? && start_at.present? && end_at < start_at
      errors.add(:end_at, "can't be before start time")
    end
  end
end
