# OpenCode Installation and configuration scripts

This document has not been created yet. Below are some notes during initial installation and testing.

## Diagnosing OpenCode connection to Omniroute

> Kept for historical reference. The information below may be superseded.


Connections stopped working after 365 copilot help but this was a false problem. the file format was v1 not v2 so the command below was not necessary:

```powershell
npm install -g @ai-sdk/openai-compatible @ai-sdk/anthropic
```

More importantly why different configuration?

Yes, toolStreaming:false on Anthropic only is valid.

It’s an @ai-sdk/anthropic option, so it has no OpenAI-compatible equivalent. OpenCode has also applied it by default to Copilot, and a later PR proposed extending it to all Anthropic-backed custom providers.
When on, the SDK sends the fine-grained-tool-streaming beta header and injects eager_input_streaming into each tool definition. Strict gateways and proxies (Bedrock proxies, corporate gateways) reject that field, so turning it off is the standard workaround.
The OpenAI route uses standard SSE tool-call deltas, so it needs nothing.
Trade-off: tool arguments arrive in one chunk after a delay instead of streaming. This is mostly noticeable on large file writes.
Test whether you still need it by removing it on one model. If tool calls still work, drop it.

Other observations

Prompt caching: The OpenCode docs say Claude behind an OpenAI-compatible proxy needs compatibility.cacheFormat set, otherwise Anthropic-style cache_control breakpoints aren’t sent. Your OpenAI models lack it, so you likely get no caching there. That could explain some of the slowness. Whether Databricks honours the breakpoints through OmniRoute is untested.
Reasoning field: If the Claude models stream reasoning in a custom field on the OpenAI route, add compatibility.reasoningField. Otherwise it may be dropped.
Why OpenAI works better: Databricks serving is natively OpenAI-style, so that route avoids a Messages-to-Databricks translation in OmniRoute. That’s my inference, not verified. Check OmniRoute logs to see whether /v1/messages requests contain the beta header or eager_input_streaming.
Option placement: I couldn’t confirm that options.toolStreaming is read from the model block in the V2 schema. The fix I found was in the V1 provider path. Verify with the OmniRoute request logs.
Model keys: Keys like "Swc T3 Opus 5.5 OpenAI" are sent as the model ID. They must match the OmniRoute combo or alias names exactly, including case and spaces.

```json

    // Revised SWC protocol comparison harness.
    // Exact model IDs are the OmniRoute combo names currently configured.
    "swc-omniroute-openai": {
      "name": "SWC OmniRoute - OpenAI",
      "package": "@opencode/ai/providers/openai-compatible",
      "settings": {
        "baseURL": "http://localhost:20129/v1",
        "apiKey": "{env:OMNIROUTE_API_KEY}"
      },
      "models": {
        "Swc T1 Haiku 4.5 OpenAI": {
          "name": "SWC T1 Haiku 4.5 - OpenAI"
        },
        "Swc T2 Opus 4.8 OpenAI": {
          "name": "SWC T2 Opus 4.8 - OpenAI"
        },
        "Swc T3 Haiku 5.5 OpenAI": {
          "name": "SWC T3 Haiku 5.5 - OpenAI"
        },
        "Swc T3 Opus 5.5 OpenAI": {
          "name": "SWC T3 Opus 5.5 - OpenAI"
        }
      }
    },

    "swc-omniroute-anthropic": {
      "name": "SWC OmniRoute - Anthropic",
      "package": "@opencode/ai/providers/anthropic",
      "settings": {
        "baseURL": "http://localhost:20129/v1",
        "apiKey": "{env:OMNIROUTE_API_KEY}"
      },
      "models": {
        "Swc T1 Haiku 4.5 Anthropic": {
          "name": "SWC T1 Haiku 4.5 - Anthropic",
          "options": { "toolStreaming": false }
        },
        "Swc T2 Opus 4.8 Anthropic": {
          "name": "SWC T2 Opus 4.8 - Anthropic",
          "options": { "toolStreaming": false }
        },
        "Swc T3 Haiku 5.5 Anthropic": {
          "name": "SWC T3 Haiku 5.5 - Anthropic",
          "options": { "toolStreaming": false }
        },
        "Swc T3 Opus 5.5 Anthropic": {
          "name": "SWC T3 Opus 5.5 - Anthropic",
          "options": { "toolStreaming": false }
        }
      }
    }
```

Claude Desktop recommended changes applied:

Corrected config below. Per the V2 docs, model-level provider options go under settings, not options. Your options.toolStreaming was probably being ignored, so that’s fixed here too.

```json
    "swc-omniroute-openai": {
      "name": "SWC OmniRoute - OpenAI",
      "package": "@opencode/ai/providers/openai-compatible",
      "settings": {
        "baseURL": "http://localhost:20129/v1",
        "apiKey": "{env:OMNIROUTE_API_KEY}"
      },
      // Applies to all models on this provider (all are Claude)
      "compatibility": {
        "cacheFormat": "anthropic",            // sends cache_control breakpoints
        "reasoningField": "reasoning_content"  // verify against OmniRoute's stream
      },
      "models": {
        "Swc T1 Haiku 4.5 OpenAI": {
          "name": "SWC T1 Haiku 4.5 - OpenAI",
          "capabilities": { "reasoning": { "supported": true, "budget": { "min": 1024, "max": 32000 } } }
        },
        "Swc T2 Opus 4.8 OpenAI": {
          "name": "SWC T2 Opus 4.8 - OpenAI",
          "capabilities": { "reasoning": { "supported": true, "effort": ["low", "medium", "high"] } }
        },
        "Swc T3 Haiku 5.5 OpenAI": {
          "name": "SWC T3 Haiku 5.5 - OpenAI",
          "capabilities": { "reasoning": { "supported": true, "effort": ["low", "medium", "high"] } }
        },
        "Swc T3 Opus 5.5 OpenAI": {
          "name": "SWC T3 Opus 5.5 - OpenAI",
          "capabilities": { "reasoning": { "supported": true, "effort": ["low", "medium", "high"] } }
        }
      }
    },

    "swc-omniroute-anthropic": {
      "name": "SWC OmniRoute - Anthropic",
      "package": "@opencode/ai/providers/anthropic",
      "settings": {
        "baseURL": "http://localhost:20129/v1",
        "apiKey": "{env:OMNIROUTE_API_KEY}"
      },
      "models": {
        "Swc T1 Haiku 4.5 Anthropic": {
          "name": "SWC T1 Haiku 4.5 - Anthropic",
          "settings": { "toolStreaming": false },
          "capabilities": { "reasoning": { "supported": true, "budget": { "min": 1024, "max": 32000 } } }
        },
        "Swc T2 Opus 4.8 Anthropic": {
          "name": "SWC T2 Opus 4.8 - Anthropic",
          "settings": { "toolStreaming": false },
          "capabilities": { "reasoning": { "supported": true, "effort": ["low", "medium", "high"] } }
        },
        "Swc T3 Haiku 5.5 Anthropic": {
          "name": "SWC T3 Haiku 5.5 - Anthropic",
          "settings": { "toolStreaming": false },
          "capabilities": { "reasoning": { "supported": true, "effort": ["low", "medium", "high"] } }
        },
        "Swc T3 Opus 5.5 Anthropic": {
          "name": "SWC T3 Opus 5.5 - Anthropic",
          "settings": { "toolStreaming": false },
          "capabilities": { "reasoning": { "supported": true, "effort": ["low", "medium", "high"] } }
        }
      }
    }
    ```

   Notes

Caching: cacheFormat: "anthropic" fixes the OpenAI route. The Anthropic route places breakpoints automatically, so it needs nothing.
Reasoning on the OpenAI route: reasoningField is read only by the OpenAI-compatible route. Unset, OpenCode already auto-detects the field and falls back to reasoning_content. Setting it also forces the field onto prior assistant messages. If OmniRoute emits a different field name, change the value.
Reasoning on the Anthropic route: reasoningField doesn’t apply there. The capabilities.reasoning blocks are what create the reasoning variants (#high etc.). Your model IDs aren’t in the catalog, so none existed before.
Reasoning levels: The effort and budget values are my guesses. Haiku 4.5 gets a token budget and the others get effort levels, so adjust them to what Databricks actually accepts.
Verify in OmniRoute logs:
cache_control appears in OpenAI-route request bodies.
Reasoning deltas arrive in the field you set.
No eager_input_streaming appears on the Anthropic route.

TODO: Check what changes Omniroute makes.
