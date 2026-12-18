module Exchanges
  module Buda
    class ApiError < StandardError; end

    class NotFoundError < ApiError; end

    # Thin HTTP wrapper over the public Buda v2 REST API.
    # Public endpoints need no credentials; BUDA_API_KEY/SECRET stay unused.
    class Client
      DEFAULT_OPEN_TIMEOUT = 5
      DEFAULT_READ_TIMEOUT = 5

      def initialize(base_url: nil, open_timeout: nil, read_timeout: nil)
        @base_url = base_url || AppSettings.buda_api_base_url
        @open_timeout = open_timeout || DEFAULT_OPEN_TIMEOUT
        @read_timeout = read_timeout || DEFAULT_READ_TIMEOUT
      end

      def get(path)
        uri = URI.join("#{@base_url}/", path.delete_prefix("/"))
        response = http(uri).get(uri, headers)

        case response
        when Net::HTTPSuccess
          parse(response.body)
        when Net::HTTPNotFound
          raise NotFoundError, "404 on GET #{uri}"
        else
          raise ApiError, "#{response.code} on GET #{uri}"
        end
      rescue Net::OpenTimeout, Net::ReadTimeout, Errno::ECONNREFUSED, SocketError => e
        raise ApiError, "connection failure on GET #{uri}: #{e.class}"
      end

      private

      def http(uri)
        net_http = Net::HTTP.new(uri.host, uri.port)
        net_http.use_ssl = uri.scheme == "https"
        net_http.open_timeout = @open_timeout
        net_http.read_timeout = @read_timeout
        net_http
      end

      def headers
        { "Accept" => "application/json", "User-Agent" => "buda-arbitrage-monitor/0.1" }
      end

      def parse(body)
        JSON.parse(body)
      rescue JSON::ParserError
        raise ApiError, "invalid JSON response"
      end
    end
  end
end
