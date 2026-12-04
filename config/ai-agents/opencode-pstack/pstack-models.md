# pstack model configuration for OpenCode. It stands in for the `pstack-models.mdc` rule (`~/.cursor/rules/pstack-models.mdc`) that pstack skills read.
# One line per role. Values are OpenCode model IDs (`provider/model#variant`): pass one as the `model` argument of the `subagent` tool as is.
# A pstack skill's own default is a Cursor slug such as `claude-opus-5-5-xhigh-fast`, which is not an OpenCode model ID. If a role's line is missing, omit `model`.
# `inherit-parent` or `auto` as a value: the role runs on the parent chat model (omit `model`). Alias entries in a panel list still count toward its fan-out.
# defaults: 3
# budget: large (xhigh)
feature, refactoring: anthropic/claude-opus-5-5#xhigh
bug-fix: anthropic/claude-opus-5-5#xhigh
perf-issue: anthropic/claude-opus-5-5#xhigh
hillclimb: anthropic/claude-opus-5-5#xhigh
judgment and prose: anthropic/claude-opus-5-5#xhigh
arena runners: anthropic/claude-fable-5-2#high, anthropic/claude-opus-5-5#high, inherit-parent
arena cross-judge pool: anthropic/claude-opus-5-5#high, inherit-parent
swarm workers: anthropic/claude-opus-5-5#high
interrogate reviewers: anthropic/claude-fable-5-2#high, anthropic/claude-opus-5-5#high, inherit-parent
