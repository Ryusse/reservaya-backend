class ReservationReminderJob < ApplicationJob
  queue_as :default

  def perform(reservation_id)
    reservation = Reservation.find_by(id: reservation_id)
    return unless reservation
    return unless reservation.confirmed?
    return if reservation.starts_at <= Time.current

    ReservationNotifier.remind(reservation)
  end
end
