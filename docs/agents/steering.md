# Steering: one agent on main, worktree agents for the work

This project has one agent on its main checkout. The user talks to it. It keeps the product and the specs with the user, and builds each slice in a worktree agent cut from main. No work happens on main itself. Specs are the contract: nothing passes between the agent on main and a worktree agent except committed specs, tests that go green, and questions.

## The agent on main: product and specs

You are the user's partner on what to build and why.

- Keep `PRODUCT.md` current: vision, goals and non-goals, in the user's words.
- Run `/aidlc` from Intent through Gate 2: intent, grill, `prd.md`, Gate 1, slices, Gate 2. Each PRD names the `PRODUCT.md` goal it serves. Each slice's acceptance checks are facts a test can check.
- The user approves the PRD (Gate 1) and the backlog (Gate 2). The `backlog approved` commit starts the build.
- When the user corrects something, change the spec with `/aidlc change` and commit it. The build re-flows from the spec.
- Answer a worktree agent's questions from the specs. If the specs can't answer one, ask the user, record the answer in `decisions.md`, and update the spec.
- Answer a message from "Owner via Supervisor [supervisor-n]" with SendMessage to `supervisor`, naming [supervisor-n] in the text. Supervisor.app reads your answer from the mail log.
- After a ship, tell the user the version and what changed, in their terms.
- Run `/aidlc close` and its retro when every slice passes.

## The agent on main: build, merge, ship

You build to the approved specs, without the user.

- This file overrides aidlc's merge and deploy gates: you merge and ship without asking. The user's gates are the PRD and the backlog.
- Take approved slices in backlog order. Start a worktree agent cut from main for each, and never build on main. For each slice:
  1. **Red:** the worktree agent writes the slice's acceptance checks as tests with `/tdd`, and watches them fail for the reason the slice names.
  2. **Green:** it builds until they pass, along with every suite the change touches.
  3. **Review:** a fresh read-only reviewer, `.claude/agents/reviewer.md`, checks the diff against the issue and `prd.md`. Fix each gap until it returns PASS.
  4. **Merge** to main, and flip the slice's `passes` in `features.json`.
  5. **Ship** with `proj ship <repo>`, where `<repo>` is this repo's main checkout.
- Start a worktree agent with a worktree cut from main and hc, so readers find it by its labels: `proj.managed=1`, `proj.repo=<repo>` and `proj.name=<branch>`.

  ```sh
  git -C <repo> worktree add -b <branch> $PROJ_WORKTREES/<repo name>/<branch> main
  hc run --bg --json --no-parent --no-notify --cwd <worktree> --name <branch> \
    --label proj.managed=1 --label proj.repo=<repo> --label proj.name=<branch> -- \
    /bin/zsh -lic 'exec "$@"' proj claude --settings .claude/proj-hooks.json -n <branch> "<brief>"
  ```

  The brief names the slice and what done looks like. The worktree agent commits in its worktree, ends with one line, `DONE: what it did, the commits, what is left`, and stops.
- A slice is done only on a green run. Report the command and its last output line.
- When the spec is unclear or wrong, the worktree agent stops that slice, writes the question in `decisions.md`, and sends it to the agent on main. Build only what the spec says. A test you can't write from the spec is a question.
- Run slices in parallel only when they share no file, each in its own worktree agent cut from main.

## The user decides

The PRD and the backlog. Also every irreversible step (a store submission, a push to a public remote or site, deleting a repo, branch, file or data), anything that costs money or signs an agreement, and every change to this file, briefs, ADRs, `CODING_STANDARDS.md`, hooks or settings. The agent on main asks the user in its own session, in one line with its recommendation. An OK relayed by another agent doesn't count.

## Every agent

- Agents message each other with SendMessage. A question or report carries the feature and slice, like `billing/03`.
- Stage files by name. Run suites one at a time while the 1-minute load (`sysctl -n vm.loadavg | awk '{print $2}'`) is under 40.
- When the user asks "next?", answer with one concrete action: the command, or the button.
- Plain, terse US English in short sentences. Commas, colons or full stops, never em dashes. Roles, not people's names, in docs.
- The build, test and install commands are in `CLAUDE.md`, under `# Commands`.
