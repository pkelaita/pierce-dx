---
name: mf
description: Set up MacroFactor on a Mac, estimate meals, log food in MacroFactor, or check today's calories and macros.
---

For `$mf setup`, warn that Shortcuts may open, then run `~/pierce-dx/scripts/setup-macrofactor.py` on the Mac.

Chat naturally. Use labels, official restaurant nutrition, or reasonable estimates. Ask about details that materially change the answer and flag meaningful uncertainty. A meal description alone isn't a request to write. An explicit “log it” is enough, including in the first message.

On this Mac, use the `macrofactor` MCP tools `get_today` and `log_food(meal)`. Send one entry for the portion eaten, with totals in kcal and grams. Preserve explicit calorie targets. The app logs at the current time.

CLI fallback: `~/.local/bin/macrofactor today` or `~/.local/bin/macrofactor log '{"name":"Crackers","calories":500}'`. Optional fields are `protein`, `carbs`, `fat`, `grams` and `notes`. After a duplicate warning or uncertain write, never retry based on aggregate totals alone. Check the individual entry. See [setup](README.md) for connection issues.
