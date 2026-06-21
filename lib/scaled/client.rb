# frozen_string_literal: true

require_relative "auth/api_token"
require_relative "auth/oauth_client_credentials"
require_relative "http"
require_relative "resources/devices"
require_relative "resources/keys"
require_relative "resources/logs"
require_relative "resources/acl"
require_relative "resources/device_routes"

module Scaled
  # Main entry point for interacting with Tailscale API.
  # Основна точка входу для взаємодії з Tailscale API.
  class Client
    attr_reader :tailnet

    # @param api_token [String, nil] Tailscale API token for Bearer auth
    # @param auth [#apply, nil] custom authentication strategy
    # @param oauth [Hash, nil] OAuth settings (:client_id, :client_secret, optional :scopes, :token_url)
    # @param tailnet [String] tailnet name, or "-" for token-owned tailnet
    # @param http_options [Hash] custom HTTP options (base_url, timeouts, user_agent)
    # @return [void]
    # Note: exactly one auth mode must be provided: `api_token`, `auth`, or `oauth`.
    # Нотатка: потрібно передати рівно один режим auth: `api_token`, `auth` або `oauth`.
    def initialize(api_token: nil, auth: nil, oauth: nil, tailnet: "-", **http_options)
      @tailnet = tailnet
      auth_strategy = resolve_auth(api_token: api_token, auth: auth, oauth: oauth)
      @http = HTTP.new(auth: auth_strategy, **http_options)
    end

    # @param path [String] endpoint path
    # @param query [Hash, nil] query parameters
    # @return [Hash, Array, String, nil] parsed response body
    # Note: use this low-level method until resource-specific clients are introduced.
    # Нотатка: використовуйте цей low-level метод, доки не додані ресурсні клієнти.
    def get(path, query: nil)
      @http.request(method: :get, path: path, query: query)
    end

    # @param path [String] endpoint path
    # @param body [Hash, Array, nil] JSON body
    # @param query [Hash, nil] query parameters
    # @return [Hash, Array, String, nil] parsed response body
    def post(path, body: nil, query: nil)
      @http.request(method: :post, path: path, body: body, query: query)
    end

    # @param path [String] endpoint path
    # @param body [Hash, Array, nil] JSON body
    # @param query [Hash, nil] query parameters
    # @return [Hash, Array, String, nil] parsed response body
    def put(path, body: nil, query: nil)
      @http.request(method: :put, path: path, body: body, query: query)
    end

    # @param path [String] endpoint path
    # @param body [Hash, Array, nil] JSON body
    # @param query [Hash, nil] query parameters
    # @return [Hash, Array, String, nil] parsed response body
    def patch(path, body: nil, query: nil)
      @http.request(method: :patch, path: path, body: body, query: query)
    end

    # @param path [String] endpoint path
    # @param query [Hash, nil] query parameters
    # @return [Hash, Array, String, nil] parsed response body
    def delete(path, query: nil)
      @http.request(method: :delete, path: path, query: query)
    end

    # @return [Scaled::Resources::Devices]
    def devices
      @devices ||= Resources::Devices.new(self)
    end

    # @return [Scaled::Resources::Keys]
    def keys
      @keys ||= Resources::Keys.new(self)
    end

    # @return [Scaled::Resources::Logs]
    def logs
      @logs ||= Resources::Logs.new(self)
    end

    # @return [Scaled::Resources::Acl]
    def acl
      @acl ||= Resources::Acl.new(self)
    end

    # @return [Scaled::Resources::DeviceRoutes]
    def device_routes
      @device_routes ||= Resources::DeviceRoutes.new(self)
    end

    private

    # @param api_token [String, nil]
    # @param auth [#apply, nil]
    # @param oauth [Hash, nil]
    # @return [#apply]
    def resolve_auth(api_token:, auth:, oauth:)
      present_modes = [!api_token.nil?, !auth.nil?, !oauth.nil?].count(true)
      raise ArgumentError, "provide exactly one of api_token, auth, or oauth" unless present_modes == 1

      return auth if auth
      return Auth::ApiToken.new(api_token) if api_token

      build_oauth_auth(oauth)
    end

    # @param oauth [Hash]
    # @return [Scaled::Auth::OAuthClientCredentials]
    def build_oauth_auth(oauth)
      config = oauth.transform_keys(&:to_sym)
      Auth::OAuthClientCredentials.new(
        client_id: config.fetch(:client_id),
        client_secret: config.fetch(:client_secret),
        scopes: config.fetch(:scopes, []),
        token_url: config.fetch(:token_url, Auth::OAuthClientCredentials::DEFAULT_TOKEN_URL)
      )
    end
  end
end
