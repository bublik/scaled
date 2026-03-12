# frozen_string_literal: true

RSpec.describe Scaled::Auth::OAuthClientCredentials do
  let(:now) { Time.utc(2026, 3, 12, 12, 0, 0) }
  let(:clock) { -> { now } }

  subject(:auth) do
    described_class.new(
      client_id: "client-id",
      client_secret: "client-secret",
      scopes: ["devices:core:read"],
      token_url: "https://auth.example.test/token",
      now: clock
    )
  end

  describe "#initialize" do
    it "rejects blank credentials" do
      expect do
        described_class.new(client_id: "", client_secret: "secret")
      end.to raise_error(ArgumentError, /client_id/)
    end
  end

  describe "#apply" do
    let(:http) { instance_double(Net::HTTP) }

    before do
      allow(Net::HTTP).to receive(:start).and_yield(http)
    end

    it "fetches token and writes authorization header" do
      response = instance_double(Net::HTTPOK, code: "200", body: '{"access_token":"token-1","expires_in":3600}')
      allow(http).to receive(:request).and_return(response)

      headers = {}
      auth.apply(headers)

      expect(headers["Authorization"]).to eq("Bearer token-1")
      expect(http).to have_received(:request).once
    end

    it "reuses cached token until refresh window" do
      response = instance_double(Net::HTTPOK, code: "200", body: '{"access_token":"token-1","expires_in":3600}')
      allow(http).to receive(:request).and_return(response)

      first_headers = {}
      second_headers = {}
      auth.apply(first_headers)
      auth.apply(second_headers)

      expect(http).to have_received(:request).once
      expect(second_headers["Authorization"]).to eq("Bearer token-1")
    end

    it "raises authentication error on oauth failure" do
      response = instance_double(Net::HTTPUnauthorized, code: "401", body: '{"error":"invalid_client"}')
      allow(http).to receive(:request).and_return(response)

      expect do
        auth.apply({})
      end.to raise_error(Scaled::AuthenticationError, /invalid_client/)
    end
  end
end
