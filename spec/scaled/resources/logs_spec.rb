# frozen_string_literal: true

RSpec.describe Scaled::Resources::Logs do
  let(:client) { instance_double(Scaled::Client, tailnet: "-") }
  subject(:resource) { described_class.new(client) }

  it "requests configuration logs" do
    allow(client).to receive(:get)

    resource.configuration(query: { limit: 100 })

    expect(client).to have_received(:get).with("/tailnet/-/logging/configuration", query: { limit: 100 })
  end

  it "requests network logs" do
    allow(client).to receive(:get)

    resource.network

    expect(client).to have_received(:get).with("/tailnet/-/logging/network", query: nil)
  end
end
