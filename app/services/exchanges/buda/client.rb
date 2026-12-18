module Exchanges
  module Buda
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
        request(uri_for(path)) { |uri| http(uri).get(uri, headers) }
      end

      def post(path, body)
        request(uri_for(path)) do |uri|
          http(uri).post(
            uri,
            JSON.generate(body),
            headers.merge("Content-Type" => "application/json")
          )
        end
      end

      private

      def uri_for(path)
        URI.join("#{@base_url}/", path.delete_prefix("/"))
      end

      def request(uri)
        response = yield(uri)

        case response
        when Net::HTTPSuccess
          parse(response.body)
        when Net::HTTPNotFound
          raise NotFoundError, "404 on #{uri}"
        else
          raise ApiError, "#{response.code} on #{uri}"
        end
      rescue Net::OpenTimeout, Net::ReadTimeout, Errno::ECONNREFUSED, SocketError => e
        raise ApiError, "connection failure on #{uri}: #{e.class}"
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
