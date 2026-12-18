require "webmock/rspec"

# Block all outbound HTTP by default. Specs that exercise live exchange APIs
# are tagged `live_api: true` and excluded from the default run (see .rspec).
WebMock.disable_net_connect!(allow_localhost: true)

RSpec.configure do |config|
  config.before(:each, live_api: true) do
    WebMock.allow_net_connect!
  end

  config.after(:each, live_api: true) do
    WebMock.disable_net_connect!(allow_localhost: true)
  end
end
