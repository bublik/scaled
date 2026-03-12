# frozen_string_literal: true

RSpec.describe Scaled do
  it "has a version number" do
    expect(Scaled::VERSION).not_to be nil
  end

  it "builds a client via helper" do
    client = described_class.client(api_token: "test-token")

    expect(client).to be_a(Scaled::Client)
  end
end
