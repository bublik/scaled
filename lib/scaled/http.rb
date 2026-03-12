# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

module Scaled
  # Low-level HTTP wrapper for Tailscale API requests.
  # Низькорівневий HTTP-обгортка для запитів до Tailscale API.
  class HTTP
    DEFAULT_BASE_URL = "https://api.tailscale.com/api/v2"

    # @param auth [#apply] authentication strategy object
    # @param base_url [String] API base URL
    # @param open_timeout [Numeric] connection timeout seconds
    # @param read_timeout [Numeric] read timeout seconds
    # @param user_agent [String] value for User-Agent header
    # @return [void]
    # Note: `auth` must respond to `apply(headers)`.
    # Нотатка: `auth` має підтримувати метод `apply(headers)`.
    def initialize(auth:, base_url: DEFAULT_BASE_URL, open_timeout: 5, read_timeout: 30, user_agent: "scaled-ruby")
      @auth = auth
      @base_url = base_url
      @open_timeout = open_timeout
      @read_timeout = read_timeout
      @user_agent = user_agent
    end

    # @param method [Symbol, String] HTTP method (:get, :post, ...)
    # @param path [String] endpoint path beginning with /
    # @param query [Hash, nil] query params (nil values are dropped)
    # @param body [Hash, Array, nil] JSON-serializable request body
    # @param headers [Hash{String => String}] extra request headers
    # @return [Hash, Array, String, nil] parsed response body
    # Note: raises specialized Scaled errors for non-2xx responses.
    # Нотатка: для не-2xx відповідей піднімає спеціалізовані помилки Scaled.
    def request(method:, path:, query: nil, body: nil, headers: {})
      uri = build_uri(path, query)
      http_response = perform_request(method: method, uri: uri, body: body, headers: headers)
      parse_or_raise(http_response)
    end

    private

    # @param path [String]
    # @param query [Hash, nil]
    # @return [URI::HTTPS, URI::HTTP]
    def build_uri(path, query)
      base = URI.join("#{@base_url}/", path.sub(%r{^/}, ""))
      return base if query.nil? || query.empty?

      compacted = query.each_with_object({}) do |(key, value), memo|
        memo[key] = value unless value.nil?
      end
      base.query = URI.encode_www_form(compacted)
      base
    end

    # @param method [Symbol, String]
    # @param uri [URI::Generic]
    # @param body [Hash, Array, nil]
    # @param headers [Hash{String => String}]
    # @return [Net::HTTPRequest]
    def build_request(method, uri, body, headers)
      request = request_class_for(method).new(uri)
      apply_headers(request, headers)
      apply_body(request, body)
      request
    end

    # @param method [Symbol, String]
    # @param uri [URI::Generic]
    # @param body [Hash, Array, nil]
    # @param headers [Hash{String => String}]
    # @return [Net::HTTPResponse]
    def perform_request(method:, uri:, body:, headers:)
      Net::HTTP.start(
        uri.host,
        uri.port,
        use_ssl: uri.scheme == "https",
        open_timeout: @open_timeout,
        read_timeout: @read_timeout
      ) do |http|
        request = build_request(method, uri, body, headers)
        http.request(request)
      end
    end

    # @param response [Net::HTTPResponse]
    # @return [Hash, Array, String, nil]
    def parse_or_raise(response)
      parsed_body = parse_body(response.body)
      return parsed_body if success_status?(response.code)

      raise map_error(response, parsed_body)
    end

    # @param request [Net::HTTPRequest]
    # @param headers [Hash{String => String}]
    # @return [void]
    def apply_headers(request, headers)
      merged_headers = {
        "Accept" => "application/json",
        "User-Agent" => @user_agent
      }.merge(headers)
      @auth.apply(merged_headers)
      merged_headers.each { |key, value| request[key] = value }
    end

    # @param request [Net::HTTPRequest]
    # @param body [Hash, Array, nil]
    # @return [void]
    def apply_body(request, body)
      return if body.nil?

      request["Content-Type"] ||= "application/json"
      request.body = JSON.generate(body)
    end

    # @param method [Symbol, String]
    # @return [Class]
    def request_class_for(method)
      case method.to_s.downcase
      when "get" then Net::HTTP::Get
      when "post" then Net::HTTP::Post
      when "put" then Net::HTTP::Put
      when "patch" then Net::HTTP::Patch
      when "delete" then Net::HTTP::Delete
      else
        raise ArgumentError, "unsupported HTTP method: #{method}"
      end
    end

    # @param code [String]
    # @return [Boolean]
    def success_status?(code)
      code.to_i.between?(200, 299)
    end

    # @param raw_body [String, nil]
    # @return [Hash, Array, String, nil]
    def parse_body(raw_body)
      return nil if raw_body.nil? || raw_body.strip.empty?

      JSON.parse(raw_body)
    rescue JSON::ParserError
      raw_body
    end

    # @param response [Net::HTTPResponse]
    # @param parsed_body [Hash, Array, String, nil]
    # @return [Scaled::Error]
    def map_error(response, parsed_body)
      status = response.code.to_i
      message = error_message_for(status, parsed_body)
      request_id = response["x-request-id"]

      error_class_for(status).new(
        message,
        status: status,
        response_body: parsed_body,
        request_id: request_id
      )
    end

    # @param status [Integer]
    # @return [Class]
    def error_class_for(status)
      case status
      when 400, 422 then ValidationError
      when 401 then AuthenticationError
      when 403 then AuthorizationError
      when 404 then NotFoundError
      when 429 then RateLimitError
      when 500..599 then ServerError
      else Error
      end
    end

    # @param status [Integer]
    # @param parsed_body [Hash, Array, String, nil]
    # @return [String]
    def error_message_for(status, parsed_body)
      return "HTTP #{status}" unless parsed_body.is_a?(Hash)

      parsed_body["message"] || parsed_body["error"] || "HTTP #{status}"
    end
  end
end
