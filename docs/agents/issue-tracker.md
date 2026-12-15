# Issue tracker: Local Markdown

Issues and specs for this repo live as markdown files in `.scratch/`.

## Conventions

- One spec per directory: `.scratch/<spec-slug>/`
- Its goal is `.scratch/<spec-slug>/spec.md`. `.scratch/inbox/` is a spec with no spec.md, for small work
- `.scratch/backlog.md` ranks the specs, one line each, most important first
- Implementation issues are one file per ticket at `.scratch/<spec-slug>/issues/<NN>-<slug>.md`, numbered from `01`, never a single combined tickets file
- Triage state is recorded as a `Status:` line near the top of each issue file (see `triage-labels.md` for the role strings)
- A new spec and a new inbox ticket start at `needs-triage`, in the Board's Triage column. Accepting one sets `needs-solution`, not `ready-for-agent`. An inbox ticket alone can also be set to `needs-solution` and `needs-sizing`, which put it in Waiting for design and Waiting for sizing; the project manager's sizing sets it to `ready-for-agent`
- A ticket is `resolved` when it lands on main, `shipped` after a ship includes it, and `released` once it goes out in a release
- Comments and conversation history append to the bottom of the file under a `## Comments` heading
- Make specs and tickets, and change their Status, Size, comments and rank, through proj commands, not by hand:
  - `proj spec new <spec> <title> <body|->` and `proj spec status <spec> <status>`
  - `proj ticket new <spec> <title> [--blocked-by NN,...] [--type t] <body|->`, `proj ticket size <file> S|M|L <reason>`, `proj ticket status <file> <status>` and `proj ticket comment <file> <text|->`
  - `proj rank <spec> <position> [--why <text>]` and `proj rank --intake <spec> <stage>`

## When a skill says "publish to the issue tracker"

A spec: `proj spec new <spec-slug> <title> <body>`. A ticket: `proj ticket new <spec-slug> <title> --blocked-by <NN,...> <body>`, one per ticket, in blocking order. `-` in place of the body reads it from stdin.

## When a skill says "fetch the relevant ticket"

Read the file at the referenced path, or print it with `proj ticket show <file>`. The user will normally pass the path or the issue number directly.

## Wayfinding operations

Used by `/wayfinder`. The **map** is a file with one **child** file per ticket.

- **Map**: `.scratch/<effort>/map.md` (the Notes / Decisions-so-far / Fog body).
- **Child ticket**: `.scratch/<effort>/issues/NN-<slug>.md`, numbered from `01`, with the question in the body. A `Type:` line records the ticket type (`research`/`prototype`/`grilling`/`task`); a `Status:` line records `claimed`/`resolved`.
- **Blocking**: a `Blocked by: NN, <spec> NN` line near the top, nothing else on it. `NN` is a ticket in the same spec, `<spec> NN` one in another spec of the same repo, like `sandbox-isolation 03`. A ticket is unblocked when every file it lists is `resolved` on main.
- **Frontier**: scan `.scratch/<effort>/issues/` for files that are open, unblocked, and unclaimed; first by number wins.
- **Claim**: `proj ticket status <file> claimed` before any work.
- **Resolve**: append the answer under an `## Answer` heading, run `proj ticket status <file> resolved`, then append a context pointer (gist + link) to the map's Decisions-so-far in `map.md`.
