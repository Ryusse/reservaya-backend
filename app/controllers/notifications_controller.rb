class NotificationsController < ApplicationController
  before_action :require_login

  def index
    @notifications = Notification
                     .for_user(current_user)
                     .includes(reservation: :space)
                     .order(created_at: :desc, id: :desc)
                     .limit(100)
    render :index, status: :ok
  end

  def mark_read
    @notification = current_user.notifications.find_by(id: params[:id])
    return render json: { error: "La notificación no existe" }, status: :not_found unless @notification

    @notification.mark_as_read!
    render :show, status: :ok
  end
end
