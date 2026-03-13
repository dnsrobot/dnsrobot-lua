--- Official Lua client for DNS Robot (https://dnsrobot.net).
-- Provides DNS lookups, WHOIS, SSL checks, and network tools.
-- @module dnsrobot
-- @license MIT
-- @homepage https://dnsrobot.net

local http = require("ssl.https")
local ltn12 = require("ltn12")
local cjson = require("cjson.safe")

local M = {}
M.__index = M

local BASE_URL = "https://dnsrobot.net/api"
local USER_AGENT = "dnsrobot-lua/0.1.0"

--- Create a new DNS Robot client.
-- @param base_url string Optional API base URL (default: https://dnsrobot.net/api)
-- @return table Client instance
function M.new(base_url)
   local self = setmetatable({}, M)
   self.base_url = (base_url or BASE_URL):gsub("/$", "")
   return self
end

--- DNS record lookup.
-- See https://dnsrobot.net/dns-lookup
-- @param domain string Domain name
-- @param record_type string Record type (default: "A")
-- @param dns_server string DNS server (default: "8.8.8.8")
-- @return table Result data
function M:dns_lookup(domain, record_type, dns_server)
   assert(domain and domain ~= "", "domain is required")
   return self:_post("dns-query", {
      domain = domain,
      recordType = record_type or "A",
      dnsServer = dns_server or "8.8.8.8",
   })
end

--- WHOIS domain registration lookup.
-- See https://dnsrobot.net/whois-lookup
-- @param domain string Domain name
-- @return table Result data
function M:whois_lookup(domain)
   assert(domain and domain ~= "", "domain is required")
   return self:_post("whois", { domain = domain })
end

--- SSL/TLS certificate check.
-- See https://dnsrobot.net/ssl-checker
-- @param domain string Domain name
-- @return table Result data
function M:ssl_check(domain)
   assert(domain and domain ~= "", "domain is required")
   return self:_post("ssl-certificate", { domain = domain })
end

--- SPF record validation.
-- See https://dnsrobot.net/spf-checker
-- @param domain string Domain name
-- @return table Result data
function M:spf_check(domain)
   assert(domain and domain ~= "", "domain is required")
   return self:_post("spf-checker", { domain = domain })
end

--- DKIM record check.
-- See https://dnsrobot.net/dkim-checker
-- @param domain string Domain name
-- @param selector string DKIM selector (optional)
-- @return table Result data
function M:dkim_check(domain, selector)
   assert(domain and domain ~= "", "domain is required")
   local body = { domain = domain }
   if selector then body.selector = selector end
   return self:_post("dkim-checker", body)
end

--- DMARC record check.
-- See https://dnsrobot.net/dmarc-checker
-- @param domain string Domain name
-- @return table Result data
function M:dmarc_check(domain)
   assert(domain and domain ~= "", "domain is required")
   return self:_post("dmarc-checker", { domain = domain })
end

--- MX record lookup.
-- See https://dnsrobot.net/mx-lookup
-- @param domain string Domain name
-- @return table Result data
function M:mx_lookup(domain)
   assert(domain and domain ~= "", "domain is required")
   return self:_post("mx-lookup", { domain = domain })
end

--- Nameserver lookup.
-- See https://dnsrobot.net/ns-lookup
-- @param domain string Domain name
-- @return table Result data
function M:ns_lookup(domain)
   assert(domain and domain ~= "", "domain is required")
   return self:_post("ns-lookup", { domain = domain })
end

--- IP geolocation lookup.
-- See https://dnsrobot.net/ip-lookup
-- @param ip string IP address
-- @return table Result data
function M:ip_lookup(ip)
   assert(ip and ip ~= "", "ip is required")
   return self:_post("ip-info", { ip = ip })
end

--- HTTP response headers check.
-- See https://dnsrobot.net/http-headers-checker
-- @param url string URL to check
-- @return table Result data
function M:http_headers(url)
   assert(url and url ~= "", "url is required")
   if not url:match("^https?://") then
      url = "https://" .. url
   end
   return self:_post("http-headers", { url = url })
end

--- Port availability check.
-- See https://dnsrobot.net/port-checker
-- @param host string Host
-- @param port number Port number
-- @return table Result data
function M:port_check(host, port)
   assert(host and host ~= "", "host is required")
   assert(port, "port is required")
   local response = {}
   local url = self.base_url .. "/port-check?host=" .. host .. "&port=" .. tostring(port)
   local _, status = http.request({
      url = url,
      sink = ltn12.sink.table(response),
      headers = { ["user-agent"] = USER_AGENT },
   })
   if status ~= 200 then
      return nil, "HTTP " .. tostring(status)
   end
   return cjson.decode(table.concat(response))
end

function M:_post(endpoint, body)
   local json_body = cjson.encode(body)
   local response = {}
   local _, status = http.request({
      url = self.base_url .. "/" .. endpoint,
      method = "POST",
      source = ltn12.source.string(json_body),
      sink = ltn12.sink.table(response),
      headers = {
         ["content-type"] = "application/json",
         ["content-length"] = tostring(#json_body),
         ["user-agent"] = USER_AGENT,
      },
   })
   if status ~= 200 then
      return nil, "HTTP " .. tostring(status) .. ": " .. table.concat(response)
   end
   return cjson.decode(table.concat(response))
end

return M
