# frozen_string_literal: true

module Scaled
  module Resources
    # API wrapper for tailnet logging endpoints.
    # API-обгортка для endpoint-ів логування tailnet.
    class Logs
      # @param client [Scaled::Client] configured API client
      # @return [void]
      def initialize(client)
        @client = client
      end

      # @param query [Hash, nil] optional query params
      # @return [Hash, Array, String, nil] parsed response
      # Note: retrieves logging configuration events.
      # Нотатка: повертає події/конфігурацію логування.
      def configuration(query: nil)
        @client.get("/tailnet/#{@client.tailnet}/logging/configuration", query: query)
      end

      # @param query [Hash, nil] optional query params
      # @return [Hash, Array, String, nil] parsed response
      # Note: retrieves network log stream snapshots/events.
      # Нотатка: повертає мережеві логи/події.
      def network(query: nil)
        @client.get("/tailnet/#{@client.tailnet}/logging/network", query: query)
      end
    end
  end
end
