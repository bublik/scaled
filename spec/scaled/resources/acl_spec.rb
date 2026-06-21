# frozen_string_literal: true

RSpec.describe Scaled::Resources::Acl do
  let(:client) { instance_double(Scaled::Client, tailnet: "-") }
  subject(:resource) { described_class.new(client) }

  it "requests the policy file for current tailnet" do
    allow(client).to receive(:get)

    resource.get

    expect(client).to have_received(:get).with("/tailnet/-/acl", query: nil)
  end

  it "passes query params through" do
    allow(client).to receive(:get)

    resource.get(query: { details: 1 })

    expect(client).to have_received(:get).with("/tailnet/-/acl", query: { details: 1 })
  end
end
