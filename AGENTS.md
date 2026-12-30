# Live API use

Keep tests offline by default. Before any live model or embedding calls,
paid test, or deployment, obtain explicit user approval for that specific
exercise. First show the resource and deployment, request count, token
assumptions, retry allowance, arithmetic, estimated total cost and currency,
and the dated pricing source with a link. Use applicable Azure rates.
If a rate is unavailable, explain what is missing and defer the call.
Re-estimate and ask again if the scope or cost changes. Never print keys.

The proposed test deployment is gpt-5.4-nano. GitHub Actions uses the
AZURE_OPENAI_API_KEY repository secret. Never run a live smoke test
automatically on push or pull request.
