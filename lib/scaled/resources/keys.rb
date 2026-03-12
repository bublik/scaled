# frozen_string_literal: true

module Scaled
  module Resources
    # API wrapper for tailnet keys metadata.
    # API-обгортка для метаданих ключів tailnet.
    class Keys
      # @param client [Scaled::Client] configured API client
      # @return [void]
      def initialize(client)
        @client = client
      end

      # @param query [Hash, nil] optional query params
      # @return [Hash, Array, String, nil] parsed response
      # Note: returns all visible key records for current scope.
      # Нотатка: повертає всі доступні записи ключів у поточному scope.
      def list(query: nil)
        @client.get("/tailnet/#{@client.tailnet}/keys", query: query)
      end

      # @param key_id [String] Tailscale key identifier
      # @return [Hash, Array, String, nil] parsed response
      def get(key_id)
        @client.get("/tailnet/#{@client.tailnet}/keys/#{key_id}")
      end
    end
  end
end
