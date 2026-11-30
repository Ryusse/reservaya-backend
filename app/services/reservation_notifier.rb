class ReservationNotifier
  REMINDER_LEAD = 1.hour
  CONFIRMATION_KIND = "confirmation"
  REMINDER_KIND = "reminder"

  class << self
    def confirm(reservation)
      return nil unless reservation.confirmed?

      notification = find_or_create!(
        reservation: reservation,
        kind: CONFIRMATION_KIND,
        title: "Reserva confirmada",
        body: confirmation_body(reservation),
        scheduled_for: nil,
        sent: true
      )
      enqueue_reminder(reservation)
      notification
    end

    def remind(reservation)
      return nil unless reservation.confirmed?
      return nil if reminder_already_created?(reservation)

      notification = find_or_create!(
        reservation: reservation,
        kind: REMINDER_KIND,
        title: "Recordatorio de reserva",
        body: reminder_body(reservation),
        scheduled_for: reminder_time(reservation),
        sent: true
      )
      NotificationMailer.reservation_reminder(reservation.user, reservation).deliver_later
      notification
    rescue StandardError => e
      Rails.logger.error("[notifiers] No se pudo enviar recordatorio reserva=#{reservation.id}: #{e.class}: #{e.message}")
      nil
    end

    def enqueue_reminder(reservation)
      at = reminder_time(reservation)
      return if at <= Time.current

      ReservationReminderJob.set(wait_until: at).perform_later(reservation.id)
    rescue StandardError => e
      Rails.logger.error("[notifiers] No se pudo encolar recordatorio reserva=#{reservation.id}: #{e.class}: #{e.message}")
      nil
    end

    def reminder_time(reservation)
      reservation_start(reservation) - REMINDER_LEAD
    end

    def confirmation_body(reservation)
      <<~BODY.strip
        Tu reserva #{code_for(reservation)} fue confirmada.
        Espacio: #{reservation.space.name}
        Fecha: #{reservation.date}
        Hora: #{reservation.start_time.strftime("%H:%M")}–#{reservation.end_time.strftime("%H:%M")}
        Cupos: #{reservation.seats_reserved}
      BODY
    end

    def reminder_body(reservation)
      <<~BODY.strip
        Recordatorio: tu reserva #{code_for(reservation)} está próxima.
        Espacio: #{reservation.space.name}
        Fecha: #{reservation.date}
        Hora: #{reservation.start_time.strftime("%H:%M")}–#{reservation.end_time.strftime("%H:%M")}
      BODY
    end

    private

    def find_or_create!(reservation:, kind:, title:, body:, scheduled_for:, sent:)
      code = code_for(reservation)
      notification = Notification.find_or_initialize_by(reservation_id: reservation.id, kind: kind)
      notification.assign_attributes(
        user_id: reservation.user_id,
        title: title,
        body: body,
        code: code,
        scheduled_for: scheduled_for,
        sent: sent
      )
      notification.save!
      notification
    end

    def reminder_already_created?(reservation)
      Notification.exists?(reservation_id: reservation.id, kind: REMINDER_KIND)
    end

    def code_for(reservation)
      Notification.code_for(reservation)
    end

    def reservation_start(reservation)
      reservation.date.in_time_zone + reservation.start_time.seconds_since_midnight
    end
  end
end
