# frozen_string_literal: true

module Scaled
  # Base error for all library-level failures.
  # Базова помилка для всіх помилок бібліотеки.
  class Error < StandardError
    attr_reader :status, :response_body, :request_id

    # @param message [String] human-readable error message
    # @param status [Integer, nil] HTTP status code when available
    # @param response_body [Hash, String, nil] parsed API error body
    # @param request_id [String, nil] request identifier from response headers
    # @return [void]
    # Note: keeps transport metadata to simplify diagnostics.
    # Нотатка: зберігає метадані запиту для зручної діагностики.
    def initialize(message, status: nil, response_body: nil, request_id: nil)
      super(message)
      @status = status
      @response_body = response_body
      @request_id = request_id
    end
  end

  # Raised when credentials are missing, invalid, or expired.
  # Викликається, коли облікові дані відсутні, невалідні або протерміновані.
  class AuthenticationError < Error; end

  # Raised when authenticated identity lacks required scope/permissions.
  # Викликається, коли автентифікований суб'єкт не має потрібних прав/скоупів.
  class AuthorizationError < Error; end

  # Raised when requested resource does not exist.
  # Викликається, коли запитаний ресурс не існує.
  class NotFoundError < Error; end

  # Raised when API rate limits the client.
  # Викликається, коли API обмежує частоту запитів клієнта.
  class RateLimitError < Error; end

  # Raised when request payload or query is invalid.
  # Викликається, коли payload або query некоректні.
  class ValidationError < Error; end

  # Raised for unexpected 5xx responses.
  # Викликається для неочікуваних відповідей 5xx.
  class ServerError < Error; end
end
