json.from @report[:from]
json.to @report[:to]
json.days @report[:days]
json.summary @report[:summary]

json.reservations @report[:reservations] do |reservation|
  json.id reservation[:id]
  json.date reservation[:date]
  json.start_time reservation[:start_time]
  json.end_time reservation[:end_time]
  json.status reservation[:status]
  json.seats_reserved reservation[:seats_reserved]
  json.space reservation[:space]
  json.user reservation[:user]
end
