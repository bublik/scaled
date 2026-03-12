# frozen_string_literal: true

RSpec.describe Scaled::Auth::ApiToken do
  describe "#initialize" do
    it "rejects blank token" do
      expect { described_class.new("  ") }.to raise_error(ArgumentError, /api token must be provided/)
    end
  end

  describe "#apply" do
    it "adds bearer authorization header" do
      auth = described_class.new(" token-value ")
      headers = { "Accept" => "application/json" }

      auth.apply(headers)

      expect(headers).to include("Authorization" => "Bearer token-value")
    end
  end
end
