require "rails_helper"

RSpec.describe ReservationReminderJob, type: :job do
  let(:user) { create(:user) }
  let(:space) { create(:space, space_type: :private_space, capacity: 1, start_time: "08:00", end_time: "18:00") }

  it "creates a reminder when the reservation is still confirmed and upcoming" do
    reservation = create(:reservation, user: user, space: space, date: Date.current + 1, start_time: "15:00", end_time: "16:00")

    described_class.perform_now(reservation.id)

    expect(Notification.reminder.where(reservation: reservation)).to exist
  end

  it "does nothing when the reservation was cancelled" do
    reservation = create(:reservation, user: user, space: space, date: Date.current + 1, start_time: "15:00", end_time: "16:00", status: :cancelled)

    described_class.perform_now(reservation.id)

    expect(Notification.where(reservation: reservation)).to be_empty
  end

  it "does nothing when the reservation already started" do
    day = Date.current + 1
    reservation = nil

    travel_to(Time.zone.parse("#{day} 06:00")) do
      reservation = create(:reservation, user: user, space: space, date: day, start_time: "10:00", end_time: "11:00")
    end

    travel_to(Time.zone.parse("#{day} 11:00")) do
      described_class.perform_now(reservation.id)
    end

    expect(Notification.where(reservation: reservation, kind: :reminder)).to be_empty
  end
end

RSpec.describe SendReservationRemindersJob, type: :job do
  let(:user) { create(:user) }
  let(:space) { create(:space, space_type: :private_space, capacity: 1, start_time: "08:00", end_time: "18:00") }

  it "sends reminders for reservations starting within the lead window" do
    reservation = create(:reservation, user: user, space: space, date: Date.current + 1, start_time: "10:00", end_time: "11:00")

    travel_to(reservation.starts_at - 30.minutes) do
      described_class.perform_now
    end

    expect(Notification.reminder.where(reservation: reservation)).to exist
  end

  it "skips reservations outside the lead window" do
    reservation = create(:reservation, user: user, space: space, date: Date.current + 1, start_time: "10:00", end_time: "11:00")

    described_class.perform_now

    expect(Notification.reminder.where(reservation: reservation)).not_to exist
  end
end
