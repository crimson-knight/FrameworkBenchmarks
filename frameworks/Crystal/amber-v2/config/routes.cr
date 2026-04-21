Amber::Server.configure do |app|
  pipeline :web do
  end

  routes :web do
    get "/json", BenchmarkController, :json
    get "/plaintext", BenchmarkController, :plaintext
  end
end
