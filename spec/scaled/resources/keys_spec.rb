# frozen_string_literal: true

RSpec.describe Scaled::Resources::Keys do
  let(:client) { instance_double(Scaled::Client, tailnet: "tailnet.example.ts.net") }
  subject(:resource) { described_class.new(client) }

  it "lists keys" do
    allow(client).to receive(:get)

    resource.list

    expect(client).to have_received(:get).with("/tailnet/tailnet.example.ts.net/keys", query: nil)
  end

  it "gets key by id" do
    allow(client).to receive(:get)

    resource.get("key-123")

    expect(client).to have_received(:get).with("/tailnet/tailnet.example.ts.net/keys/key-123")
  end
end
