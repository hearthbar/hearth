# Agent models

Each row gives the model, effort and fallback model for one kind of agent.
The agent on main passes the model to `claude --model` in `hc run`.
Bare `proj` starts the agent on main on the `main` row's model.

| Agent       | Model             | Effort | Fallback        |
| ----------- | ----------------- | ------ | --------------- |
| tester      | claude-sonnet-5-5 | medium | claude-opus-5-5 |
| main        | claude-opus-5-5   | medium |                 |
| reviewer    | claude-opus-5-5   | high   |                 |
| feature     | claude-opus-5-5   | high   |                 |

The `reviewer` row is for the reviewing developer, which reviews, checks and lands a ticket.
The `feature` row is for the worktree agents the agent on main starts.
Use full model ids, not aliases like `sonnet`, so a change of model is a change to this file.
Effort is one of low, medium, high, xhigh or max.
