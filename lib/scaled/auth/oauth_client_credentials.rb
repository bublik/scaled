# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

module Scaled
  module Auth
    # OAuth Client Credentials authentication strategy.
    # Стратегія OAuth Client Credentials для автентифікації.
    class OAuthClientCredentials
      DEFAULT_TOKEN_URL = "https://api.tailscale.com/api/v2/oauth/token"
      REFRESH_SAFETY_WINDOW = 30

      # @param client_id [String] OAuth client identifier
      # @param client_secret [String] OAuth client secret
      # @param options [Hash] optional settings (:scopes, :token_url, :open_timeout, :read_timeout, :now)
      # @return [void]
      # Note: token refresh is automatic when expiry approaches.
      # Нотатка: токен оновлюється автоматично при наближенні до завершення дії.
      def initialize(client_id:, client_secret:, **options)
        @client_id = normalize_required(client_id, "client_id")
        @client_secret = normalize_required(client_secret, "client_secret")
        @scopes = Array(options.fetch(:scopes, [])).map(&:to_s).map(&:strip).reject(&:empty?)
        @token_url = options.fetch(:token_url, DEFAULT_TOKEN_URL)
        @open_timeout = options.fetch(:open_timeout, 5)
        @read_timeout = options.fetch(:read_timeout, 30)
        @now = options.fetch(:now, -> { Time.now })
        @token_data = nil
      end

      # @param headers [Hash{String => String}] mutable request headers
      # @return [Hash{String => String}] same hash with Bearer authorization
      # Note: mutates and returns the same hash for compatibility with HTTP layer.
      # Нотатка: змінює і повертає той самий hash для сумісності з HTTP-шаром.
      def apply(headers)
        headers["Authorization"] = "Bearer #{access_token}"
        headers
      end

      private

      # @return [String]
      def access_token
        refresh_token! if token_missing_or_expiring?
        @token_data.fetch(:access_token)
      end

      # @return [Boolean]
      def token_missing_or_expiring?
        return true if @token_data.nil?

        @token_data[:expires_at] <= (@now.call + REFRESH_SAFETY_WINDOW)
      end

      # @return [void]
      def refresh_token!
        parsed = parse_token_response(fetch_token_response)
        @token_data = {
          access_token: parsed.fetch("access_token"),
          expires_at: @now.call + parsed.fetch("expires_in").to_i
        }
      end

      # @return [Net::HTTPResponse]
      def fetch_token_response
        uri = URI(@token_url)
        Net::HTTP.start(
          uri.host,
          uri.port,
          use_ssl: uri.scheme == "https",
          open_timeout: @open_timeout,
          read_timeout: @read_timeout
        ) { |http| http.request(build_token_request(uri)) }
      end

      # @param uri [URI::Generic]
      # @return [Net::HTTP::Post]
      def build_token_request(uri)
        request = Net::HTTP::Post.new(uri)
        request.basic_auth(@client_id, @client_secret)
        request["Content-Type"] = "application/x-www-form-urlencoded"
        request["Accept"] = "application/json"
        request.body = URI.encode_www_form(token_request_body)
        request
      end

      # @return [Hash{String => String}]
      def token_request_body
        body = { "grant_type" => "client_credentials" }
        body["scope"] = @scopes.join(" ") unless @scopes.empty?
        body
      end

      # @param response [Net::HTTPResponse]
      # @return [Hash]
      def parse_token_response(response)
        status = response.code.to_i
        parsed = parse_json(response.body)
        return parsed if status.between?(200, 299)

        message = parsed["error_description"] || parsed["error"] || "oauth token request failed with status #{status}"
        raise AuthenticationError.new(message, status: status, response_body: parsed)
      end

      # @param raw_body [String, nil]
      # @return [Hash]
      def parse_json(raw_body)
        return {} if raw_body.nil? || raw_body.strip.empty?

        value = JSON.parse(raw_body)
        return value if value.is_a?(Hash)

        raise AuthenticationError, "oauth token endpoint returned non-object JSON"
      rescue JSON::ParserError
        raise AuthenticationError, "oauth token endpoint returned invalid JSON"
      end

      # @param value [String]
      # @param field [String]
      # @return [String]
      def normalize_required(value, field)
        normalized = value.to_s.strip
        raise ArgumentError, "#{field} must be provided" if normalized.empty?

        normalized
      end
    end
  end
end
