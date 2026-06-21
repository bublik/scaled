# frozen_string_literal: true

module Scaled
  module Resources
    # API wrapper for per-device subnet routes.
    # API-обгортка для маршрутів (subnet routes) окремого device.
    class DeviceRoutes
      # @param client [Scaled::Client] configured API client
      # @return [void]
      def initialize(client)
        @client = client
      end

      # @param device_id [String] Tailscale device identifier
      # @return [Hash, Array, String, nil] parsed response with advertisedRoutes/enabledRoutes
      # Note: read-only; reveals subnet routers and exit nodes for the device.
      # Нотатка: read-only; показує subnet-routers та exit-nodes для device.
      def get(device_id)
        @client.get("/device/#{device_id}/routes")
      end
    end
  end
end
