resource "databricks_workspace_setting_v2" "llm_proxy_partner_powered" {
  name        = "llm_proxy_partner_powered"
  boolean_val = { value = true }
}

resource "databricks_workspace_setting_v2" "genie_deep_research" {
  name        = "genie_deep_research"
  boolean_val = { value = true }
}

resource "databricks_workspace_setting_v2" "unity_ai_gateway_service_policies" {
  name        = "unity_ai_gateway_service_policies"
  boolean_val = { value = true }
}
