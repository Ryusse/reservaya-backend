require "rails_helper"

RSpec.describe ReservationNotifier do
  let(:user) { create(:user) }
  let(:space) { create(:space, space_type: :private_space, capacity: 1, start_time: "08:00", end_time: "18:00") }
  let(:reservation) do
    create(:reservation, user: user, space: space, date: Date.current + 1, start_time: "10:00", end_time: "11:00")
  end

  describe ".confirm" do
    it "creates a confirmation notification with space, date, time and code" do
      notification = described_class.confirm(reservation)

      expect(notification).to be_persisted
      expect(notification).to be_confirmation
      expect(notification.user).to eq(user)
      expect(notification.code).to eq(Notification.code_for(reservation))
      expect(notification.body).to include(space.name)
      expect(notification.body).to include(reservation.date.to_s)
      expect(notification.body).to include("10:00")
      expect(notification).to be_sent
    end

    it "does not create a confirmation for a cancelled reservation" do
      cancelled = create(:reservation, user: user, space: space, date: Date.current + 2, start_time: "12:00", end_time: "13:00", status: :cancelled)

      expect(described_class.confirm(cancelled)).to be_nil
      expect(Notification.where(reservation: cancelled)).to be_empty
    end

    it "is idempotent for the same reservation" do
      described_class.confirm(reservation)
      described_class.confirm(reservation)

      expect(Notification.confirmation.where(reservation: reservation).count).to eq(1)
    end

    it "enqueues a reminder job for a future reservation" do
      expect {
        described_class.confirm(reservation)
      }.to have_enqueued_job(ReservationReminderJob).with(reservation.id)
    end
  end

  describe ".remind" do
    it "creates a reminder notification for confirmed reservations" do
      notification = described_class.remind(reservation)

      expect(notification).to be_persisted
      expect(notification).to be_reminder
      expect(notification.body).to include(Notification.code_for(reservation))
      expect(notification.sent).to be(true)
    end

    it "does not create a reminder for cancelled reservations" do
      cancelled = create(:reservation, user: user, space: space, date: Date.current + 2, start_time: "14:00", end_time: "15:00", status: :cancelled)

      expect(described_class.remind(cancelled)).to be_nil
    end

    it "does not duplicate reminders" do
      described_class.remind(reservation)
      described_class.remind(reservation)

      expect(Notification.reminder.where(reservation: reservation).count).to eq(1)
    end
  end
end
