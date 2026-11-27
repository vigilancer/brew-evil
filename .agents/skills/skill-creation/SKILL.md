---
name: skill-creation
description: >
  Author, structure, validate, and iterate on Agent Skills (SKILL.md files).
  Use when asked to create, review, or fix a skill; when designing SKILL.md
  frontmatter and body; when optimizing a skill's description for reliable
  triggering; when writing evals to measure skill quality; when deciding
  which optional directories (scripts/, references/, assets/, evals/) to
  include. Also triggers on: "напиши скилл", "создай skill", "SKILL.md",
  "eval skill", "evaluating skills", "best practices", "optimizing description",
  "progressive disclosure", "gotchas", "checklist".
allowed-tools:
  - Bash
  - Read
  - Write
  - Edit
---

# Agent Skill Creation — Complete Guide

Reference for writing well-scoped, well-calibrated Agent Skills that follow
the [Agent Skills specification](https://agentskills.io/specification).

## Table of Contents

- [Directory structure](#directory-structure)
- [SKILL.md format](#skillmd-format)
  - [name](#name)
  - [description](#description)
  - [Optional fields](#optional-fields)
- [Body content](#body-content)
- [Optional directories](#optional-directories)
- [Progressive disclosure](#progressive-disclosure)
- [Writing effective instructions](#writing-effective-instructions)
- [Optimizing skill descriptions](#optimizing-skill-descriptions)
- [Evaluating skill quality](#evaluating-skill-quality)
- [Validation](#validation)

---

## Directory structure

A skill is a directory containing, at minimum, a `SKILL.md` file:

```
skill-name/
├── SKILL.md          # Required: frontmatter + instructions
├── scripts/          # Optional: executable code
├── references/       # Optional: documentation, schemas
├── assets/           # Optional: templates, images, data
├── evals/            # Optional: test cases for quality evaluation
└── ...               # Any additional files or directories
```

The directory name must match the `name` field in frontmatter (see below).

**In this worktree**, skills live under `.agents/skills/<name>/`, not `./skills/`.
Create the skill with:

```bash
mkdir -p .agents/skills/my-skill
```

---

## SKILL.md format

Every `SKILL.md` has two sections:

1. **YAML frontmatter** between `---` delimiters — metadata
2. **Markdown body** after the closing `---` — instructions

### name

- **Required.** 1–64 characters.
- Lowercase alphanumeric (`a-z`, `0-9`) and hyphens only.
- Must not start or end with a hyphen.
- Must not contain consecutive hyphens (`--`).
- Must match the parent directory name exactly.

**Valid:** `pdf-processing`, `data-analysis`, `code-review`
**Invalid:** `PDF-Processing` (uppercase), `-pdf` (leading hyphen), `pdf--proc` (double hyphen)

### description

- **Required.** 1–1024 characters. Non-empty.
- Must describe **both** what the skill does **and** when to use it.
- Include specific keywords the agent's trigger system should match on.
- Use multi-word phrasing and cover common user prompt patterns.

**Good example:**
```
description: >
  Extracts text and tables from PDF files, fills PDF forms, and merges
  multiple PDFs. Use when working with PDF documents, filling PDF forms,
  extracting tables from PDFs, or merging PDF files. Also triggers on:
  "pdf", "формы", "заполнить форму", "extract tables".
```

**Poor example:**
```
description: Helps with PDFs.
```

### Optional fields

| Field            | Required | Constraints                                              |
|------------------|----------|----------------------------------------------------------|
| `license`        | No       | License name or reference to a bundled license file.     |
| `compatibility`  | No       | Max 500 chars. Environment requirements (product, packages, network). |
| `metadata`       | No       | Arbitrary key-value map (string → string).               |
| `allowed-tools`  | No       | Space-separated list of pre-approved tools. |

#### license

Specifies the license for the skill. Keep it short:

```yaml
license: Proprietary. LICENSE.txt has complete terms
```

#### compatibility

Only include if the skill has specific environment requirements. Examples:

```yaml
compatibility: Designed for Claude Code (or similar products)
compatibility: Requires git, docker, jq, and access to the internet
compatibility: Requires Python 3.14+ and uv
```

Most skills do **not** need this field.

#### metadata

Arbitrary key-value map for client-specific properties. Use unique key names
to avoid conflicts:

```yaml
metadata:
  author: example-org
  version: "1.0"
```

#### allowed-tools

Space-separated strings identifying tools the skill is expected to use:

```yaml
allowed-tools: Bash(git:*) Bash(jq:*) Read
```

---

## Body content

The Markdown body after the frontmatter is the skill's **instructions**.
There are no format restrictions — write whatever helps the agent perform
the task effectively.

**Recommended sections:**

- Step-by-step instructions
- Examples of inputs and outputs
- Common edge cases / gotchas
- Validation loops
- Output format templates

> Keep the main `SKILL.md` under 500 lines. Move detailed reference material
> to separate files (see [Optional directories](#optional-directories)).

---

## Optional directories

### `scripts/`

Contains executable code that agents can run. Scripts should:

- Be self-contained or clearly document their dependencies
- Include helpful error messages
- Handle edge cases gracefully
- Common languages: Python, Bash, JavaScript

### `references/`

Contains additional documentation that agents read on demand:

- `REFERENCE.md` — detailed technical reference
- Domain-specific files (`schema.md`, `legal.md`, etc.)

> Keep individual reference files focused. Smaller files = less context waste.

### `assets/`

Contains static resources:

- Templates (document templates, config templates)
- Images (diagrams, screenshots)
- Data files (lookup tables, schemas)

### `evals/`

Contains test cases for evaluating skill quality:

- `evals.json` — test case definitions
- `files/` — input files for test cases

See [Evaluating skill quality](#evaluating-skill-quality) for details.

---

## Progressive disclosure

Agents load skills in **three tiers**, not all at once:

| Tier        | What's loaded                              | When                    | Tokens |
|-------------|--------------------------------------------|-------------------------|--------|
| 1. Catalog  | `name` + `description`                     | Session start           | ~50-100 per skill |
| 2. Instructions | Full `SKILL.md` body                    | When skill is activated | < 5000 recommended |
| 3. Resources | `scripts/`, `references/`, `assets/`    | Only when referenced    | Varies |

**Design implications:**

- Keep `SKILL.md` lean — it's loaded on every activation
- Put deep reference material in `references/` and tell the agent when to load it
- Reference supporting files using **relative paths from the skill root**:
  ```
  See [the reference guide](references/REFERENCE.md) for details.
  Run the extraction script: scripts/extract.py
  ```
- Keep file references one level deep from `SKILL.md`

---

## Writing effective instructions

### Be contextual, not prescriptive

Teach the agent *how to approach* a class of problems, not *what to produce*
for a specific instance.

**Bad (too specific):**
```
Join the `orders` table to `customers` on `customer_id`, filter where
`region = 'EMEA'`, and sum the `amount` column.
```

**Good (reusable method):**
```
1. Read the schema from `references/schema.yaml` to find relevant tables
2. Join tables using the `_id` foreign key convention
3. Apply filters from the user's request as WHERE clauses
4. Aggregate numeric columns as needed and format as a markdown table
```

**Be prescriptive** when operations are fragile or consistency matters:
````markdown
## Database migration
Run exactly this sequence:
```bash
python scripts/migrate.py --verify --backup
```
Do not modify the command or add additional flags.
````

### Provide defaults, not menus

When multiple tools/approaches could work, pick a default and mention
alternatives briefly:

```markdown
<!-- Too many options -->
You can use pypdf, pdfplumber, PyMuPDF, or pdf2image...

<!-- Clear default with escape hatch -->
Use pdfplumber for text extraction:
```python
import pdfplumber
```
For scanned PDFs requiring OCR, use pdf2image with pytesseract instead.
```

### Gotchas section

The highest-value content in many skills is a list of environment-specific
facts that defy reasonable assumptions:

```markdown
## Gotchas
- The `users` table uses soft deletes. Queries must include
  `WHERE deleted_at IS NULL` or results will include deactivated accounts.
- The user ID is `user_id` in the database, `uid` in the auth service,
  and `accountId` in the billing API. All three refer to the same value.
```

> **Rule:** When an agent makes a mistake you have to correct, add the
> correction to the gotchas section. This is the most direct way to
> iterate on a skill.

### Templates for output format

When you need specific output format, provide a template. Agents pattern-match
well against concrete structures:

```markdown
## Report structure
Use this template, adapting sections as needed:

# [Analysis Title]
## Executive summary
[One-paragraph overview of key findings]
## Key findings
- Finding 1 with supporting data
## Recommendations
1. Specific actionable recommendation
```

### Checklists for multi-step workflows

```markdown
## Form processing workflow
- [ ] Step 1: Analyze the form (`scripts/analyze_form.py`)
- [ ] Step 2: Create field mapping (edit `fields.json`)
- [ ] Step 3: Validate mapping (`scripts/validate_fields.py`)
- [ ] Step 4: Fill the form (`scripts/fill_form.py`)
- [ ] Step 5: Verify output (`scripts/verify_output.py`)
```

### Validation loops

Instruct the agent to validate its own work before proceeding:

```markdown
## Editing workflow
1. Make your edits
2. Run validation: `python scripts/validate.py output/`
3. If validation fails: review errors, fix, re-run
4. Only proceed when validation passes
```

### Plan-validate-execute

For batch or destructive operations:

```markdown
1. Extract fields → `form_fields.json`
2. Create planned values → `field_values.json`
3. Validate: `scripts/validate_fields.py form_fields.json field_values.json`
4. If validation fails, revise and re-validate
5. Execute: `scripts/fill_form.py input.pdf field_values.json output.pdf`
```

---

## Optimizing skill descriptions

The `description` field drives skill activation. A well-crafted description
matches more user prompts without false positives.

### Guidelines

1. **Use multi-word phrases** that real users say: `"extract tables from PDF"`,
   not just `"PDF"`
2. **Cover both tasks and triggers**: describe the skill's purpose AND list
   keywords/synonyms users might type
3. **Include the trigger language explicitly**:
   ```
   Also triggers on: "pdf", "заполнить форму", "merge pdf", "merge"
   ```
4. **Avoid overly broad terms** that cause false matches
5. **Test with varied phrasings**: casual (`"hey can you clean this csv"`),
   precise (`"Parse CSV at data/input.csv, drop null rows in column B"`)

### Gotchas for the description (calibration)

A description is a **trigger**, not a summary. Get the calibration wrong and
the skill either never fires or fires on unrelated requests.

- **Too broad → false positives.** `\"helps with files\"` matches almost
  everything. Prefer concrete nouns and verbs: `\"extract tables from CSV\"`.
- **Too narrow → missed triggers.** `\"parse csv\"` alone misses `\"read my
  spreadsheet\"`. Add common synonyms under \"Also triggers on:\".
- **Cover both task and trigger.** State what the skill does AND list the
  keywords/synonyms a user might actually type.
- **Don't over-pack keywords.** Repeated single words dilute specificity and
  cause spurious matches; use natural multi-word phrases instead.

**Iteration loop:** write a draft → run it against realistic prompts →
note which prompts should trigger but don't (add keywords) and which trigger
incorrectly (add negative signals or narrow it down) → revise.

---

## Evaluating skill quality

Keep this lightweight unless the skill is high-stakes. The goal is simply to
find instructions that fail on real prompts.

1. Design 2–3 test cases in `evals/evals.json` — a realistic prompt, a clear
   expected output, and any input files:
   ```json
   {
     "skill_name": "csv-analyzer",
     "evals": [
       {
         "id": 1,
         "prompt": "Top 3 months by revenue from data/sales_2025.csv, as a bar chart",
         "expected_output": "A bar chart of the top 3 months by revenue with labeled axes",
         "files": ["evals/files/sales_2025.csv"]
       }
     ]
   }
   ```
2. Add concrete, observable assertions (not `\"output is good\"`).
3. Run each case with and without the skill (or vs. the previous version) as a
   baseline.
4. For any failing assertion, tighten the instructions or add a gotcha, then
   re-run.

---

## Validation

Validate by hand first — it's always available:

- `name` matches the directory name exactly (lowercase, hyphens, no
  leading/trailing/double hyphen).
- `description` is 1–1024 chars, states what AND when, with trigger keywords.
- Frontmatter is valid YAML between `---` delimiters.
- Body stays lean; deep detail lives in `references/`.
- Directory is placed at `.agents/skills/<name>/SKILL.md` in this worktree.
- **Make sure the skill actually loads.** `name`/`description` are read from
  the skill catalog at session start — a newly created or edited skill is not
  picked up until the catalog is reloaded. After writing it, verify it appears
  in the available skills (restart / reload catalog) before relying on it as a
  trigger.

If `npx` and network are available, also run the official checker for a
spec-exact pass:

```bash
npx @agentskills/skills-ref validate .agents/skills/my-skill
```

See [SOURCES.md](SOURCES.md) for the specification and reference library.

---

## Quick reference: creating a new skill

1. Create directory: `mkdir -p .agents/skills/my-skill`
2. Write `SKILL.md` with frontmatter + body (see `references/full-example.md`
   for a complete template)
3. Add `scripts/`, `references/`, or `assets/` if needed
4. Write `evals/evals.json` with 2–3 test cases
5. Validate by hand (or `npx @agentskills/skills-ref validate .agents/skills/my-skill` if available)
6. Test with real prompts — iterate on description and gotchas
7. Reload the skill catalog so the new `name`/`description` is registered, then confirm it appears as an available skill

## Minimal SKILL.md

```yaml
---
name: my-skill
description: >
  Does X thing. Use when the user asks about X or Y.
  Also triggers on: "keyword1", "keyword2".
---

## When to use this skill
Use when the user's request matches the description above.

## What to do
1. Step one
2. Step two
3. Verify and return results
```

## Full worked example (Playwright)

A complete skill that exercises every section. A ready-to-copy version with
explanatory notes lives in [references/full-example.md](references/full-example.md).

See [Evaluating skill quality](#evaluating-skill-quality) above for the
method.
