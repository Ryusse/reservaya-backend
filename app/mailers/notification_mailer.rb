class NotificationMailer < ApplicationMailer
  def reservation_created(user, reservation)
    @user = user
    @reservation = reservation
    @code = Notification.code_for(reservation)
    @space_name = reservation.space.name
    mail(to: @user.email, subject: "Reserva confirmada · #{@code}")
  end

  def reservation_reminder(user, reservation)
    @user = user
    @reservation = reservation
    @code = Notification.code_for(reservation)
    @space_name = reservation.space.name
    mail(to: @user.email, subject: "Recordatorio de reserva · #{@code}")
  end
end
