# frozen_string_literal: true

module Scaled
  module Resources
    # API wrapper for the tailnet policy file (ACL).
    # API-обгортка для policy-файлу tailnet (ACL).
    class Acl
      # @param client [Scaled::Client] configured API client
      # @return [void]
      def initialize(client)
        @client = client
      end

      # @param query [Hash, nil] optional query params (e.g. { details: 1 })
      # @return [Hash, Array, String, nil] parsed policy file (acls/grants, tagOwners, groups, ...)
      # Note: read-only; returns the current ACL/policy document for the tailnet.
      # Нотатка: read-only; повертає поточний policy-файл (ACL) для tailnet.
      def get(query: nil)
        @client.get("/tailnet/#{@client.tailnet}/acl", query: query)
      end
    end
  end
end
