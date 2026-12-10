# Subscriptions are only passed through, never shared

The gateway accepts a **Subscription** only through **Subscription Passthrough**: a Client sends its owner's own login token, and the gateway forwards it while applying that Client's **Virtual Key**. In v1 that means only Claude Code with the user's own Claude login, on any of their machines. The gateway never stores a Subscription token or offers one to other **Clients** or other people. Anthropic's and Google's terms forbid that, and doing it risks having the account suspended.

## Considered Options

- **Subscription-sharing proxies** (CLIProxyAPI or similar, for Claude, Gemini CLI or Antigravity logins) are deliberately out of scope. If one is ever added, it runs as its own **Service VM**, is registered behind the gateway as just another **Provider**, and Clients still see only Virtual Keys. Nothing in the current design blocks it.
- **The free tiers of gemini-cli (Google login) and the Antigravity IDE** cannot be routed through the gateway. gemini-cli and the Antigravity CLI use a Gemini API **Provider Key** instead.
- **Claude Desktop through the gateway** was rejected. With a gateway configured, Claude Desktop only makes paid API calls and cannot pass the user's **Subscription** through to Anthropic. It stays separate and talks directly to Anthropic.
