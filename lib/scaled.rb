# frozen_string_literal: true

require_relative "scaled/version"
require_relative "scaled/errors"
require_relative "scaled/client"

# Public namespace for the Scaled gem.
# Публічний простір імен для gem Scaled.
module Scaled
  # Build a configured API client instance.
  # Створює налаштований екземпляр API клієнта.
  # @param kwargs [Hash] forwarded options for Scaled::Client
  # @return [Scaled::Client]
  def self.client(**)
    Client.new(**)
  end
end
