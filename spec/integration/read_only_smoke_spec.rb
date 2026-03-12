# frozen_string_literal: true

RSpec.describe "Read-only Tailscale API smoke" do
  def integration_enabled?
    ENV["RUN_INTEGRATION"] == "1"
  end

  def response_like?(value)
    value.is_a?(Hash) || value.is_a?(Array) || value.nil?
  end

  context "with API token" do
    it "reads devices, keys, and logs" do
      skip "set RUN_INTEGRATION=1" unless integration_enabled?
      skip "set TAILSCALE_API_TOKEN" if ENV["TAILSCALE_API_TOKEN"].to_s.empty?

      client = Scaled.client(
        api_token: ENV.fetch("TAILSCALE_API_TOKEN"),
        tailnet: ENV.fetch("TAILNET", "-")
      )

      expect(response_like?(client.devices.list)).to eq(true)
      expect(response_like?(client.keys.list)).to eq(true)
      expect(response_like?(client.logs.configuration)).to eq(true)
      expect(response_like?(client.logs.network)).to eq(true)
    end
  end

  context "with OAuth client credentials" do
    it "reads devices, keys, and logs" do
      skip "set RUN_INTEGRATION=1" unless integration_enabled?
      skip "set TAILSCALE_OAUTH_CLIENT_ID" if ENV["TAILSCALE_OAUTH_CLIENT_ID"].to_s.empty?
      skip "set TAILSCALE_OAUTH_CLIENT_SECRET" if ENV["TAILSCALE_OAUTH_CLIENT_SECRET"].to_s.empty?

      scopes = ENV.fetch("TAILSCALE_OAUTH_SCOPES", "").split
      skip "set TAILSCALE_OAUTH_SCOPES" if scopes.empty?

      client = Scaled.client(
        oauth: {
          client_id: ENV.fetch("TAILSCALE_OAUTH_CLIENT_ID"),
          client_secret: ENV.fetch("TAILSCALE_OAUTH_CLIENT_SECRET"),
          scopes: scopes
        },
        tailnet: ENV.fetch("TAILNET", "-")
      )

      expect(response_like?(client.devices.list)).to eq(true)
      expect(response_like?(client.keys.list)).to eq(true)
      expect(response_like?(client.logs.configuration)).to eq(true)
      expect(response_like?(client.logs.network)).to eq(true)
    end
  end
end
