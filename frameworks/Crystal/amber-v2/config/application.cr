require "amber"

require "../src/controllers/**"
require "./routes"

Amber::Server.configure do |settings|
  settings.name = "Amber v2"
  settings.host = "0.0.0.0"
  settings.port_reuse = true
  settings.port = 8080
end
