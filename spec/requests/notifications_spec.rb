require "rails_helper"

RSpec.describe "Notifications", type: :request do
  let(:user) { create(:user) }
  let(:other) { create(:user) }
  let(:space) { create(:space, space_type: :private_space, capacity: 1, start_time: "08:00", end_time: "18:00") }

  def json_headers(account)
    {
      "Authorization" => "Bearer #{JsonWebToken.encode(user_id: account.id)}",
      "Accept" => "application/json"
    }
  end

  def create_notification(account, reservation, kind: :confirmation)
    Notification.create!(
      user: account,
      reservation: reservation,
      kind: kind,
      title: kind == :confirmation ? "Reserva confirmada" : "Recordatorio de reserva",
      body: "Espacio: #{space.name}\nFecha: #{reservation.date}",
      code: Notification.code_for(reservation),
      sent: true
    )
  end

  describe "GET /notifications" do
    it "returns only the current user's notifications" do
      mine = create_notification(user, create(:reservation, user: user, space: space, date: Date.current + 1, start_time: "10:00", end_time: "11:00"))
      other_space = create(:space, name: "Otra", space_type: :private_space, capacity: 1, start_time: "08:00", end_time: "18:00")
      create_notification(other, create(:reservation, user: other, space: other_space, date: Date.current + 1, start_time: "10:00", end_time: "11:00"))

      get "/notifications", headers: json_headers(user)

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body.map { |row| row["id"] }).to eq([ mine.id ])
      expect(body.first["code"]).to eq(mine.code)
      expect(body.first["reservation"]["space"]["name"]).to eq(space.name)
    end

    it "responds 401 without a session" do
      get "/notifications", headers: { "Accept" => "application/json" }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "PATCH /notifications/:id/read" do
    it "marks the notification as read" do
      notification = create_notification(user, create(:reservation, user: user, space: space, date: Date.current + 1, start_time: "12:00", end_time: "13:00"))

      patch "/notifications/#{notification.id}/read", headers: json_headers(user)

      expect(response).to have_http_status(:ok)
      expect(notification.reload.read_at).to be_present
      expect(JSON.parse(response.body)["read_at"]).to be_present
    end

    it "responds 404 for another user's notification" do
      other_space = create(:space, name: "Otra 2", space_type: :private_space, capacity: 1, start_time: "08:00", end_time: "18:00")
      notification = create_notification(other, create(:reservation, user: other, space: other_space, date: Date.current + 1, start_time: "10:00", end_time: "11:00"))

      patch "/notifications/#{notification.id}/read", headers: json_headers(user)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /reservations" do
    it "creates a confirmation notification when the reservation succeeds" do
      post "/reservations",
           params: { reservation: { space_id: space.id, date: Date.current + 1, start_time: "10:00", end_time: "11:00", seats_reserved: 1 } },
           headers: json_headers(user).merge("Content-Type" => "application/json"),
           as: :json

      expect(response).to have_http_status(:created)
      expect(Notification.confirmation.where(user: user)).to exist
      notification = Notification.confirmation.for_user(user).last
      expect(notification.body).to include(space.name)
      expect(notification.code).to match(/\ARES-\d{6}\z/)
    end

    it "does not create a confirmation when validation fails" do
      post "/reservations",
           params: { reservation: { space_id: space.id, date: Date.current, start_time: "10:00", end_time: "09:00", seats_reserved: 1 } },
           headers: json_headers(user).merge("Content-Type" => "application/json"),
           as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(Notification.confirmation.where(user: user)).to be_empty
    end
  end
end
