# frozen_string_literal: true

class RouteSet
  def initialize
    @routes = []
    @rails_routes = ActionDispatch::Routing::RouteSet.new
  end

  def get(path, name:, target:, host: nil, constraint: nil)
    @routes << { path: path, name: name, target: target, host: host, constraint: constraint, pattern: compile(path) }
    rebuild_rails_routes
  end

  # Literal segments outrank dynamic ones, dynamic outranks the catch-all,
  # then declaration order. A path owned by a declared route is never handed
  # to the catch-all when that route's host/constraint rejects the request.
  def recognize(path, host: nil)
    path_matches = @routes.select { |route| route[:pattern].match?(path) }
    specific, catch_all = path_matches.partition { |route| !route[:path].include?("*") }

    candidates = specific.empty? ? catch_all : specific
    accepted = candidates.select { |route| host_matches?(route, host) && constraint_matches?(route, path) }
    winner = accepted.min_by { |route| [route[:path].count(":"), @routes.index(route)] }
    return nil unless winner

    req = ActionDispatch::Request.new(
      "REQUEST_METHOD" => "GET",
      "PATH_INFO" => path,
      "HTTP_HOST" => (host || "example.org")
    )
    matched = nil
    @rails_routes.router.recognize(req) { |route, _params| matched ||= route }
    matched ? winner : nil
  end

  def url_for(name, params = {})
    route = @routes.find { |entry| entry[:name] == name }
    raise KeyError, "unknown route: #{name}" unless route

    @rails_routes.url_helpers.public_send(:"#{name}_path", **params)
  end

  private

  def rebuild_rails_routes
    ordered = @routes.sort_by.with_index do |route, index|
      [route[:path].include?("*") ? 1 : 0, route[:path].count(":"), index]
    end
    @rails_routes.draw do
      ordered.each do |entry|
        get entry[:path], to: entry[:target], as: entry[:name]
      end
    end
  end

  def compile(path)
    source = path.split("/", -1).map do |segment|
      if segment.start_with?(":") then "[^/]+"
      elsif segment.start_with?("*") then ".+"
      else Regexp.escape(segment)
      end
    end.join("/")
    Regexp.new("\\A#{source}\\z")
  end

  # Host and custom constraints only select a route; they grant no access.
  def host_matches?(route, host)
    route[:host].nil? || route[:host] == host
  end

  def constraint_matches?(route, path)
    route[:constraint].nil? || route[:constraint].call(path)
  end
end
