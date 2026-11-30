require "rails_helper"

RSpec.describe Notification, type: :model do
  let(:user) { create(:user) }
  let(:space) { create(:space) }
  let(:reservation) { create(:reservation, user: user, space: space) }

  it "requires title, body and code" do
    notification = described_class.new(user: user, reservation: reservation, kind: :confirmation)

    expect(notification).not_to be_valid
    expect(notification.errors[:title]).to be_present
    expect(notification.errors[:body]).to be_present
    expect(notification.errors[:code]).to be_present
  end

  it "builds a stable reservation code" do
    expect(described_class.code_for(reservation)).to eq(format("RES-%06d", reservation.id))
  end

  it "marks as read only once" do
    notification = described_class.create!(
      user: user,
      reservation: reservation,
      kind: :confirmation,
      title: "t",
      body: "b",
      code: described_class.code_for(reservation),
      sent: true
    )

    notification.mark_as_read!
    first_read = notification.read_at
    notification.mark_as_read!

    expect(notification.reload.read_at).to eq(first_read)
  end
end
