# frozen_string_literal: true

# Build a network-topology graph of a Tailscale tailnet using the read-only
# Scaled client and export it as Graphviz DOT + JSON.
#
# Будує граф топології мережі tailnet за допомогою read-only клієнта Scaled
# та експортує його у Graphviz DOT + JSON.
#
# Endpoints used (verified against https://tailscale.com/api OpenAPI):
#   1. GET /tailnet/{tailnet}/devices?fields=all   -> вузли + tags, routes, addresses
#   2. GET /tailnet/{tailnet}/logging/network      -> NetworkFlowLog[] (virtualTraffic)
#      requires RFC3339 `start` & `end` (NOT `limit`); src/dst are "ip:port".
#   3. GET /tailnet/{tailnet}/acl?details=true     -> policy (tagOwners, groups) context
#
# Usage / Запуск:
#   TAILSCALE_API_TOKEN=tskey-api-... TAILNET=- \
#     LOG_START=2026-06-20T00:00:00Z LOG_END=2026-06-21T00:00:00Z \
#     ruby examples/topology_graph.rb
#   # -> tmp/topology.dot, tmp/topology.json
#   # dot -Tsvg tmp/topology.dot -o tmp/topology.svg
#
# OAuth scopes needed: devices:core:read, logs:network:read (+ acl:read for ACL).

require "json"
require "fileutils"
require_relative "../lib/scaled"

module TopologyGraph
  module_function

  def build_client
    if ENV["TAILSCALE_API_TOKEN"]
      Scaled.client(api_token: ENV.fetch("TAILSCALE_API_TOKEN"), tailnet: ENV.fetch("TAILNET", "-"))
    else
      Scaled.client(
        oauth: {
          client_id: ENV.fetch("TAILSCALE_OAUTH_CLIENT_ID"),
          client_secret: ENV.fetch("TAILSCALE_OAUTH_CLIENT_SECRET"),
          scopes: %w[devices:core:read logs:network:read acl:read]
        },
        tailnet: ENV.fetch("TAILNET", "-")
      )
    end
  end

  # Vertices: one node per device, enriched with tags / routes / addresses.
  # Also build an IP -> deviceId index to resolve flow-log endpoints.
  # Вершини: вузол на кожен device + індекс IP -> deviceId для зіставлення логів.
  def collect_nodes(client)
    # `fields=all` returns tags, enabledRoutes, advertisedRoutes, addresses, clientConnectivity.
    devices = client.devices.list(query: { fields: "all" }).fetch("devices", [])
    ip_index = {}

    nodes = devices.each_with_object({}) do |device, acc|
      id = device.fetch("id")
      (device["addresses"] || []).each { |addr| ip_index[addr] = id }
      acc[id] = {
        id: id,
        name: device["name"] || device["hostname"],
        user: device["user"],
        os: device["os"],
        addresses: device["addresses"] || [],
        tags: device["tags"] || [],                          # ACL-теги вузла
        advertised_routes: device["advertisedRoutes"] || [], # subnet routes / exit node
        enabled_routes: device["enabledRoutes"] || []
      }
    end

    [nodes, ip_index]
  end

  # Edges: aggregate tailnet peer-to-peer flows (virtualTraffic) from network logs.
  # src/dst are "ip:port"; the ip is resolved back to a device via ip_index.
  # Ребра: агрегує tailnet-потоки (virtualTraffic) у зв'язки device -> device.
  def collect_edges(client, ip_index)
    logs = client.logs.network(query: { start: log_start, end: log_end }).fetch("logs", [])
    edges = Hash.new { |hash, key| hash[key] = { pkts: 0, bytes: 0 } }

    logs.each do |entry|
      Array(entry["virtualTraffic"]).each do |flow|
        src = ip_index[host(flow["src"])]
        dst = ip_index[host(flow["dst"])]
        next unless src && dst

        agg = edges[[src, dst, flow["proto"], port(flow["dst"])]]
        agg[:pkts] += flow["txPkts"].to_i + flow["rxPkts"].to_i
        agg[:bytes] += flow["txBytes"].to_i + flow["rxBytes"].to_i
      end
    end

    edges
  end

  # Optional: tagOwners / groups from the policy file for legend context.
  # Note: `details=true` returns { acl: <base64 huJSON>, warnings, errors }.
  def collect_policy(client)
    client.acl.get(query: { details: true })
  rescue Scaled::Error => e
    warn "ACL fetch skipped (#{e.class}: #{e.message})"
    nil
  end

  def to_dot(nodes, edges)
    lines = ["digraph tailnet {", "  rankdir=LR;", "  node [shape=box, style=rounded];"]

    nodes.each_value do |node|
      label = [node[:name], node[:os], (node[:tags].join(",") unless node[:tags].empty?)].compact.join("\\n")
      color = node[:tags].empty? ? "black" : "darkgreen" # tagged hosts highlighted
      lines << %(  "#{node[:id]}" [label="#{label}", color="#{color}"];)
    end

    edges.each do |(src, dst, proto, dport), agg|
      lines << %(  "#{src}" -> "#{dst}" [label="#{proto}:#{dport} #{agg[:bytes]}B"];)
    end

    "#{lines.join("\n")}\n}\n"
  end

  def host(addr_port)
    return nil unless addr_port

    addr_port.rpartition(":").first # strips :port, keeps IPv4/IPv6 host
  end

  def port(addr_port)
    addr_port&.rpartition(":")&.last
  end

  def log_start
    ENV.fetch("LOG_START") { raise "set LOG_START (RFC3339), e.g. 2026-06-20T00:00:00Z" }
  end

  def log_end
    ENV.fetch("LOG_END") { raise "set LOG_END (RFC3339), e.g. 2026-06-21T00:00:00Z" }
  end

  def run
    client = build_client
    nodes, ip_index = collect_nodes(client)
    edges = collect_edges(client, ip_index)
    policy = collect_policy(client)

    FileUtils.mkdir_p("tmp")
    File.write("tmp/topology.dot", to_dot(nodes, edges))
    File.write("tmp/topology.json", JSON.pretty_generate(
                                      nodes: nodes.values,
                                      edges: edges.map do |(s, d, pr, dp), a|
                                        { src: s, dst: d, proto: pr, dst_port: dp, **a }
                                      end,
                                      tag_owners: policy.is_a?(Hash) ? policy["tagOwners"] : nil
                                    ))

    puts "nodes=#{nodes.size} edges=#{edges.size} -> tmp/topology.dot, tmp/topology.json"
  end
end

TopologyGraph.run if $PROGRAM_NAME == __FILE__
