class SendReservationRemindersJob < ApplicationJob
  queue_as :default

  def perform
    now = Time.current
    window_end = now + ReservationNotifier::REMINDER_LEAD

    Reservation.confirmed.includes(:user, :space).find_each do |reservation|
      starts_at = reservation.starts_at
      next if starts_at <= now
      next if starts_at > window_end

      ReservationNotifier.remind(reservation)
    end
  end
end
