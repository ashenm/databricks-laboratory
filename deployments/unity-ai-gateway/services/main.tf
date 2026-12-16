locals {
  whitelist_models = toset(jsondecode(data.external.whitelist_models.result.models))

  guardrails = {
    hallucination = {
      policy = "HALLUCINATION"
      phases = ["POST_CALL"]
    }
    jailbreak = {
      policy = "JAILBREAK"
      phases = ["PRE_CALL"]
    }
    unsafe-content = {
      policy = "UNSAFE_CONTENT"
      phases = ["PRE_CALL", "POST_CALL"]
    }
  }
}

resource "databricks_ai_gateway_model_service" "whitelist_models" {
  for_each         = local.whitelist_models
  parent           = "schemas/${data.databricks_schema.whitelist_models.id}"
  model_service_id = each.key

  config = {
    inference_table = {
      parent            = "schemas/${data.databricks_schema.whitelist_models.id}"
      table_name_prefix = replace(each.key, "-", "_")
    }
    routing = {
      destinations = [
        {
          name               = "primary"
          destination_type   = "DESTINATION_TYPE_PAY_PER_TOKEN_FOUNDATION_MODEL"
          traffic_percentage = 100
          pay_per_token_config = {
            model = "models/system.ai.${each.key}"
          }
        }
      ]
    }
  }
}

resource "databricks_policy_info" "whitelist_models" {
  for_each = { for combination in setproduct(local.whitelist_models, keys(local.guardrails)) : join("-", combination) => {
    model     = combination[0]
    guardrail = combination[1]
  } }

  name                  = each.value.guardrail
  for_securable_type    = "MODEL_SERVICE"
  on_securable_type     = "MODEL_SERVICE"
  policy_type           = "POLICY_TYPE_SERVICE"
  on_securable_fullname = trimprefix(databricks_ai_gateway_model_service.whitelist_models[each.value.model].name, "model-services/")
  to_principals         = ["account users"]

  service = {
    builtin = {
      llm_judge = {
        guardrail          = local.guardrails[each.value.guardrail].policy
        model_service_name = "model-services/system.ai.gemini-3-5-flash"
      }
    }

    mode   = "ENFORCE"
    phases = local.guardrails[each.value.guardrail].phases
  }
}

data "databricks_schema" "whitelist_models" {
  name = var.schema
}

data "external" "whitelist_models" {
  program = ["python3", "${path.module}/externals/get-whitelist-models.py"]

  query = {
    host = data.databricks_current_user.current.workspace_url
  }
}

data "databricks_current_user" "current" {}
