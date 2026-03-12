# frozen_string_literal: true

module Scaled
  module Resources
    # API wrapper for tailnet devices.
    # API-обгортка для комп'ютерів (devices) tailnet.
    class Devices
      # @param client [Scaled::Client] configured API client
      # @return [void]
      def initialize(client)
        @client = client
      end

      # @param query [Hash, nil] optional query params for list endpoint
      # @return [Hash, Array, String, nil] parsed response
      # Note: uses current client tailnet scope.
      # Нотатка: використовує поточний tailnet з client-конфігурації.
      def list(query: nil)
        @client.get("/tailnet/#{@client.tailnet}/devices", query: query)
      end

      # @param device_id [String] Tailscale device identifier
      # @return [Hash, Array, String, nil] parsed response
      def get(device_id)
        @client.get("/device/#{device_id}")
      end
    end
  end
end
