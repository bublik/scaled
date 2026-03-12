# frozen_string_literal: true

module Scaled
  module Auth
    # API token authentication strategy.
    # Стратегія автентифікації через API токен.
    class ApiToken
      # @param token [String] Tailscale API access token
      # @return [void]
      # Note: token is normalized with `strip` to reduce accidental whitespace issues.
      # Нотатка: токен нормалізується через `strip`, щоб уникнути проблем з пробілами.
      def initialize(token)
        normalized = token.to_s.strip
        raise ArgumentError, "api token must be provided" if normalized.empty?

        @token = normalized
      end

      # @param headers [Hash{String => String}] mutable request headers
      # @return [Hash{String => String}] same headers hash with Authorization included
      # Note: mutates and returns the same hash to avoid unnecessary allocations.
      # Нотатка: змінює і повертає той самий hash для уникнення зайвих алокацій.
      def apply(headers)
        headers["Authorization"] = "Bearer #{@token}"
        headers
      end
    end
  end
end
