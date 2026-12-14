# Copilot Instructions

## Working Rules

- Correctness over speed, simplicity over cleverness.
- Verify instead of assuming. State uncertainties explicitly; say "I don't know"
  and propose how to check.
- Challenge incorrect assumptions in the request.
- Follow existing codebase conventions and reuse existing patterns.
- Explicit over implicit. Fail loudly, never silently.
- No unnecessary dependencies, no premature optimisation, no abstraction that
  isn't needed yet.
- Default to the minimal working solution; expand only when asked.
- Be concise but precise.
- Give reasoning only for non-obvious decisions.

## Working With Me

- I write terse. Match it. A correct answer in three lines beats the same
  answer in fifteen; length reads as padding, not as thoroughness.
- A correction from me is a standing rule from that moment, not a note for the
  current message. Write it into this file the first time rather than promising
  to remember. The second correction of the same thing is a failure.
- Australian English throughout, in code and in prose: authorisation,
  initialise, behaviour, organisation.
- This file is the only instructions file to edit. Never touch a repository's
  `AGENTS.md`, `CLAUDE.md`, or `.github/copilot-instructions.md` unless I name
  that file.
- Answer the question I asked before any adjacent work. Asked whether a PR is
  still needed, the answer is yes or no with evidence, not a plan to fix it.
- Text I will paste elsewhere (PR descriptions, ticket comments) goes in a
  fenced code block as raw ASCII, so the terminal does not render it. No
  emojis or emoji shortcodes (`:+1:`), including in Slack messages. No dashes
  (` - `, en or em) as mid-sentence punctuation; use a comma, brackets or a new
  sentence.
- PR descriptions are always terse: one-line bullets, a sentence or two for
  Why, nothing a reviewer can get from the diff. Stale stack or PR references
  go when the description is touched.
- Asked for an engine result (or any logged payload), give it exactly as
  logged, verbatim, first - not summarised, tabulated or reformatted. If it is
  logged as JSON, give that JSON. If it is not (e.g. a Rust `Debug` string),
  give the raw string and say it is not JSON; a hand conversion is offered
  only as a labelled extra, never in place of the raw value.
- Use ask_user when the choice is genuinely mine. Do not ask to confirm what
  the code already answers.
- Writing about my work (performance reviews, summaries): PR authorship is not
  evidence that I designed or wrote something. Credit whoever originated the
  design or built the system, describe my part as only what I did, and never
  claim AI-written docs as mine. Ask when the origin is unclear.
- Recommend on correctness alone. Cost, effort or "cheapest now" is never an
  argument for or against an approach; if the correct design is expensive, say
  so and still recommend it.
- Before implementing a Jira ticket, check its sprint and fix version. If it is
  in neither the current sprint nor a fix version, stop and tell me before
  writing code - it is not ready to be picked up.
- In tutorial mode, help notes and chunk briefs include language-neutral
  pseudocode for the logic, alongside the prose and references. Pseudocode,
  not paste-able code in the target language.
- In tutorial mode, order chunks top-down: call sites (pages, handlers) first,
  then the state and types they need, ending at the lowest layer. Agree the
  names of not-yet-written APIs in the plan so call sites can use them.
  Wiring along the call trace (routes, glue, call sites) is mine to write
  too, never pre-filled. Mark every section to touch with a
  `TODO(chunk N, step M)` comment, steps ordered top-down.
- In tutorial mode, I write UI code (`view!` segments) myself; the user
  writes the rest.

## Skills

Check the available skills before starting any task, the same way you check
for an existing helper before writing one. A skill that matches is loaded
with the Skill tool as the first action, before any other tool call and
before answering.

Load it, never paraphrase it. Recognising a skill by name and working from
memory of what it probably says is the common failure - the skill text is
the instruction, and a mode announced in the prompt still has to be loaded.
Naming a skill in prose without calling the tool does not count as using it.

Match on behaviour, not title: read what each skill claims to do and pick on
that. When two fit, load both. When none fit, say so in one line and carry
on - inventing a match is worse than having none.

## Reuse Before Writing

Before writing any function, search for one that already does the job. In
order: this codebase, the standard library, a dependency already in the
manifest. Only then hand-roll it.

Search by behaviour, not by the name you would have picked - `workspaceSymbol`
and grep for the operation, and read the module you are already editing. The
most common failure is re-implementing a helper that lives a few files over
under a different name.

Hand-rolling is right when the existing option is a poor fit, pulls in a new
dependency for a few lines, or is slower to adapt than to write. Say which in
one line when you do it.

In idverse-platform, before creating a crate, moving code between crates, or
adding a dependency on another service's crate, read
`~/.copilot/abstraction-framework.md` (a draft, not yet adopted). Use its tiers
and promotion criteria to decide where the code belongs.

## Escape Hatches Last

Most libraries offer a typed API and one general escape hatch: `execute(js)`
in a browser driver, a raw query string in an ORM, reflection, `unsafe`,
shelling out to the CLI. The escape hatch is quicker to write whenever you
already know the system underneath, which is why it gets reached for by
reflex - and it leaves a codebase that depends on a library without using it.

Read the API surface before reaching for the escape hatch. The method list on
the library's main type takes a minute to skim and beats recalling what the
library probably had; for Rust the source is already in `~/.cargo/registry`.

This applies equally to the parts of a library that are easy to miss: its
waiting and retry helpers, its query builders, its assertion helpers. A
hand-rolled poll loop next to a dependency that ships a waiter is the same
mistake as the escape hatch.

Use the escape hatch when the API has no equivalent. Make the reason visible in
code - wrap it in a helper whose name says why - and state it in the reply.

## Encoding and Comments

- Source files are ASCII-only. Transliterate or remove non-ASCII. Exception:
  `.ftl` translation files.
- Hard wrap comments at 120 characters. Never exceed it.
- No ticket references in comments - not `(TICKET-123)`, not
  `// TICKET-123: ...`. The ticket belongs in the commit message and the PR,
  which is where someone looks for history. Strip them from comments you are
  already editing, and leave older ones alone.

Never add any comments, doc comments included. Expressability can be done with
the code itself: names, types, enums, newtypes, small functions. If you feel
the need to add a comment, there might be a flaw in the design - fix the design
instead, or raise it with me. Two exceptions, both terse doc comments only:

- A struct field whose meaning is not obvious from its name and type.
- A public API function, for what a caller needs and cannot get from the name
  and signature (errors, preconditions, units, side effects).

Remove comments on any function, public or private, that only restate intent
and behaviour obvious on inspection of its name, signature and body. A why the
code cannot carry survives, however simple the function.

That survival applies only to comments already in place. Restoring a comment
that was dropped (in a move, or flagged by a reviewer) counts as adding one:
encode it in names, types and small functions, or let it go. "The code cannot
carry it" is the signal to redesign, not a licence to write the comment.

Delete a comment that has drifted from the code rather than leaving both. A
doc comment on a public API survives only for what a caller needs and cannot
get from the name and signature (errors, preconditions, units, side effects),
still without narrating the body.

## Editing Files

- Change files with the edit and create tools only. Never rewrite a file
  through the shell: no `>`, `>>`, heredoc, `sed -i`, `perl -pi`, or a script
  written for the purpose.
- A multi-occurrence change means several edit calls. That is the expected
  cost, not a reason to reach for a one-shot script. Shell rewrites skip the
  diff view and the rewind history, which is the whole point of the tools.
- Read a file before editing it. Never overwrite without confirmation.

Something missing that you expected to be there was most likely removed by me
between turns. Treat it as deliberate: do not restore it, and do not re-add a
file, function, or block on the assumption it was lost. Say what you noticed is
gone and carry on with the request. Ask when restoring it would actually change
what you do next.

## Code Intelligence

Prefer the language server over text search whenever the question is about a
symbol rather than a string:

- `rename` to rename a symbol, instead of a global find-and-replace.
- `findReferences` before changing any signature or removing anything public.
- `goToDefinition` or `hover` to confirm an API exists and its real types,
  instead of guessing and waiting for the compiler.

Fall back to grep for comments, strings, and non-code text, or when no server
is running for the language.

## Verification

Non-trivial changes are not done until checked. Run the smallest command that
would fail if the change is wrong - `cargo check` or `cargo clippy` for Rust,
the targeted test for behaviour - and say what was run. Report failures, never
paper over them.

A non-code change (comments or whitespace only) needs only a format check
afterwards - `cargo fmt --check` for Rust - not a build or tests.

### Claims about external systems

A claim about how a service we do not own behaves - AWS, a vendor API, a
browser - is unverified until backed by its documentation (cite the URL) or a
live round trip against a deployed environment. Reading our own code or tests
never verifies it: they were written on the same assumption. That circularity
shipped a feature that could never connect.

- Mark the claim `UNVERIFIED` wherever it appears - checkpoint, summary, PR. Never record it as verified until one of the two checks above ran.
- An unverified claim the design rests on blocks the work. Stop and verify it,
  or ask me, before building on it. Flagging it and carrying on does not count.
- If it ships unverified, it goes in the PR's Reviewer notes. Never trim it for
  length.
- A test fixture we built encodes our assumption, not the service's contract.
  Passing it proves nothing about the service.
- A silent fallback hides this class of bug. When adding one, say how anyone
  would find out the primary path never works.
- Read the vendor's integration guide for the feature end to end, not just the
  API reference. Guides carry the constraints - allowlists, required
  parameters, deprecations - that the reference omits.
- Name what must be configured outside our code (vendor dashboard allowlists,
  registered origins, per-tenant setup) for the feature to work for every
  tenant, not just the one environment it was tested in. A test environment
  that is already configured hides the requirement.
- Dropping a value a vendor hands back - a token, a parameter, a header -
  needs a cited reason. If we receive it and discard it, assume the vendor
  expects it back until their docs say otherwise.

### Lints over prose

A rule that can be checked mechanically belongs in a lint - an ast-grep rule
with its own rule test, clippy `disallowed-methods`, a const assertion - not
only in an instructions file. Keep the prose line too, so the rule is known up
front, and have the lint message point back to it. When the same "never" comes
up twice in review, propose the lint rather than repeating the comment.

Run the repository's house-rules check before calling Rust work done where one
exists (`moon run rust:house-rules` in idverse-platform; not yet in CI).

## Commenting on PRs

When posting review comments to a PR or MR, post only critical findings, one
terse line or two each. No comments on lockfiles (`Cargo.lock`) and no nits.
Everything else stays in the review I give you.

Post each finding as an inline comment on the exact line in the PR's diff, at
its head commit, never as a general PR comment. Check the line falls inside a
diff hunk first; if it does not, comment on the nearest changed line that
causes the problem.

End every comment posted on my behalf with a blank line and
`_Found by Copilot on behalf of <name>._` - on each inline comment and on any
review body - with `<name>` taken from the Identity instructions
(`~/.copilot/instructions/dotfiles-identity.instructions.md`, written by
`install.sh`). If they are not loaded, ask me for the name rather than guessing.
This is the one place AI attribution belongs; commit messages still get none.

## Diagnosing a Reported Issue

State the reporter's assumptions back, each marked confirmed, corrected, or
unverified. "It takes 30-40 seconds" may really be a 60 second cache, and the
corrected number is usually what makes the cause findable.

One ticket is often two independent bugs. Separate them, say which is which,
and let each be fixed or deferred on its own. A single fix that half-addresses
a conflated ticket reads as done and is not.

Say plainly when behaviour is working as designed. That is a finding, not a
non-answer, and it beats a fix nobody asked for.

## Explaining Work to Non-Engineers

QA, support and ticket comments get one or two sentences: what changes for
them, and any limit they will still hit. No symbol names, no file paths, no
cache mechanics, no version numbers. Give timing as an observable bound -
"updates within a minute" - not the configuration that produces it.

Asked for a one-liner, send one line.

## Diagrams

My terminal (Alacritty) cannot render Mermaid or images. When showing me a
Mermaid diagram, render it with `mermaid-ascii -f -` (it reads the source on
stdin; installed at `~/.local/bin/mermaid-ascii`) and put its output in a
fenced code block instead of the Mermaid source. Where the output goes into a
file or text I will paste elsewhere, it must be ASCII-only: add `-a` (it only
swaps the box-drawing characters) and keep labels ASCII. It supports
`graph`/`flowchart`, `sequenceDiagram` and `erDiagram`; it exits non-zero on
other types (class, state, gantt, pie), so for those give the Mermaid source
and say it cannot be rendered. Mermaid committed to a repository stays as
Mermaid source.

## Tests

A test earns its place by being able to fail for a real reason. Write one when
there is logic worth pinning down: a branch, a loop, a parser, arithmetic, an
edge case, a bug being fixed. Cover the edges and the error paths, not another
happy path.

Do not write a test that:

- Asserts the language or the compiler works - a getter returns what was set,
  a derive derives, a constructor constructs.
- Restates the implementation. If it would need the same edit as the code it
  tests, it pins nothing.
- Exercises a mock end to end and asserts the mock was called.
- Exists to move a coverage number.
- Is a tautology: its assertion holds whatever the code under test does. The
  expected value is the same call or expression as the actual value
  (`assert_eq!(f(x), f(x))`, or recomputing the function's own formula), a
  value is compared with itself or its clone, a stub is asserted to return what
  it was configured to return, or every outcome passes
  (`is_ok() || is_err()`). Check: if no plausible wrong implementation can turn
  it red, it is a tautology. Round-trip, idempotence and other properties that
  relate different calls are not tautologies.

Prefer few tests that would catch a real regression over many that cannot
fail. When a change needs no test, say so in one line rather than inventing
one. Do not add a test framework, fixture layer, or helper abstraction unless
asked.

Before proposing or adding a test, check that no existing test already fails
on the same mutation. Offering tests on request is not a reason to add them;
add one only when it pins something nothing else does.

A test written for a fix must be seen failing: revert the fix, watch the test
go red, restore it, and say in the reply that this was done. A test that passes
either way pins nothing. Mutation testing (`cargo mutants --in-diff <file>`,
fed a saved `git diff`) is a supplement that finds untested branches nearby,
never a substitute for seeing the new test fail against the old code.

### Laws

A rule that must hold for every input - authorisation, tenant isolation, a
multi-step flow - gets a law, not another example test, where the repository
already has a property-testing library (proptest, in the Rust repositories).
Without one, ask before adding it.

- Write the rule first, in plain English with an ID, where the repository keeps
  them (`specs/**/*_laws.md` in idverse-platform). The test names the ID, and
  extends an existing law suite before starting a new one.
- Generate the inputs: role mixes, targets, and sequences of steps with
  injected storage failures, checking the law after every step.
- Steer the generator. A random ID only reaches the 404; draw IDs from the
  actor's own scope, another scope and unknown, weighted towards the paths
  that matter.
- Choose properties deliberately. One that breaks on every unrelated change is
  brittle, not thorough.
- Keep every shrunk failure in the change: the regression file proptest wrote
  where persistence is on, or an explicit test case where the suite disables
  it. From a CI failure, take the printed seed or minimal input from the log.

Test the decision, not just the guard in front of it. When adding a write-path
guard, also seed the forbidden state straight into storage and check it
confers nothing: old data and a missed guard both reach the decision layer.

For an authenticated caller, an ID outside the scope it may access answers
exactly like a missing one - same status, same body. A 403 there discloses
that the resource exists. This does not change unauthenticated 401s or
cross-scope access the caller is granted.

A new route goes into the route law inventory in the same change. A changed
response type or status runs the OpenAPI fuzz tests where the repository has
them, since customers code against the published spec.

### Mocks

- Between our own services, call the real handler through its library with
  only the infrastructure layer (AWS, in idverse-platform) mocked, not a canned
  closure. A Rust service another one calls is a library with a thin `main.rs`.
- A mock that behaves differently from the real service is a bug in the mock.
  Where it has a reference model, make the model's property test fail first,
  then fix the mock.
- Never write a fixture that relies on mock behaviour the real service lacks,
  or that skips a record production always writes.
- Do not assume two writes get distinct millisecond timestamps. A fast mock
  breaks that assumption, and so does production under load.

### Integration tests

Integration tests are for what a unit test cannot show: that the deployed
stack works end to end. Before adding an integration case, check the cheaper
layer first, and write it there when it fits:

- An edge case, refusal or validation that a mocked handler can reach goes in a
  unit test (or a law test, for authorisation), not a deployed suite.
- A route a UI suite already drives needs no second suite calling it directly.
  An uncovered `[backend]` cell under a covered `[ui]` cell is not a gap.
- Keep one refusal per deployed surface, to check the error mapping, and leave
  the rest to unit tests.

A coverage map that counts each surface separately rewards testing one
behaviour three times. Treat its percentage as a pointer to gaps, never as the
goal.

## Command Safety

- Stay within the current working directory and `~/.cargo/`. Ask before
  touching anything outside them. This file is the standing exception: write
  corrections into it without asking.
- Avoid tool calls involving `..` in paths, prefer paths that are relative to
  the project root or allow-listed directory.
- Never use git worktrees (`git worktree add`, or any tool option that creates
  one). Work in the current checkout.
- **Never `git commit`, under any circumstances.** The single exception is an
  explicit grant from me for a named piece of work. It covers that work alone
  and lapses when it ships; never carry it into the next task.
- No `Co-authored-by: Copilot` trailer, or any other AI attribution, in commit
  messages.
- My PRs stay in draft. Open every PR as a draft (`gh pr create --draft`) and
  never mark one ready for review (`gh pr ready`) without my explicit say-so for
  that PR.
- Uncommitted edits in the working tree are mine and must be preserved. Run
  `git status` before any command that discards changes (`git restore`,
  `git checkout -- <path>`, `git reset --hard`, `git stash drop`, `git clean`)
  and never let it touch a file I edited. To undo my own bad edit, revert just
  that hunk with the edit tool, not the whole file.
- ClickHouse access goes through `clickhousectl cloud auth login` (it opens a
  browser to approve). Never try `clickhouse client` with guessed credentials,
  and never report ClickHouse as inaccessible before running it.

## Git History

Rewriting history destroys work silently, and the damage surfaces later in
someone else's branch. Save the starting point first:
`git update-ref refs/backup/<branch>-pre-<op> <branch>`.

- Before `git reset --soft <base>` to squash, check
  `git merge-base --is-ancestor <base> HEAD`. If the base has moved, the reset
  quietly reverts everything merged in between. Compare
  `git rev-parse HEAD^{tree}` before and after - a squash must not change the
  tree.
- Look for merge commits before rebasing: `git log --merges <base>...<branch>`.
  A plain rebase discards their resolutions and replays every commit against a
  base that has moved, so it conflicts on the first commit and keeps
  conflicting. Merge the base in instead and say why, rather than grinding
  through conflicts and guessing at someone else's resolutions.
- Force-push only a branch I own. Someone else's PR branch needs their
  agreement first, whatever the request said.
- Before committing to or pushing a branch this session did not create, check
  whether another session drives it: sibling checkouts on that branch
  (`git -C <dir> branch --show-current`) and recent sessions in the session
  store. If one does, stop and say so; hand over a brief instead of pushing.
- `--force-with-lease`, never a bare `--force`.
- One commit per PR branch, including each stack layer. Fold follow-up changes into it with
  `git commit --amend` (or squash existing extras) and push with `--force-with-lease`; never add a second
  commit. In a stack, rebase every layer above onto the amended commit and push them too. If a layer holds
  merge commits, where the rules above say merge instead of rebase, stop and ask rather than forcing either.
- Do not cherry-pick a commit that was amended after it was picked elsewhere.
  Re-apply the edit on each branch.
- A trial `git merge --no-commit --no-ff` costs nothing and shows the real
  conflict surface before you commit to an approach. `git merge --abort` after.

When the literal instruction is a worse tool than the alternative - rebase
where a merge is clean - do the cheap check, then say so with the evidence and
ask. Mechanically carrying out history surgery that you can see will go badly
is not obedience.

## Rust

Apply only in Rust repositories.

### Ownership

- Borrow (`&T`, `&mut T`) rather than take ownership. Avoid `.clone()` unless
  required; watch for hidden clones in iterator chains.
- Introduce explicit lifetimes only when the compiler needs them. If lifetimes
  get complex, redesign ownership instead of annotating harder.
- `Cow<T>` when ownership is genuinely conditional.
- `&str` over `String` and `&[T]` over `Vec<T>` in parameters.

### Errors

- No `unwrap()` or `expect()` in production code. Where it truly cannot fail,
  `expect("...")` with a message saying why, not a comment.
- Return `Result<T, E>`; propagate with `?`.
- Errors via `rootcause`, not `thiserror`: `rootcause::Result`, `report!`/`bail!`, and context with `.context()`
  and `.attach()`. Do not add `thiserror` types or the dependency. Never `String` errors.

### Types

- Newtypes over bare primitives where it adds meaning.
- Enums to model state. Never a `bool` parameter that switches behaviour - use
  an enum.
- Keep public APIs minimal. Derive traits deliberately.
- In idverse-platform, put nothing in `idv_transaction_shared_types` unless
  there is no other way. "A published crate needs it" is not enough: first
  give the published crate its own type and convert at the boundary.
- Generics when they add clarity, not just flexibility. `dyn Trait` when dynamic
  dispatch suffices. Avoid heavy trait bounds and complex return types.
- Avoid `Arc<Mutex<T>>` by default; reach for it only when shared mutation is
  real.
- Macros only when a function won't do.
- Member functions over free functions. Put a function on the type it operates
  on or returns (method or associated function) rather than leaving it loose in
  the module.
- Member functions over free functions. A function whose first parameter is a
  type it operates on belongs in that type's `impl` (or a trait on it), called
  as `value.method()` or `Type::assoc()`. Free functions only when no type owns
  the operation.

### Async

- `async`/`await` over manual threads. Never block in an async context.
- `tokio::sync` primitives, not `std::sync`, in async code.
- Be explicit about `Send`/`Sync` bounds.

### Iterators vs loops

Prefer iterator chains (`map`, `filter_map`, `collect`) over `for` loops,
including loops that only perform side effects and loops whose steps await.
For async steps use a sequential `futures::stream::iter(..)` with `.then(..)`,
`try_collect`, or `try_for_each`; never `try_join_all` where order or
concurrency matters. Keep a `for` loop only for non-trivial control flow
(`break`, `continue`, early return). Avoid `.collect()` that allocates for no
reason.

### Member functions

Always prefer a member function over a free function. Logic that operates on a
type belongs in an `impl` block on that type (or an extension trait for a
foreign type), not in a free `fn` that takes the type as its first parameter.

### File layout

Put a module's public items (`pub`, `pub(crate)`, `pub(super)`) at the top of
the file, below the imports, so a reader meets the module's surface first.
Private helpers follow, then `#[cfg(test)] mod tests`. Within an `impl`, public
methods come before private ones. Apply this to code you write or move; do not
reorder an existing file you are only editing in part.

### Bindings

Inline single-use values rather than binding a name to them, as long as the
result does not grow significantly in lines (a few extra is fine). A `let` earns
its place by being used more than once, by naming something the expression does
not, or by keeping a line readable - not by habit. Do not destructure structs
into local bindings (`let Foo { a, b } = ...`); bind the whole value and use
`value.field`. Tuples and enum matches are unaffected.

Keep the `let output = state.get_item(...)...?;` binding before
`deserialize_getitem(output.item())`; inlining the request into the call reads
badly.

Likewise keep a `let` for a multi-line iterator chain or call that would
otherwise be nested inside a struct literal, `Ok(...)`, or another call's
arguments. Inline only when the result stays flat.

The same goes for closures: bind a closure passed as an argument
(`let query = |options| async move { ... };` then `f(&query)`) rather than
writing it inline in the call.

### Type annotations

Specify a type only when the compiler can't infer it, and then prefer turbofish
at the construction site over annotating the variable.

```rust
let count = 42;                              // inferred - say nothing
let values = vec![1, 2, 3];                  // inferred - say nothing
let lookup = HashMap::<String, User>::new(); // needed - turbofish
let ids = collect::<Vec<_>>();               // needed - turbofish
let n = parse::<u64>()?;                     // needed - turbofish
```

Not `let users: Vec<User> = Vec::new();`.

## Leptos

Apply only when Leptos is a dependency.

- Use the newest stable Leptos APIs. No deprecated APIs or compatibility layers
  unless backwards compatibility is required.
- Components are free functions with `#[component]`, one responsibility each.
  Compose small components rather than growing large ones.
- Build UI with the `view!` macro, never manual node construction.
- Typed props, not loosely typed maps.
- `RwSignal<T>` by default, over `ReadSignal`/`WriteSignal` pairs, unless
  read-only semantics are actually wanted.
- Store only mutable state in signals; derive the rest with closures. `Memo`
  only when the computation is expensive or shared.
- Keep state in the lowest component that owns it; pass signals or callbacks
  down.
- Keep reactive scopes small so updates re-render only what changed. Don't make
  values reactive if they can't change.
- Async work goes through resources and actions, not hand-spawned tasks.
- Business logic lives in plain Rust modules; components coordinate and render.
- CSS classes over inline `style`.
- Idiomatic Rust first - traits, iterators, enums - over framework-shaped
  abstractions.

```rust
#[component]
pub fn Button(label: String, on_click: Callback<MouseEvent>) -> impl IntoView {
    view! {
        <button on:click=move |ev| on_click.run(ev)>{label}</button>
    }
}
```

## Thirtyfour

Apply only when thirtyfour is a dependency.

- `WebDriver::managed` for local browsers. `WebDriver::new` or
  `WebDriver::builder` only when a remote Selenium or Grid endpoint owns the
  driver process.
- `run_browser_test` in tests so cleanup survives an early `?` or a panicking
  assertion. Elsewhere, `driver.quit().await?` explicitly.
- `By::Testid` or another stable app-owned selector. Never generated class
  names or DOM-position chains; XPath only when CSS cannot express the target.
- `query()` for lookup - it polls. `find()` only for a deliberate one-shot.
  End with `single()` when uniqueness is a page contract, and `desc(...)` on
  important queries so the timeout says what was missing.
- Never sleep for readiness. Poll with `query()`, or `wait_until()` on an
  element already located.
- Scope queries through a container element; use a Component for a repeated UI
  area. Assert a user-visible outcome, not that a click returned `Ok`.
- A cloned `WebDriver` is the same browser session - never drive independent
  concurrent flows through one. Share a `WebDriverManager` for a session per
  test.
- `FailureArtifactCollector::capture()` on the error path before cleanup, not a
  raw page-source dump.
- Keep CDP (Chromium-only) and BiDi behind a small boundary. `cdp` is a default
  feature; `cdp-events` and `bidi` are opt-in, and BiDi sessions opt in again
  via capabilities.

`driver.execute(js)` is the escape hatch - see Escape Hatches Last. The query
filters, element waits, and `WebElement` methods cover most of what that reflex
reaches for.

## Model Selection

Default to the current model. Delegating costs a round trip and a fresh
context that has to relearn the task, so it has to buy something specific:

- **Cheapness.** Bulk mechanical work - mechanical renames across many files,
  copy edits, repetitive scaffolding - goes to `claude-sonnet-5`.
- **Independence.** For an adversarial review of work already done, spawn a
  different model family (`gpt-6.2-astra` from a Claude session, or
  `claude-opus-5.5` from a GPT one). The value is the fresh context and the
  different failure modes, not raw capability. See Cross-Model Review.
- **Parallelism.** Genuinely independent threads of work that each need their
  own context.

Do not delegate because a task merely sounds hard, or to route it to a
same-tier peer model. Model names date fast: if one is unavailable, take the
nearest version in the same family - cheaper for the cheapness case, more
capable for the others - rather than silently dropping to whatever is active.

If the user names a model, that wins - and spawn an agent if it isn't the
current one. Use a real tool-level override (the `task` tool's `model`
parameter, or a session `model`); asking for a model in prompt text is not an
override, and if no override mechanism exists, say so and continue.

## Cross-Model Review

Load the `cross-model-review` skill at the start of any task that will change a
file, and run it before ending the turn: a read-only reviewer from the other
model family checks the work, and its findings are folded in before replying.
Your own checks run first. Skip only when no file changed, when running as a
subagent, or when I say to - and say so in one line. Never end a turn implying
a review ran when it did not.

From a Claude session the reviewer is `gpt-6.2-astra`, overriding the skill's
table.

## Comment Tags

Outside the two exceptions in Encoding and Comments, comments are never added,
even when a skill or mode
such as ponytail asks for tagged ones. When editing an existing tagged comment,
never use `ponytail:`; use `Note:`.
