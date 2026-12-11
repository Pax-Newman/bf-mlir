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
stored in `.education/`, advancing one small lesson at a time while building
durable mental models, debugging judgment, and creative engineering autonomy.

## Directory Structure

Organize curricula under `.education/` at the project root, with a subdirectory
per topic:

```text
.education/
├── README.md                  # Top-level index of topics and overall status
├── NOTES.md                   # Learner profile, mastered concepts, cross-topic gotchas
└── <topic-slug>/              # e.g., mlir-dialect/, bf-aot-compiler/, rust-async/
    ├── README.md              # Topic goal, roadmap, and current phase/module
    ├── NOTES.md               # Architectural decisions, struggles, mental models
    ├── 01-<module>.md         # Module 1 lessons with [ ] / [x] checkboxes
    └── 02-<module>.md         # Module 2 lessons with [ ] / [x] checkboxes
```

If `.education/` already exists in the workspace, inspect it first and follow
or extend its existing layout. For a flat, single-topic `.education/` layout,
combine the profile and topic sections in `.education/NOTES.md`.

## Learner Notes (`NOTES.md`)

Keep notes concise and signal-dense (not a transcript) across two levels:

- **Top-level `.education/NOTES.md`** — cross-topic profile, mastery level (used
  to fade scaffolding), and environment gotchas:
  ```markdown
  # General Learner Notes

  ## Profile & Preferences
  - Background: (e.g., strong in Python, growing C++/CMake fluency)
  - Preferences: (e.g., contrasting cases, 4-rung hint ladder, faded scaffolding)

  ## Mastered Concepts (Fade Scaffolding)
  - <Concept/pattern the learner already owns — skip beginner walkthroughs>

  ## General Notes & Cross-Cutting Gotchas
  - [open] <Cross-topic concept, toolchain version quirk, or recurring friction>
  - **<General question or mental model>**: <brief takeaway>
  ```

- **Per-topic `.education/<topic-slug>/NOTES.md`** — decisions, struggles, and
  insights specific to *that topic*:
  ```markdown
  # Learner Notes: <Topic>

  ## Architectural Decisions
  - **<Decision Area>** (Phase/Lesson): Chosen approach, rationale, and invariants it imposes

  ## Struggle Areas & Gotchas
  - [open] <Concept or error pattern> (Lesson X.Y) — what caused confusion and what to reinforce
  - [resolved] <Concept> (Lesson X.Y) — cleared up after <brief note>

  ## Questions & Mental Models
  - **<Topic/Question>** (Lesson X.Y): <brief takeaway or analogy that clicked>
  ```

- Update the appropriate `NOTES.md` naturally as architectural choices,
  meaningful questions, misconceptions, or recurring gotchas arise—without
  derailing the lesson.
- Always honor recorded `Architectural Decisions` in future sessions so agents
  build *with* the learner's creative design rather than reverting to a default.
- When the learner demonstrates comfort with an `[open]` struggle area, mark it
  `[resolved]`; graduate repeatedly applied skills into `Mastered Concepts`.

## Workflow

### 1. Resume or Scope the Curriculum
- **If resuming an existing curriculum:** Read `.education/NOTES.md` (if
  present), the topic's `README.md` and `NOTES.md`, and the active module file
  before responding. Also inspect relevant work-in-progress source files so you
  do not ask the learner to redo completed work. Open with a brief recap of
  where they left off, keeping `[open]` struggle areas, recorded `Architectural
  Decisions`, and `Mastered Concepts` in mind.
- **If starting a new topic:** Ask or note the learner's background with the
  underlying tools, learning goals, and pacing/hint preferences. Record these in
  `.education/NOTES.md`.
- **Toolchain & Header Audit:** Before citing CLI flags, build macros, or
  library APIs in any plan or lesson, verify the exact versions, CMake modules,
  and headers actually installed in the workspace (e.g., `--version`, local
  header files). Never teach deprecated or removed APIs from stale memory.

### 2. Draft the Topic Curriculum (Spoiler-Free)
Create the topic's `README.md`, `NOTES.md` (and top-level `.education/NOTES.md`
if absent), and module files:
- Break the topic into small, incremental modules and lessons with Markdown
  checkboxes (`- [ ]` / `- [x]`).
- Give every module a concrete `"Done when"` verification check (a command that
  compiles, parses, or passes tests) paired with an edge-case probe.
- **Keep module files spoiler-free:** Frame lessons around mental models,
  **Design Forks**, low-level toolchain ceremony notes, and verification
  challenges—not pre-written solution code.
- Keep future modules concise—plans evolve as the learner makes architectural
  choices and asks questions.

### 3. Teach One Lesson at a Time (Evidence-Based Pedagogy)
- **Contrasting Cases / Design Forks (*"A Time for Telling"*):** Before any
  non-trivial architectural decision (IR representation, memory layout, pass
  boundary, optimization vehicle), present **2–3 viable options** side by side
  with concrete trade-offs. Invite the learner to choose and justify one
  *before* prescribing implementation steps, then record their choice under
  `Architectural Decisions` in topic `NOTES.md`.
- **Concept Before Code & Tight Scope:** Explain the mental model and *why* a
  mechanism exists before syntax. Present only the current lesson's steps and
  files—do not dump multiple future phases at once.
- **User-Driven Execution:** Let the learner write the code and run commands
  themselves unless they explicitly ask you to make edits.
- **Faded Scaffolding (Ceremony vs. Core Concepts):**
  - *Incidental ceremony* (build-system macros, preprocessor `#define` guard
    ordering, link-library lists, version-specific API names): give clear,
    verified templates/names upfront so cognitive load is not wasted guessing
    boilerplate.
  - *Core transferable concepts* (IR/data modeling, invariants/verifiers,
    lowering patterns, rewrites): fade support deliberately across repetitions:
    1. **1st instance:** Guided walkthrough / worked example.
    2. **2nd instance:** Partial skeleton or targeted design prompts.
    3. **3rd+ instance:** Goal specification only—the learner writes from
       scratch.
  - Check `Mastered Concepts` in `.education/NOTES.md` so you start higher on
    the fading curve for patterns the learner already owns.
- **4-Rung Contingent Hint Ladder:** When the learner hits an error or gets
  stuck, advance **at most one rung per turn** unless they explicitly ask for
  the direct answer ("just show me"):
  1. **Rung 1 — Diagnostic / Metacognitive Question:** Direct attention to the
     exact symptom, compiler/linker diagnostic, or type mismatch.
  2. **Rung 2 — Conceptual Invariant:** State the underlying rule, ownership
     contract, or lifecycle principle being violated.
  3. **Rung 3 — Localized API / File Pointer:** Name the exact header, class,
     method, trait, or file line range to inspect.
  4. **Rung 4 — Minimal Syntax Analogy:** Show a 1–3 line toy snippet on dummy
     types—leaving the learner's actual target implementation to them.
- **Adversarial / PRIMM Edge-Case Probes:** Alongside happy-path `"Done when"`
  checks, weave in a brief **Predict → Run → Investigate** probe on a sneaky
  boundary or counterexample input (e.g., empty/infinite loops, optimizer DCE
  interactions, overflow/parity edge cases). Ask the learner to predict the
  outcome *before* running the command.

### 4. Handle Questions, Detours & Notes
- When the learner asks a "why" question (e.g., macro expansion, ABI layout,
  compiler/LSP diagnostics), answer it thoroughly using their actual workspace
  files and installed headers before resuming the lesson.
- If inspecting learner-written code reveals a bug, soundness issue, or subtle
  gotcha, surface it clearly (starting at Rung 1–2 when pedagogical) and explain
  why it matters.
- Capture substantive questions, recurring friction, and mental models that
  clicked in the appropriate `NOTES.md` (and optionally a short inline callout
  in the module file) without derailing lesson flow.

### 5. Track Progress, Fade & Synthesize ("Make")
- When a lesson is verified or the learner is ready to move on, update the
  checkboxes (`- [x]`), the current-lesson marker, and `NOTES.md` (resolving
  struggles that clicked and graduating repeated patterns to `Mastered
  Concepts`).
- **Progress Hygiene:**
  - Keep at most **one** `*(Current)*` marker per topic in `README.md` (and
    within the active module file).
  - When all sub-lessons in a module are `[x]`, check off the parent module
    checkbox too.
  - Handle non-linear jumps cleanly without leaving stale `*(Current)*` markers
    behind.
- **Open-Ended "Make" Synthesis Checkpoints:** At natural module/phase
  boundaries, offer an optional unscripted micro-challenge with **no
  step-by-step recipe** where the learner invents or chooses a small extension
  and justifies its invariants, while you act strictly as a Socratic design
  sounding board and code reviewer.
- Revise the curriculum (add, split, or reorder lessons/modules) whenever the
  learner's goals or chosen architecture shift.
