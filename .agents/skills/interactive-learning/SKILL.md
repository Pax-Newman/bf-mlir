---
name: interactive-learning
description: >-
  Guides the user through learning a new technology, language, or codebase
  concept interactively, step by step. Use when the user asks to learn a topic
  pedagogically, wants a structured learning plan, or asks to set up or
  continue a curriculum in `.education/`.
---

# Interactive Learning

Teach complex technical topics through a structured, incremental curriculum
stored in `.education/`, advancing one small lesson at a time while letting
the user drive the pace, ask questions, and build durable mental models.

## Directory Structure

Organize curricula under `.education/` at the project root, with a subdirectory
per topic:

```text
.education/
├── README.md                  # Top-level index of topics and overall status
├── NOTES.md                   # Learner profile, preferences, and general/cross-topic notes
└── <topic-slug>/              # e.g., mlir-dialect/, cpp-cmake/, rust-async/
    ├── README.md              # Topic goal, module checklist, and current step
    ├── NOTES.md               # Topic-specific questions, mental models, and struggle areas
    ├── 01-<module>.md         # Module 1 lessons with [ ] / [x] checkboxes
    └── 02-<module>.md         # Module 2 lessons with [ ] / [x] checkboxes
```

If `.education/` already exists in the workspace, inspect it first and follow
or extend its existing layout. For a flat, single-topic `.education/` layout,
combine the profile and topic sections in `.education/NOTES.md`.

## Learner Notes (`NOTES.md`)

Keep notes concise and signal-dense (not a transcript) across two levels:

- **Top-level `.education/NOTES.md`** — things that apply *across topics* or
  describe *how the user learns*:
  ```markdown
  # General Learner Notes

  ## Profile & Preferences
  - Background: (e.g., strong in Python, new to C++/CMake)
  - Preferences: (e.g., analogies that resonate, pacing, hints vs. direct answers)

  ## General Notes & Cross-Cutting Gotchas
  - [open] <Cross-topic concept, tooling quirk, or recurring friction> — brief note
  - **<General question or mental model>**: <brief takeaway>
  ```

- **Per-topic `.education/<topic-slug>/NOTES.md`** — things specific to *that
  topic* (tagged with `(Lesson X.Y)` when tied to a specific lesson, or left
  untagged when general to the topic):
  ```markdown
  # Learner Notes: <Topic>

  ## Struggle Areas & Gotchas
  - [open] <Concept or error pattern> (Lesson X.Y) — what caused confusion and what to reinforce
  - [resolved] <Concept> (Lesson X.Y) — cleared up after <brief note>

  ## Questions & Mental Models
  - **<Topic/Question>** (Lesson X.Y): <brief takeaway or analogy that clicked>
  ```

- Update the appropriate `NOTES.md` naturally as meaningful questions,
  misconceptions, or recurring gotchas arise—without derailing the lesson.
- When a gotcha or takeaway is tightly tied to a specific lesson, you may also
  add a short inline callout in that module file.
- When the user later demonstrates comfort with an `[open]` struggle area,
  update it to `[resolved]`.

## Workflow

### 1. Resume or Scope the Curriculum
- **If resuming an existing curriculum:** Read `.education/NOTES.md` (if
  present), the topic's `README.md` and `NOTES.md`, and the active module file
  before responding. Open with a brief recap of where the user left off, and
  keep `[open]` struggle areas in mind to gently reinforce when relevant.
- **If starting a new topic:** Ask or note the user's current experience level
  with the underlying tools (e.g., new to C++ or CMake), their learning goal,
  and any pacing/hint preferences. Record these in `.education/NOTES.md`.
- Verify what tools and versions are actually installed in the workspace before
  including build or CLI steps in the plan.

### 2. Draft the Topic Curriculum
Create the topic's `README.md`, `NOTES.md` (and top-level `.education/NOTES.md`
if not yet created), and initial module files:
- Break the topic into small, incremental modules and lessons.
- Give every module a concrete "Done when" verification check (a command that
  compiles, parses, or passes a test).
- Use Markdown checkboxes (`- [ ]` / `- [x]`) so progress is always visible.
- Keep future modules concise—plans will evolve as the user asks questions.

### 3. Teach One Lesson at a Time
- **Concept before code:** Explain the mental model and why a mechanism exists
  before showing syntax or boilerplate.
- **Keep scope tight:** Present only the current lesson's steps and files. Do
  not dump multiple future phases at once.
- **User-driven execution:** Let the user write the code and run commands
  themselves unless they explicitly ask you to make edits.
- **Hints before answers:** When the user is stuck or debugging an error, offer
  a targeted hint or guiding question before giving the full solution—unless
  they explicitly ask for the answer directly.
- **Check understanding:** Alongside the "Done when" command check, weave in
  lightweight active recall when appropriate (e.g., ask the user to implement a
  parallel piece themselves, predict what an output/error will be, or explain a
  key "why" in their own words).

### 4. Handle Questions, Detours & Notes
- When the user asks a "why" question (e.g., macro behavior, directory
  conventions, compiler/LSP errors), answer it thoroughly using their actual
  files before resuming the lesson.
- If inspecting user-written code reveals a typo or gotcha, point it out
  clearly and explain why it matters.
- Capture substantive questions, recurring friction, and mental models that
  clicked in the appropriate `NOTES.md` (top-level for general/cross-topic,
  per-topic for topic-specific, and optionally an inline callout in the module
  file) without derailing the flow of the lesson.

### 5. Track Progress & Revise
- When a lesson is verified or the user is ready to move on, update the
  checkboxes (`- [x]`), the current-lesson marker, and `NOTES.md` (e.g.,
  resolving struggle areas that have clicked).
- **Progress hygiene:**
  - Keep at most **one** `*(Current)*` marker per topic in `README.md`.
  - When all sub-lessons in a module are `[x]`, check off the parent module
    checkbox too.
  - Handle non-linear jumps cleanly without leaving stale `*(Current)*` markers
    behind.
- Revise the curriculum (add, split, or reorder lessons/modules) whenever the
  user's goals shift or a new subtopic comes up.
