# == Schema Information
#
# Table name: notifications
#
#  id             :bigint           not null, primary key
#  body           :text             not null
#  code           :string           not null
#  kind           :string           not null
#  read_at        :datetime
#  scheduled_for  :datetime
#  sent           :boolean          default(FALSE), not null
#  title          :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  reservation_id :bigint           not null
#  user_id        :bigint           not null
#
# Indexes
#
#  index_notifications_on_kind_and_sent_and_scheduled_for  (kind,sent,scheduled_for)
#  index_notifications_on_reservation_id_and_kind          (reservation_id,kind) UNIQUE
#  index_notifications_on_user_id_and_read_at              (user_id,read_at)
#
# Foreign Keys
#
#  fk_rails_...  (reservation_id => reservations.id)
#  fk_rails_...  (user_id => users.id)
#
class Notification < ApplicationRecord
  belongs_to :user
  belongs_to :reservation

  enum :kind, { confirmation: "confirmation", reminder: "reminder" }

  validates :title, :body, :code, presence: true

  scope :for_user, ->(user) { where(user_id: user.id) }
  scope :unread, -> { where(read_at: nil) }
  scope :due_reminders, ->(time) { reminder.unsent.where(scheduled_for: ..time) }

  def self.code_for(reservation)
    format("RES-%06d", reservation.id)
  end

  def mark_as_read!
    update!(read_at: Time.current) if read_at.nil?
  end

  def unsent?
    !sent?
  end
end
