class BenchmarkController < Amber::Controller::Base
  JSON       = "application/json"
  TEXT_PLAIN = "text/plain"

  private def set_common_headers
    response.headers["Server"] = "Amber"
    response.headers["Date"] = HTTP.format_time(Time.utc)
  end

  def json
    set_common_headers
    response.content_type = JSON
    {message: "Hello, World!"}.to_json
  end

  def plaintext
    set_common_headers
    response.content_type = TEXT_PLAIN
    "Hello, World!"
  end
end
