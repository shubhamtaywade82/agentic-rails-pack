# frozen_string_literal: true

require "json"
require "net/http"
require "uri"
require "yaml"

module RubyAgentSkills
  # Compares upstream stable Ruby and Rails release feeds against the covered
  # minor series in framework-drift.yml without modifying any repository files.
  class UpstreamDriftWatch
    DEFAULT_RUBY_FEED = "https://api.github.com/repos/ruby/ruby/releases?per_page=20"
    DEFAULT_RAILS_FEED = "https://rubygems.org/api/v1/versions/rails.json"
    SERIES_PATTERN = /\Av?(\d+\.\d+)\.\d+(?:\.\d+)?\z/

    def initialize(registry_path:, ruby_json: nil, rails_json: nil)
      @registry_path = File.expand_path(registry_path)
      @ruby_json = ruby_json
      @rails_json = rails_json
    end

    def call
      covered = covered_series_by_framework
      ruby_missing = missing_series(parse_series(ruby_payload, "tag_name"), covered.fetch("ruby"))
      rails_missing = missing_series(parse_series(rails_payload, "number"), covered.fetch("rails"))

      {
        "lagging" => !(ruby_missing.empty? && rails_missing.empty?),
        "covered_ruby_series" => covered.fetch("ruby").sort,
        "covered_rails_series" => covered.fetch("rails").sort,
        "missing_ruby_series" => ruby_missing,
        "missing_rails_series" => rails_missing,
      }
    end

    private

    def covered_series_by_framework
      data = YAML.safe_load(File.read(@registry_path, encoding: "UTF-8"),
                            permitted_classes: [], aliases: false)
      covered = { "ruby" => [], "rails" => [] }
      collect_versions(data.fetch("entries", {}), covered, %w[version introduced_in])
      collect_versions(data.fetch("introduced", {}), covered, %w[introduced_in version])
      covered.transform_values(&:uniq)
    end

    def collect_versions(records, covered, keys)
      records.each_value do |entry|
        framework = entry["framework"].to_s
        next unless covered.key?(framework)

        keys.each do |key|
          series = extract_series(entry[key].to_s)
          covered[framework] << series if series
        end
      end
    end

    def extract_series(raw)
      match = raw.match(/\Av?(\d+\.\d+)(?:\.\d+)*\z/)
      match&.[](1)
    end

    def parse_series(payload, key)
      JSON.parse(payload).filter_map { |item|
        next if item["prerelease"] == true

        match = item[key].to_s.match(SERIES_PATTERN)
        match&.[](1)
      }.uniq
    end

    def missing_series(upstream, covered)
      upstream.reject { |series| covered.include?(series) }.sort
    end

    def ruby_payload
      @ruby_json || fetch_url(DEFAULT_RUBY_FEED)
    end

    def rails_payload
      @rails_json || fetch_url(DEFAULT_RAILS_FEED)
    end

    def fetch_url(url)
      uri = validated_https_uri(url)
      response = perform_get(uri)
      raise("HTTP #{response.code} fetching #{url}") unless response.is_a?(Net::HTTPSuccess)

      response.body
    end

    def validated_https_uri(url)
      uri = URI.parse(url)
      return uri if uri.is_a?(URI::HTTPS) && !uri.host.to_s.empty?

      raise(ArgumentError, "unsafe feed URL #{url}")
    end

    def perform_get(uri)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.open_timeout = 10
      http.read_timeout = 15
      request = Net::HTTP::Get.new(
        uri.request_uri,
        "User-Agent" => "agentic-rails-pack-drift-watch",
      )
      http.request(request)
    end
  end
end
