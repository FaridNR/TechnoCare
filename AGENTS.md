# TechnoCare - Universitas Mulia

Aplikasi Layanan Mahasiswa, Kesehatan Kampus, Bimbingan Konseling, dan Tanggap Darurat Mahasiswa Universitas Mulia.

## Architecture & Principles
- **Superpowers**: Mandatory on every project task. Read `using-superpowers` before any action or reply, and route through process skills first (`brainstorming` before new features/changes, `systematic-debugging` before bugfixes, `writing-plans` + `executing-plans` or `subagent-driven-development` for multi-step tasks, `test-driven-development` when writing features/fixes, `verification-before-completion` before claiming work is done).
- **Ponytail**: Lazy senior developer standard. YAGNI, fewest files, native Flutter widgets before third-party bloat.
- **Impeccable**: Out-of-distribution UI craft Director standard; run `impeccable context`, match mode (Operate/Persuade/Read/Experience), enforce `reference/craft-floor.md` & `reference/audit.native.md`.
- **UI/UX Pro Max**: Design intelligence, Organic Biophilic / Health Care palette (Emerald Green #15803D, Dark Slate #0F172A, Mint Canvas #F0FDF4 / #F8FAFC), 44px+ touch targets, responsive wrap layouts.
- **Anti-Slop**: Human tone, no AI buzzwords, no em dashes (`—`), real or honest placeholder campus data, functional interactive elements.
- **Modern Flutter 3.x+ API**:
  - `Color.withValues(alpha: ...)`
  - `CardThemeData(...)`
  - `colorScheme.surface`
  - Safe navigation guards: `if (Navigator.canPop(context))`
  - `DropdownButtonFormField` with `isExpanded: true`

<!-- antislop:start -->
## antislop
For UI, copy, people, mobile layout, or code comments work, read `antislop.md` (core) and then the skill for the task:
- UI / visual: `skills/antislop-ui/SKILL.md`
- Copy & text: `skills/antislop-copywriting/SKILL.md`
- People: `skills/antislop-human/SKILL.md`
- Mobile / responsive: `skills/antislop-layoutmobile/SKILL.md`
- Code comments: `skills/antislop-code/SKILL.md`
Before starting, follow the core's "Two Usage Modes" section in strict order: explicit session instruction first, then global preference, then ask. A session instruction always wins. For a resolved mode, say `antislop active: <mode> (session override).` or `antislop active: <mode> (global preference).` once before presenting findings or making edits, using the actual mode and source. Acknowledging the user's request without naming the source does not replace this notice.
Only an explicit choice of antislop during or after selects a session mode. A request to review, audit, or avoid file edits does not select a mode; read the global preference in that case. Another skill's mode does not select antislop's mode.
If the mode is unresolved, ask during/after and end the response; wait for the answer before any UI review, planning, or concept. For read-only tasks, put the active-mode notice only at the start of the final answer, never in progress messages. For editing tasks, announce before the first edit and omit it from the final answer.
To update antislop later: download `antislop.md` again, or run `npx antislop-ai --update` if it was installed as skill folders.
<!-- antislop:end -->
