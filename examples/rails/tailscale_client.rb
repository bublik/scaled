# frozen_string_literal: true

# Rails service wrapper for read-only Tailscale operations.
# Rails сервіс-обгортка для read-only операцій Tailscale.
class TailscaleClient
  class << self
    # @return [Scaled::Client]
    # Note: uses client configured in Rails initializer.
    # Нотатка: використовує клієнт, налаштований в Rails ініціалізаторі.
    def client
      Rails.configuration.x.scaled_client
    end

    # @param query [Hash, nil] optional API query parameters
    # @return [Hash, Array, nil] devices payload
    def devices(query: nil)
      client.devices.list(query: query)
    rescue Scaled::Error => e
      handle_error("devices.list", e)
    end

    # @param key_id [String] key identifier
    # @return [Hash, Array, nil] key payload
    def key(key_id)
      client.keys.get(key_id)
    rescue Scaled::Error => e
      handle_error("keys.get", e)
    end

    # @param query [Hash, nil] optional API query parameters
    # @return [Hash, Array, nil] keys payload
    def keys(query: nil)
      client.keys.list(query: query)
    rescue Scaled::Error => e
      handle_error("keys.list", e)
    end

    # @param limit [Integer] max items from logs endpoint
    # @return [Hash, Array, nil] configuration logs payload
    def configuration_logs(limit: 100)
      client.logs.configuration(query: { limit: limit })
    rescue Scaled::Error => e
      handle_error("logs.configuration", e)
    end

    # @param limit [Integer] max items from logs endpoint
    # @return [Hash, Array, nil] network logs payload
    def network_logs(limit: 100)
      client.logs.network(query: { limit: limit })
    rescue Scaled::Error => e
      handle_error("logs.network", e)
    end

    private

    # @param operation [String] logical operation name
    # @param error [Scaled::Error] normalized SDK error
    # @return [void]
    # Note: logs structured metadata and re-raises for caller-level handling.
    # Нотатка: логує структуровані метадані та повторно піднімає помилку для caller-рівня.
    def handle_error(operation, error)
      Rails.logger.error(
        {
          event: "tailscale_api_error",
          operation: operation,
          message: error.message,
          status: error.status,
          request_id: error.request_id
        }.to_json
      )
      raise
    end
  end
end
