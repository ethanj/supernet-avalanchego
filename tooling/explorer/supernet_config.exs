# SuperNet Custom Configuration
import Config

# KV Precompile Configuration
config :block_scout_web, :kv_precompile,
  address: "0x0300000000000000000000000000000000000001",
  enabled: true,
  functions: %{
    "0x4ed3885e" => "set(bytes32,bytes)",
    "0x21f8a721" => "get(bytes32)",
    "0xf6a3d24e" => "exists(bytes32)",
    "0x60fe47b1" => "delete(bytes32)",
    "0x4622ab03" => "keys()"
  },
  events: %{
    "0x1a2a22cb" => "KeySet(bytes32,bytes32,address)",
    "0x2a2a22cb" => "KeyDeleted(bytes32,address)"
  }

# Custom branding
config :block_scout_web, :chain,
  logo: "/images/supernet_logo.svg",
  logo_footer: "/images/supernet_logo_footer.svg",
  logo_text: "SuperNet Explorer"

# Enhanced features
config :block_scout_web, :features,
  precompile_detection: true,
  kv_precompile_ui: true,
  custom_styling: true
