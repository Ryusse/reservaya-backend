class ReservationReport
  class InvalidPeriod < StandardError; end

  MAX_DAYS = 92

  attr_reader :from, :to, :space

  def initialize(from:, to:, space: nil)
    @from = from
    @to = to
    @space = space

    validate_period!
  end

  def call
    {
      from: from,
      to: to,
      days: days,
      summary: summary,
      reservations: reservation_rows
    }
  end

  private

  def validate_period!
    raise InvalidPeriod, "La fecha inicial no puede ser posterior a la final" if from > to
    raise InvalidPeriod, "El periodo no puede superar #{MAX_DAYS} días" if days > MAX_DAYS
  end

  def days
    (to - from).to_i + 1
  end

  def base_scope
    scope = Reservation.where(date: from..to)
    scope = scope.where(space_id: space.id) if space
    scope
  end

  def scoped_reservations
    base_scope.includes(:space, :user).order(:date, :start_time, :id)
  end

  def summary
    counts = base_scope.group(:status).count
    confirmed = counts.fetch("confirmed", 0)
    cancelled = counts.fetch("cancelled", 0)
    total = confirmed + cancelled

    {
      reservations: total,
      confirmed: confirmed,
      cancelled: cancelled,
      cancellation_rate: rate(cancelled, total),
      occupancy_rate: occupancy_rate
    }
  end

  def occupancy_rate
    OccupancyReport.new(from: from, to: to, space: space).call.dig(:summary, :occupancy_rate)
  end

  def rate(numerator, denominator)
    return 0.0 if denominator.zero?

    (numerator.to_f / denominator).round(4)
  end

  def reservation_rows
    scoped_reservations.map do |reservation|
      {
        id: reservation.id,
        date: reservation.date,
        start_time: reservation.start_time&.strftime("%H:%M"),
        end_time: reservation.end_time&.strftime("%H:%M"),
        status: reservation.status,
        seats_reserved: reservation.seats_reserved,
        space: {
          id: reservation.space.id,
          name: reservation.space.name
        },
        user: {
          id: reservation.user.id,
          name: reservation.user.name
        }
      }
    end
  end
end
