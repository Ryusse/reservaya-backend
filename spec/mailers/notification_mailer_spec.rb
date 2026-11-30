require "rails_helper"

RSpec.describe NotificationMailer, type: :mailer do
  let(:user) { create(:user) }
  let(:space) { create(:space, name: "Sala Demo", space_type: :private_space, capacity: 1, start_time: "08:00", end_time: "18:00") }
  let(:reservation) do
    create(:reservation, user: user, space: space, date: Date.current + 1, start_time: "10:00", end_time: "11:00")
  end

  it "sends confirmation with code, space, date and time" do
    email = described_class.reservation_created(user, reservation)

    expect(email.to).to eq([ user.email ])
    expect(email.subject).to include(Notification.code_for(reservation))
    expect(email.body.encoded).to include("Sala Demo")
    expect(email.body.encoded).to include(reservation.date.to_s)
    expect(email.body.encoded).to include("10:00")
  end

  it "sends reminder with reservation details" do
    email = described_class.reservation_reminder(user, reservation)

    expect(email.to).to eq([ user.email ])
    expect(email.subject).to include("Recordatorio")
    expect(email.body.encoded).to include(Notification.code_for(reservation))
    expect(email.body.encoded).to include("Sala Demo")
  end
end
