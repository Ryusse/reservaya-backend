require "rails_helper"

RSpec.describe "Reports", type: :request do
  let(:user) { create(:user) }
  let(:admin) { create(:user, :admin) }
  let(:space) { create(:space, space_type: :private_space, capacity: 1, start_time: "08:00", end_time: "18:00") }
  let(:day) { (Date.current + 1).to_s }

  def auth_headers(account)
    { "Authorization" => "Bearer #{JsonWebToken.encode(user_id: account.id)}" }
  end

  def json_headers(account)
    auth_headers(account).merge("Accept" => "application/json")
  end

  describe "GET /reportes" do
    before do
      create(:reservation, space: space, user: user, date: Date.current + 1, start_time: "09:00", end_time: "10:00")
      create(:reservation, space: space, user: user, date: Date.current + 1, start_time: "10:00", end_time: "11:00", status: :cancelled)
    end

    it "counts confirmed and cancelled reservations only inside the period" do
      create(:reservation, space: space, user: create(:user), date: Date.current + 3, start_time: "09:00", end_time: "10:00")

      get "/reportes", params: { from: day, to: (Date.current + 2).to_s }, headers: json_headers(admin)

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["summary"]).to include("reservations", "confirmed", "cancelled", "cancellation_rate", "occupancy_rate")
      expect(body["summary"]["confirmed"]).to eq(1)
      expect(body["summary"]["cancelled"]).to eq(1)
      expect(body["summary"]["reservations"]).to eq(2)
      expect(body["reservations"].size).to eq(2)
    end

    it "orders the list chronologically" do
      get "/reportes", params: { from: day, to: day }, headers: json_headers(admin)

      times = JSON.parse(response.body)["reservations"].map { |row| row["start_time"] }
      expect(times).to eq(times.sort)
    end

    it "defaults to the current month when no period is given" do
      get "/reportes", headers: json_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["from"]).to eq(Date.current.beginning_of_month.to_s)
    end

    it "returns zeros for a period without data" do
      empty_day = (Date.current + 20).to_s
      get "/reportes", params: { from: empty_day, to: empty_day }, headers: json_headers(admin)

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["summary"]["reservations"]).to eq(0)
      expect(body["summary"]["cancellation_rate"]).to eq(0.0)
      expect(body["reservations"]).to eq([])
    end

    it "filters by space" do
      other = create(:space, name: "Otra", space_type: :private_space, capacity: 1, start_time: "08:00", end_time: "18:00")
      create(:reservation, space: other, user: create(:user), date: Date.current + 1, start_time: "12:00", end_time: "13:00")

      get "/reportes", params: { from: day, to: day, space_id: space.id }, headers: json_headers(admin)

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["reservations"].size).to eq(2)
      expect(body["reservations"].map { |row| row["space"]["id"] }.uniq).to eq([ space.id ])
    end

    it "responds 403 for regular users" do
      get "/reportes", params: { from: day, to: day }, headers: json_headers(user)

      expect(response).to have_http_status(:forbidden)
    end

    it "responds 401 without a session" do
      get "/reportes", params: { from: day, to: day }, headers: { "Accept" => "application/json" }

      expect(response).to have_http_status(:unauthorized)
    end

    it "responds 422 when the start date is after the end date" do
      get "/reportes", params: { from: day, to: (Date.current - 1).to_s }, headers: json_headers(admin)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)["error"]).to eq("La fecha inicial no puede ser posterior a la final")
    end

    it "responds 422 when the period is longer than 92 days" do
      get "/reportes", params: { from: "2026-01-01", to: "2026-06-01" }, headers: json_headers(admin)

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "responds 422 when a date is malformed" do
      get "/reportes", params: { from: "no-es-fecha", to: day }, headers: json_headers(admin)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)["error"]).to eq("Fecha inválida. Usa el formato AAAA-MM-DD")
    end

    it "responds 404 when the requested space does not exist" do
      get "/reportes", params: { from: day, to: day, space_id: 0 }, headers: json_headers(admin)

      expect(response).to have_http_status(:not_found)
    end
  end
end
