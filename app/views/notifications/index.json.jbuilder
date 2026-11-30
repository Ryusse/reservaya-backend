json.array! @notifications do |notification|
  json.id notification.id
  json.kind notification.kind
  json.title notification.title
  json.body notification.body
  json.code notification.code
  json.read_at notification.read_at
  json.scheduled_for notification.scheduled_for
  json.created_at notification.created_at

  json.reservation do
    json.id notification.reservation.id
    json.date notification.reservation.date
    json.start_time notification.reservation.start_time&.strftime("%H:%M")
    json.end_time notification.reservation.end_time&.strftime("%H:%M")
    json.status notification.reservation.status
    json.space do
      json.id notification.reservation.space.id
      json.name notification.reservation.space.name
    end
  end
end
