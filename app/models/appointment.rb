class Appointment < ApplicationRecord
  belongs_to :user
  belongs_to :professional

  validates :starts_at, presence: true
  validates :ends_at, presence: true
  validates :user_id, presence: true
  validates :professional_id, presence: true

  validate :starts_at_cannot_be_in_the_past, on: :create
  validate :ends_at_cannot_be_before_starts_at, on: :create
  validate :valid_professional_block_slot
  validate :valid_user_block_slot

  enum :status, {
    scheduled: 0,
    cancelled: 1
  }, default: :scheduled

  private

  def starts_at_cannot_be_in_the_past
    if starts_at.present? && starts_at < Time.current
      errors.add(:starts_at, "can't be in the past")
    end
  end

  def ends_at_cannot_be_before_starts_at
    if ends_at.present? && starts_at.present? && ends_at <= starts_at
      errors.add(:ends_at, "can't be before start time")
    end
  end

  def valid_professional_block_slot
    overlapping_appointments = Appointment.where(professional_id: professional_id)
                                          .where.not(id: id)
                                          .where(status: "scheduled")
                                          .where("starts_at < ? AND ends_at > ?", ends_at, starts_at)
    if overlapping_appointments.exists?
      errors.add(:base, "The professional is not available during this time slot")
    end
  end

  def valid_user_block_slot
    overlapping_appointments = Appointment.where(user_id: user_id)
                                          .where.not(id: id)
                                          .where(status: "scheduled")
                                          .where("starts_at < ? AND ends_at > ?", ends_at, starts_at)
    if overlapping_appointments.exists?
      errors.add(:base, "The user is not available during this time slot")
    end
  end
end
