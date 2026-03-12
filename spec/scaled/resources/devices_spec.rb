# frozen_string_literal: true

RSpec.describe Scaled::Resources::Devices do
  let(:client) { instance_double(Scaled::Client, tailnet: "-") }
  subject(:resource) { described_class.new(client) }

  it "lists devices for current tailnet" do
    allow(client).to receive(:get)

    resource.list(query: { fields: "all" })

    expect(client).to have_received(:get).with("/tailnet/-/devices", query: { fields: "all" })
  end

  it "gets single device by id" do
    allow(client).to receive(:get)

    resource.get("device-1")

    expect(client).to have_received(:get).with("/device/device-1")
  end
end
