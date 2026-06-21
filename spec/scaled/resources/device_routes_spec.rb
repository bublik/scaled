# frozen_string_literal: true

RSpec.describe Scaled::Resources::DeviceRoutes do
  let(:client) { instance_double(Scaled::Client, tailnet: "-") }
  subject(:resource) { described_class.new(client) }

  it "gets routes for a device by id" do
    allow(client).to receive(:get)

    resource.get("device-1")

    expect(client).to have_received(:get).with("/device/device-1/routes")
  end
end
