---
name: interactive-learning
description: >-
  Guides the user through learning a new
  technology, language, or codebase
  concept interactively, step by step. Use
  when the user asks to learn a topic
  pedagogically, wants a structured
  learning plan, or asks to set up or
  continue a curriculum in `.education/`.
---

# Interactive Learning

Teach complex technical topics through a
structured, incremental curriculum
stored in `.education/`, advancing one
small lesson at a time while letting the
user drive the pace and ask questions.

## Directory Structure

Organize curricula under `.education/` at
the project root, with a subdirectory
per topic:

```text
  .education/
  ├── README.md                  # Top-level
  index of topics and overall status
  └── <topic-slug>/              # e.g.,
  mlir-dialect/, cpp-cmake/, rust-async/
      ├── README.md              # Topic
      goal, module checklist, and current
      step
      ├── 01-<module>.md         # Module 1
      lessons with [ ] / [x] checkboxes
      └── 02-<module>.md         # Module 2
      lessons with [ ] / [x] checkboxes
```

If .education/ already exists in the
workspace, inspect it first and follow
or extend its existing layout.

Workflow

1. Scope & Ground the Plan

• Ask or note the user's current experience
level with the underlying tools
(e.g., new to C++ or CMake) and their
learning goal.
• Verify what tools/versions are actually
installed in the workspace before
including build or CLI steps in the plan.

2. Draft the Topic Curriculum

Create .education/<topic-slug>/README.md and module files:

• Break the topic into small, incremental
modules and lessons.
• Give every module a concrete "Done when"
verification check (a command
that compiles, parses, or passes a test).
• Use Markdown checkboxes (- [ ] / - [x]) so
progress is always visible.
• Keep future modules concise—plans will
evolve as the user asks questions.

3. Teach One Lesson at a Time

• Concept before code: Explain the mental
model and why a mechanism exists
before showing syntax or boilerplate.
• Keep scope tight: Present only the current
lesson's steps and files. Do
not dump multiple future phases at once.
• User-driven execution: Let the user write
the code and run commands
themselves unless they explicitly ask you to
make edits.

4. Handle Questions & Detours

• When the user asks a "why" question (e.g.,
macro behavior, directory
conventions, compiler/LSP errors), answer it
thoroughly using their actual
files before resuming the lesson.
• If inspecting user-written code reveals a
typo or gotcha, point it out
clearly and explain why it matters.

5. Track Progress & Revise

• When a lesson is verified or the user is
ready to move on, update the
checkboxes (- [x]) and current-lesson marker
in .education/.
• Revise the curriculum (add, split, or
reorder lessons/modules) whenever the
user's goals shift or a new subtopic comes up.
