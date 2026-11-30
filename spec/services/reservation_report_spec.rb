require "rails_helper"

RSpec.describe ReservationReport do
  let(:space) { create(:space, space_type: :private_space, capacity: 1, start_time: "08:00", end_time: "18:00") }
  let(:user) { create(:user) }
  let(:day) { Date.current + 1 }
  let(:from) { day }
  let(:to) { day }

  def build_report(**overrides)
    described_class.new(from: from, to: to, **overrides)
  end

  describe "period validation" do
    it "raises when from is after to" do
      expect {
        described_class.new(from: day + 1, to: day)
      }.to raise_error(described_class::InvalidPeriod, "La fecha inicial no puede ser posterior a la final")
    end

    it "raises when the period exceeds 92 days" do
      expect {
        described_class.new(from: Date.new(2026, 1, 1), to: Date.new(2026, 6, 1))
      }.to raise_error(described_class::InvalidPeriod, "El periodo no puede superar 92 días")
    end
  end

  describe "#call" do
    it "returns zeros and an empty list when the period has no data" do
      report = build_report.call

      expect(report[:summary]).to eq(
        reservations: 0,
        confirmed: 0,
        cancelled: 0,
        cancellation_rate: 0.0,
        occupancy_rate: 0.0
      )
      expect(report[:reservations]).to eq([])
      expect(report[:days]).to eq(1)
    end

    it "counts confirmed and cancelled reservations only inside the period" do
      create(:reservation, space: space, user: user, date: day, start_time: "09:00", end_time: "10:00")
      create(:reservation, space: space, user: create(:user), date: day, start_time: "11:00", end_time: "12:00", status: :cancelled)
      create(:reservation, space: space, user: create(:user), date: day + 1, start_time: "09:00", end_time: "10:00")
      create(:reservation, space: space, user: create(:user), date: day + 3, start_time: "09:00", end_time: "10:00")

      report = described_class.new(from: day, to: day + 1).call

      expect(report[:summary][:confirmed]).to eq(2)
      expect(report[:summary][:cancelled]).to eq(1)
      expect(report[:summary][:reservations]).to eq(3)
      expect(report[:summary][:cancellation_rate]).to eq(0.3333)
      expect(report[:reservations].size).to eq(3)
      expect(report[:reservations].map { |row| row[:date] }).to eq([ day, day, day + 1 ])
    end

    it "orders the list chronologically with reservation status" do
      later = create(:reservation, space: space, user: user, date: day, start_time: "11:00", end_time: "12:00")
      earlier = create(:reservation, space: space, user: create(:user), date: day, start_time: "09:00", end_time: "10:00", status: :cancelled)

      rows = build_report.call[:reservations]

      expect(rows.map { |row| row[:id] }).to eq([ earlier.id, later.id ])
      expect(rows.first[:status]).to eq("cancelled")
      expect(rows.last[:status]).to eq("confirmed")
      expect(rows.first[:space][:name]).to eq(space.name)
    end

    it "filters by space when space is given" do
      other = create(:space, name: "Otra", space_type: :private_space, capacity: 1, start_time: "08:00", end_time: "18:00")
      create(:reservation, space: space, user: user, date: day, start_time: "09:00", end_time: "10:00")
      create(:reservation, space: other, user: create(:user), date: day, start_time: "09:00", end_time: "10:00")

      report = build_report(space: space).call

      expect(report[:summary][:reservations]).to eq(1)
      expect(report[:reservations].map { |row| row[:space][:id] }).to eq([ space.id ])
    end

    it "includes the occupancy rate for the period" do
      create(:reservation, space: space, user: user, date: day, start_time: "09:00", end_time: "10:00")

      report = build_report.call

      expect(report[:summary][:occupancy_rate]).to be_between(0.0, 1.0)
      expect(report[:summary][:occupancy_rate]).to be_positive
    end
  end
end
