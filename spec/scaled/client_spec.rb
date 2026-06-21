# frozen_string_literal: true

RSpec.describe Scaled::Client do
  describe "#initialize" do
    it "requires exactly one auth strategy input" do
      expect { described_class.new }.to raise_error(ArgumentError, /exactly one/)
      expect { described_class.new(api_token: "a", auth: Object.new) }.to raise_error(ArgumentError, /exactly one/)
      expect do
        described_class.new(api_token: "a", oauth: { client_id: "id", client_secret: "secret" })
      end.to raise_error(ArgumentError, /exactly one/)
    end

    it "accepts custom auth strategy" do
      auth = double(:auth, apply: nil)

      expect { described_class.new(auth: auth) }.not_to raise_error
    end

    it "accepts oauth client credentials config" do
      oauth = { client_id: "id", client_secret: "secret", scopes: ["devices:core:read"] }

      expect { described_class.new(oauth: oauth) }.not_to raise_error
    end
  end

  describe "resource accessors" do
    subject(:client) { described_class.new(api_token: "token") }

    it "returns devices resource" do
      expect(client.devices).to be_a(Scaled::Resources::Devices)
    end

    it "returns keys resource" do
      expect(client.keys).to be_a(Scaled::Resources::Keys)
    end

    it "returns logs resource" do
      expect(client.logs).to be_a(Scaled::Resources::Logs)
    end

    it "returns acl resource" do
      expect(client.acl).to be_a(Scaled::Resources::Acl)
    end

    it "returns device_routes resource" do
      expect(client.device_routes).to be_a(Scaled::Resources::DeviceRoutes)
    end
  end
end
