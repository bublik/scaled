# frozen_string_literal: true

require "json"

RSpec.describe Scaled::HTTP do
  let(:auth) do
    Class.new do
      def apply(headers)
        headers["Authorization"] = "Bearer test"
      end
    end.new
  end

  subject(:http_client) { described_class.new(auth: auth, base_url: "https://api.example.test") }

  describe "#request" do
    let(:http) { instance_double(Net::HTTP) }

    before do
      allow(Net::HTTP).to receive(:start).and_yield(http)
    end

    it "returns parsed json for successful response" do
      response = instance_double(Net::HTTPOK, code: "200", body: '{"ok":true}')
      allow(http).to receive(:request).and_return(response)

      result = http_client.request(method: :get, path: "/items")

      expect(result).to eq("ok" => true)
    end

    it "raises mapped authentication error with metadata" do
      response = instance_double(Net::HTTPUnauthorized, code: "401", body: '{"message":"unauthorized"}')
      allow(response).to receive(:[]).with("x-request-id").and_return("req-1")
      allow(http).to receive(:request).and_return(response)

      expect do
        http_client.request(method: :get, path: "/items")
      end.to raise_error(Scaled::AuthenticationError) { |error|
        expect(error.message).to eq("unauthorized")
        expect(error.status).to eq(401)
        expect(error.request_id).to eq("req-1")
        expect(error.response_body).to eq("message" => "unauthorized")
      }
    end

    it "serializes body and includes content type" do
      response = instance_double(Net::HTTPCreated, code: "201", body: '{"id":"1"}')
      allow(http).to receive(:request).and_return(response)

      captured_request = nil
      allow(http).to receive(:request) do |request|
        captured_request = request
        response
      end

      http_client.request(method: :post, path: "/items", body: { name: "node" })

      expect(captured_request["Content-Type"]).to eq("application/json")
      expect(JSON.parse(captured_request.body)).to eq("name" => "node")
      expect(captured_request["Authorization"]).to eq("Bearer test")
    end
  end
end
