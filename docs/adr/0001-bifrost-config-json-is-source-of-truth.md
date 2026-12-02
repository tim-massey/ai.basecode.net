# Bifrost's config.json is the only source of truth

Bifrost can be configured through its web UI (stored in its database) or through `config.json`. We run it with `source_of_truth: "config.json"`, rendered from this repo and re-applied on every start, so that **Providers**, **Provider Keys**, **Virtual Keys**, budgets and rate limits all change through a reviewed commit. Any edit made in the UI is overwritten on the next restart. The UI is for viewing logs and usage only.
