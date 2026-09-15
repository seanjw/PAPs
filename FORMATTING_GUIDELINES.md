# Formatting Guidelines for Pre-Analysis Plans

House standards for PAPs written in this lab and registered on OSF. The rules below are
deliberately opinionated: a PAP is a legal-ish document whose value comes from being timestamped,
unambiguous, and readable by a skeptical stranger. Every rule here exists because breaking it
either made a document unreadable, made a claim unverifiable, or leaked an author's identity
during blinded review.

Scope: free-form PAPs attached to an OSF registration as a PDF. Sections 2–7 also apply to
analysis plans circulated internally.

---

## 1. Source format and build

**Write the PAP in Quarto (`.qmd`); render to PDF with `quarto render` (xelatex engine).** Do not
author in Word or Google Docs. (The plain-Markdown + `build_doc_pdf.sh` path survives only for
legacy documents that contain no code; new PAPs are `.qmd`.)

The reason is reviewability, not preference. A plain-text source diffs line-by-line in git, so
"what changed between the version we circulated and the version we registered" is answerable
exactly. A binary document cannot answer that question, and for a document whose entire purpose is
establishing what was decided *before* data collection, that is the one question that matters.
Quarto adds the second half of that argument: the analysis plan can be included as *runnable code*
rather than prose paraphrase (section 1.2), which removes the gap between what the PAP says and what the
analysis script does.

```bash
quarto render pap/YOUR_PLAN.qmd     # PDF lands next to the source
```

The YAML header owns the document-level settings this guide prescribes elsewhere: fonts (section 2),
margins and TOC (section 3–4), and `bibliography:` for citations. Section headings may be written either
as Markdown `##` or as raw LaTeX `\section{...}\label{sec:...}` with `section~\ref{...}`
cross-references (the OSF-template PAPs use the LaTeX form because labeled references cannot
silently break the way hand-numbered "section 4.3" strings can — see section 4.3, which also
states the house rule: the word "section", never the § symbol). One trap with the LaTeX form:
raw LaTeX headings are not processed as Markdown, so backticked code in a heading must be written
as `\texttt{...}` with underscores escaped.

### 1.1 Build rules

- The `.qmd` source is the canonical document. The PDF is a build artifact.
- Commit both. The PDF is what gets attached to OSF; the source is what proves its history.
- Never hand-edit the PDF. Fix the source and rebuild.
- After registration, never edit either. Changes go in a new version plus a deviations note
  (section 7).

### 1.2 Code blocks: when and how

A PAP includes code for exactly three reasons; anything else is clutter.

**(a) The verbatim analysis pipeline — `#| eval: false`.** The registered analysis *is* the code.
Data construction, exclusions, model fits, and the multiple-comparisons machinery appear as R
chunks that are **displayed but not executed** at render time — no data exist when the plan is
registered, and nothing in the document should pretend otherwise. The payoff is that "run the
preregistered analysis" is a mechanical operation, not an interpretation exercise: downstream
results documents extract these chunks from the PAP source *by chunk name* and execute them
unmodified against the real export, and CI runs the same extraction against a synthetic export on
every test run, so the pipeline cannot silently rot between registration and fielding.

**(b) Computed-at-render tables — `#| echo: false`.** Design-summary tables, the
multiple-comparisons bank, and analytic power/MDE tables are *computed* by chunks that run at
render and show output only. This enforces section 5's rule that every stated number is actually
computed: an MDE table produced by `qnorm()` at render time cannot disagree with its own formula
the way a hand-typed table can. These chunks touch no data — closed-form arithmetic only.

**(c) Nothing simulated renders.** House rule: a PAP contains **no simulated data and no
placeholder estimates** — no table or figure in the PDF may show numbers that came from
simulation. Two conforming patterns: (i) analytic power (closed-form SEs), preferred whenever the
design has a closed form; (ii) for designs that genuinely need Monte Carlo power, the simulation
code appears as `#| eval: false` chunks — displayed but never executed at render — with the seed
and grid recorded in prose ("figures cited come from running the code below with
`set.seed(...)`"), so the cited power numbers are reproducible but no simulated output is
interleaved with the registered pipeline where it could be mistaken for a result.

**Chunk conventions**

- **Every chunk is named, and names are an API.** External tooling (CI smoke tests, the results
  document) extracts chunks by name. Renaming, splitting, or merging a chunk is a breaking change
  to those consumers — run the test suite after any restructuring. The canonical wave-2 pipeline
  chunks are `setup`, `prep`, `balance`, `cell-counts`, `helpers`, `h1`–`h5`, `bh-bank`; the
  computed-table chunks are `design-table`, `mcc-plan`, `power-analytic`.
- The `setup` chunk loads libraries with `#| echo: false` and nothing else. Note load-order
  masking: packages loaded after tidyverse can shadow dplyr verbs (`car::recode` vs
  `dplyr::recode`); qualify or load by namespace (`multcomp::`, `sandwich::`) as the pipeline
  chunks do.
- Pipeline chunks must be **self-contained in sequence**: executing the named chunks in document
  order against a fresh export must reproduce the entire confirmatory analysis with no hidden
  state. Comments inside chunks reference document sections by *name* ("see Data exclusion"),
  not by number, so restructuring the prose cannot orphan them.
- **Retired code is commented out, not deleted.** Wrap superseded chunks (and their prose) in
  HTML comments (`<!-- ... -->`). They disappear from the PDF but stay in the source for history —
  and note that name-based extraction still finds a fenced chunk inside an HTML comment, so a
  commented-out chunk keeps running in CI unless it is also removed from the extractor's chunk
  list. Decide which of the two you mean.
- Inline R (`` `r ...` ``) is acceptable for echoing a value already computed by a chunk; never
  for a load-bearing constant that exists nowhere else.

## 2. Typography

### 2.1 Font: default unless you have a reason, then verify

**Default to setting no `mainfont` at all.** xelatex then uses Latin Modern for text and
Latin Modern Math (via `unicode-math`) for anything in math mode. It ships with TeX Live, needs
no system install, has real Regular/Bold/Italic/BoldItalic faces, and renders identically on
every machine that builds the document. A system font is a choice to justify, not a starting
point — see the two silent failures below.

Setting a `mainfont` is warranted when the document needs a specific look (Palatino, Charter)
and you have verified it, per the checks below. It is **not** warranted merely to get symbol
coverage: **write symbols in math mode** — `$\alpha$`, `$\ge$`, `$\pm$`, `$\oplus$`, `$\chi^2$` —
which routes them to the math font and makes the text font's repertoire irrelevant. Reserve
literal Unicode in prose for characters every font has.

Two failure modes, both silent or badly diagnosed, both caught by the verification below:

1. **Dropped glyphs.** xelatex omits a character the text font does not contain **without raising
   an error**. A threshold written "α = .05" can render as "= .05", and a rule written
   "score ≥ 0.9" as "score 0.9" — inverting its meaning — with nothing in the build log.
   Palatino, for example, silently drops ⊕.
2. **A missing weight.** If the font's Bold face cannot be resolved, **bold body text renders at
   regular weight** and your defined terms and binding constraints stop being visually marked.
   The trap on macOS is variable fonts: "STIX Two Text" installs as a variable font whose Bold
   instance xetex cannot address. Note this failure is invisible to the glyph check in (1) —
   every character is present, just at the wrong weight.

A third, at least loud: TeX Live's own fonts are not registered with macOS fontconfig, so
`monofont: Latin Modern Mono` is a hard "font cannot be found" error even though xelatex uses
that exact font by default. To resize code without naming a font, use `\fvset` (see section 2.2).

**Always verify after building** — both checks, every build, and do not eyeball the page:

```bash
# (1) glyph coverage: every non-ASCII source character survived into the PDF
python3 - <<'EOF'
import subprocess
src = open('pap/YOUR_PLAN.qmd', encoding='utf-8').read()
pdf = subprocess.run(['pdftotext', 'pap/YOUR_PLAN.pdf', '-'],
                     capture_output=True, text=True).stdout
missing = sorted({c for c in src if ord(c) > 127} - set(pdf))
print('DROPPED GLYPHS:', missing if missing else 'none — ok')
EOF

# (2) face embedding: the body font must appear in a Bold face, not Regular alone
pdffonts pap/YOUR_PLAN.pdf
```

A non-empty result from (1) means the PDF is misstating your protocol. A body font with no Bold
row in (2) means your emphasis is not rendering. Fix either before registering.

### 2.2 Size, leading, measure

- **11pt** body. 10pt is too small for a document read on screen by reviewers; 12pt wastes pages.
- **Line spacing 1.05–1.15.** Single spacing is cramped for a document full of parenthetical
  qualifications; double spacing is for manuscripts under review, not registrations.
- **Measure: 70–90 characters per line.** On US Letter at 11pt this means margins of **1.1–1.3
  inches**. Wider text blocks are measurably harder to read and make long conditional rules
  ("S5, or S1 and at least one of {S3, S4}") hard to parse.
- Monospace at **0.85 scale** relative to body text, otherwise inline code visually shouts. With a
  named `monofont`, use `monofontoptions: Scale=0.85`. With no `monofont` (the default, section
  2.1), put `\usepackage{fancyvrb}` and `\fvset{fontsize=\small}` in `include-in-header` instead —
  naming Latin Modern Mono explicitly is an error, not a no-op.

### 2.3 Emphasis

- **Bold** for defined terms and binding constraints on the first use only.
- *Italic* for emphasis within a sentence and for variable names in prose.
- `Monospace` for anything a machine reads: feature names, tier labels, flags, file paths,
  API fields. If a reviewer could grep your codebase for the string, set it in monospace.
- Never underline. Never ALL CAPS for emphasis (reserve caps for genuinely binding words such as
  NEVER and MUST, used sparingly).

## 3. Page layout

- **US Letter**, portrait. OSF is US-centric and reviewers print on Letter.
- **Page numbers**, bottom centre. A PAP is cited by page in reviews and IRB correspondence.
- **No running headers** with the author or institution — they are the most commonly missed
  anonymity leak (section 6).
- **No line numbers** unless a journal's review process requires them; they are for manuscripts,
  not registrations.
- Keep the document **under 15 pages**. A PAP longer than that is usually mixing the plan with a
  literature review; move background to the paper.

## 4. Structure and the table of contents

### 4.1 Required sections: the OSF Preregistration template, exactly

**House PAPs use the OSF Preregistration template's top-level sections, in the template's
order** — this is what OSF's registration form expects and what every existing PAP in this repo
uses (`voting-reforms-wave2` is the reference). Do not invent a free-form outline, however
sensible; a reviewer filling in the OSF form maps your document onto these headings, and a
nonstandard outline makes them do that mapping themselves.

1. **Study Information** — Title; Description; Hypotheses (for a descriptive registration:
   numbered research questions, plus any directional hypotheses, each with its test. State
   explicitly whether the registration is confirmatory or descriptive; reviewers assume
   confirmatory otherwise).
2. **Design Plan** — Study type; Blinding; Study design; Randomization.
3. **Sampling Plan** — Existing data (use OSF's canonical phrase, e.g. "Registration prior to
   creation of data"); Explanation of existing data (pilot/development data disclosed here);
   Data collection procedures; Sample size; Sample size rationale; Stopping rule.
4. **Variables** — Manipulated variables; Measured variables; Indices (composite scores and
   decision rules live here, fully specified).
5. **Analysis Plan** — Statistical models; Inference criteria; Data exclusion; Missing data;
   Exploratory analysis (the deviations policy lives here); Sensitivity analyses. Additional
   subsections (e.g. a classifier protocol, a labeling protocol) go inside Analysis Plan, not at
   the top level.
6. **Other** — ethics/IRB statement (per section 6, placeholder form in the anonymous build) and
   data/code availability.

A measurement study without manipulations still keeps the template headings and says "None"
under Manipulated variables — an explicit "None" tells the reviewer the omission is deliberate.

### 4.2 Table of contents

- **Include a TOC when the document exceeds 6 pages or 8 top-level sections.** Below that it
  costs a page and earns nothing.
- **Depth 2** (`##` and `###`). Depth 3 produces a TOC longer than some sections.
- Sections must be **numbered**, and numbering must be stable. Reviewers, IRB correspondence, and
  the eventual paper all cite the PAP by section number.

### 4.3 Cross-references must resolve — and always say "section"

**House rule: we never use the section symbol (§). Write the word "section", lowercase
mid-sentence.** "§4.3" reads as legalese, screen readers mangle it, and it invites the
silent-glyph failure of section 2.1. In prose write "see section 4.3"; in LaTeX-form PAPs write
`section~\ref{sec:label}` (the tie prevents a bad line break) — never `\S\ref{...}`, which
renders the symbol.

Cross-references are how a protocol is actually read — a reader jumps to the decision rule rather
than reading linearly. They are also fragile: deleting or renumbering a section silently breaks
every hand-numbered reference to it, and nothing in the build catches it. Labeled
`\ref{sec:...}` references are the safer form — an unresolved label at least renders as a visible
"??" — which is why the OSF-template PAPs use them.

**Verify before every registration:**

```bash
# hand-numbered references: every "section N" must exist as a heading
grep -oE 'section [0-9]+(\.[0-9]+)?' pap/YOUR_PLAN.qmd | sort -u
grep -nE '^#{2,3} [0-9]|\\(sub)*section\{' pap/YOUR_PLAN.qmd
# labeled references: no unresolved refs in the PDF, and no stray section symbols
pdftotext pap/YOUR_PLAN.pdf - | grep -cE '\?\?|§'   # must print 0
```

Reconcile the lists by eye. If a section has been cut, either repoint the reference or restate
the content inline — never leave a pointer to a section that no longer says what it used to.

## 5. Tables, figures, and numbers

- **Tables:** in a pipe table, the dash counts in the separator row set the column proportions in
  the PDF. Tune them. An unbalanced table wraps short labels across three lines and breaks across
  a page with dead space above it.
- A table that splits across pages is acceptable only if it genuinely cannot fit on one. If it
  splits with whitespace left on the previous page, the columns need rebalancing.
- **Always look at the rendered pages** before registering. The glyph check in section 2.1 catches
  character loss; only your eyes catch a table wrapping badly:
  ```bash
  pdftoppm -png -r 100 pap/YOUR_PLAN.pdf /tmp/page && open /tmp/page-1.png
  ```
- **Report the numbers you will actually compute.** If the plan says a bound is 5.8%, compute it
  rather than estimating; a reviewer will check, and a wrong arithmetic claim in a PAP undermines
  the parts they cannot check.
- State sample sizes as **targets with an inequality** (≥ 6,000) unless a number is genuinely
  fixed. A bare "6,000" registers a commitment you may not be able to keep, and any shortfall then
  reads as a deviation.

## 6. Anonymity

OSF registrations are frequently used for blinded peer review, and a PAP leaks identity more
easily than a manuscript does — it is full of operational detail. **Maintain two builds** whenever
blinded review is possible: an identified version and an anonymous one, from the same source with
a flag.

### 6.1 What identifies you

Content:

- Author names, affiliations, and acknowledgments.
- **IRB protocol numbers** — these identify the institution as precisely as naming it.
- **Funding and grant numbers** — usually enough to identify the PI.
- **Repository and project URLs** — `github.com/<username>`, an OSF project link whose contributor
  list is public, a lab website.
- **Institutional service hostnames.** Survey platform URLs are the classic miss:
  `dartmouth.co1.qualtrics.com` names the institution in a string most authors never think of as
  identifying. Scrub survey IDs, panel account identifiers, and any `*.edu` hostname.
- **Absolute file paths** in appendices or code listings (`/Users/jsmith/...`).
- Self-citation in the identifying voice ("extending our earlier work (Smith 2024)"). Cite in the
  third person or mark as `[CITATION WITHHELD]`.

Metadata — invisible on the page and routinely missed:

- PDF `/Author`, `/Title`, `/Creator`, `/Subject` fields. pandoc writes `/Author` from YAML
  `author:`, and LaTeX's hyperref writes `pdfauthor`.
- Document properties set by the editor that produced any embedded figures.

**Check metadata before uploading:**

```bash
pdfinfo pap/YOUR_PLAN.pdf | grep -iE 'author|title|subject|creator|producer'
# stricter, if exiftool is installed:
exiftool -Author -Creator -Producer -Title pap/YOUR_PLAN.pdf
```

The anonymous build must have no `/Author` value. Scrubbing after the fact works
(`exiftool -all:all= file.pdf`) but is a patch; better to build without the metadata.

### 6.2 Practical rules

- Write the source so the identifying material is **confined to a title block and an ethics
  section**. Scattering affiliations through the prose makes an anonymous build impossible to
  produce reliably.
- Keep an explicit placeholder in the anonymous version rather than deleting the section, so
  reviewers can see that ethics approval exists: *"IRB approval was obtained from the authors'
  institution; protocol number withheld for anonymous review."*
- Use OSF's **anonymized view-only link** for blinded review rather than making the project
  public. Verify it by opening it in a private browsing window.
- **Never anonymize by deleting the ethics content entirely.** A PAP with no ethics statement
  reads as a protocol that never had approval, which is worse than one that withholds a number.

## 7. Registration hygiene

- **Register before collecting data.** A PAP registered afterwards is a description, not a
  pre-registration, and should say so.
- State the **status of data collection** honestly, including pilot data used to build
  instruments. Reviewers are far more forgiving of disclosed pilot work than of discovered pilot
  work.
- **Freeze what the plan depends on.** If the plan references a scoring rule or model version,
  record the version identifier and the commit hash in the PAP, so "scoring version 3" is
  recoverable years later.
- **Deviations** get a timestamped entry in the OSF wiki and a table in the paper. Do not
  silently amend a registered PAP — register a new version.
- Anything not specified in the PAP is **exploratory**, and the paper must label it so. Write the
  PAP with that in mind: specify what you intend to claim, and accept the exploratory label for
  the rest rather than writing vague rules that appear to cover everything.

## 8. Pre-registration checklist

Run through this immediately before uploading to OSF.

**Build**
- [ ] PDF rebuilt from the current source (not a stale artifact)
- [ ] Glyph check passes — no dropped characters (section 2.1)
- [ ] `pdffonts` shows a Bold face for the body font — bold is not silently rendering regular (section 2.1)
- [ ] Rendered pages visually inspected; no broken tables or overfull lines
- [ ] Under 15 pages

**Content**
- [ ] Every cross-reference resolves; no section symbol (§) anywhere — the word "section" only (section 4.3)
- [ ] Status-of-data-collection statement present and accurate
- [ ] Sample sizes stated as targets/inequalities where not fixed
- [ ] Every stated numeric bound has actually been computed
- [ ] Confirmatory vs descriptive stated explicitly
- [ ] Deviations policy present

**Anonymity** (if blinded review is possible)
- [ ] No names, affiliations, acknowledgments, or funding identifiers
- [ ] No IRB protocol number; withheld-for-review placeholder present instead
- [ ] No institutional hostnames, survey IDs, repo URLs, or absolute file paths
- [ ] PDF metadata carries no author (`pdfinfo` / `exiftool`)
- [ ] OSF anonymized view link opens cleanly in a private window

**Record**
- [ ] Source and PDF committed; commit hash noted
- [ ] Version identifiers for any referenced code frozen in the text
