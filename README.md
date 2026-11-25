# rexx-lint

A static analysis tool for Rexx source code.

## Purpose

- Checking a Rexx source file for errors and questionable idioms before running it
- Checking a file for dialect-specific issues before porting it to another Rexx environment
- Enforcing coding standards across a Rexx codebase
- Vetting AI-generated Rexx code before presenting it to the user

rexx-lint is a style and readability checker as much as a correctness
checker. Most of what it flags is legal Rexx that runs without error --
the point is to warn about code that is likely to confuse a human
reader or trip up a maintainer later, not just code that's outright
wrong.

## Status

Early development. The parser infrastructure is provided by Josep Maria Blasco's
[Rexx Parser](https://github.com/JosepMariaBlasco/rexx-parser) (also distributed
as part of [net-oo-rexx](https://github.com/RexxLA/net-oo-rexx)) -- an AST/element
parser for Rexx, ooRexx, and Executor, written in ooRexx itself.

Run the Rexx Parser's own `setenv` script (or otherwise add its `bin/` directory
to `PATH`) before running rexx-lint or its tests; run rexx-lint's own `setenv`
script too, so its `bin/`, `lib/`, and `checks/` directories resolve regardless
of current working directory.

Seven checks are implemented and tested -- see "Checks (implemented)" below;
every check originally planned is now in place. Suggestions for more are
welcome (see "Collaboration").

```
rexx bin/rexx-lint.rex [options] file.rex [file2.rex ...]
rexx tests/run-tests.rex
```

Options:

- `--dialect=DIALECT` -- target dialect for every file given; checks whose
  advice holds only in some dialects run only there (see "Dialect support"
  below). Without
  this flag, each file's own `extproc`/shebang line is consulted instead --
  see "Dialect support" for what that does.
- `--checks=A,B,C` -- run only these checks, by name, ignoring the default
  full set.
- `--disable=A,B,C` -- run the default full set except these checks.
- `--config=PATH` -- read the active-check list from `PATH` instead of the
  default `.rexxlintrc`.

`--checks` and `--disable` are mutually exclusive with each other, but
either one on the command line overrides a config file. With neither
given, a config file is used if one is found -- an explicit `--config=`
path, or, failing that, a file named `.rexxlintrc` in the current
directory. With no CLI selection and no config file, every check runs.

`.rexxlintrc` format: one check name per line; blank lines and lines
starting with `#` are ignored.

## Dialect support

The `--dialect` option selects the target dialect for every file passed on
that run: `classic`, `oorexx`, `orexx` (IBM Object REXX on OS/2 and
ArcaOS), `regina`, `zvm`, `omvs`, `tso`, `netrexx`, `executor`, `tutor`
(RXU, the Rexx Preprocessor for Unicode in Josep Maria Blasco's Unicode
Tools Of Rexx, <https://rexx.epbcn.com/TUTOR/>).

Without `--dialect`, each file's own `extproc`/shebang line is consulted
instead (see `lib/ExtprocDialect.cls`), since a mixed real-world collection
routinely has files that aren't Rexx at all alongside ones that are:

- A file whose `extproc`/shebang plainly names a non-Rexx interpreter
  (`perl`, `python`, a POSIX shell, ...) is reported and skipped before it
  ever reaches the parser -- same outcome as a genuine parse failure (exit
  code 3), but with a clear reason instead of a raw parser error.
- A `.cmd` file with no `extproc` line that does not begin with a
  comment in line one, column one, is a batch file, not Rexx: an OS/2 REXX
  procedure must start with a comment there, which is what distinguishes
  it from a batch file (*OS/2 Procedures Language 2/REXX*, "Writing a REXX
  Procedure"). It is reported as "not Rexx (a batch file ...)" and skipped
  (exit code 3).
- A cREXX source -- its `extproc`/shebang names a cREXX tool (`crexx`,
  `rxc`, `rxvm`, `rexxscript`, ...), or, with neither line, it has a `.crexx` or
  `.crx` extension -- is reported as unsupported and skipped (exit code 3).
  cREXX Level B is a typed Rexx-family language the Rexx Parser cannot read,
  and the "rexx" in `crexx`/`rexxscript` would otherwise fall through to the
  `oorexx` fallback below. `options levelb` in the body is not consulted.
- An OS/2 `extproc` line in line one is blanked before parsing: CMD.EXE
  reads it, and the REXX procedure's opening comment follows it, but it is
  not Rexx. Blanking rather than deleting keeps the line numbers.
- A leading UTF-8 byte-order mark is stripped so linting can continue (the
  Rexx Parser rejects it as an invalid character), but never silently: it is
  reported as a `utf8-bom` finding at 1:1. Interpreters may reject a BOM
  (e.g., ooRexx 5.2, which gave Error 13.1 in every case tried: before a
  comment, code, or a shebang) or miss a first-line comment, `extproc` or
  shebang that must start at byte 1, so it cannot be treated as harmless.
  No supported dialect accepts one: OREXX does not support Unicode source,
  and Executor, for all its Unicode work, reads source the way ooRexx does
  (its scanner treats 'EF'x as an invalid character, Error 13.1; it
  neutralizes only a leading `#!`); RXU, too, reports a BOM in a `.rxu`
  file as Syntax error 13. The warning is therefore given in every
  dialect.
  UTF-16/32 files are not handled.
- A file with no `extproc`/shebang line and a `.rxu` extension is TUTOR
  (`tutor`): `.rxu` is what RXU reads by default, and no other Rexx uses
  it. A shebang naming `rxu` does the same.
- A file naming a recognized Rexx interpreter (`regina`, ...) gets that
  dialect. A file naming an *unrecognized* interpreter whose name still
  contains "rexx" is treated as some Rexx variant this tool just doesn't
  have a specific entry for, and falls back to `oorexx`.
- A file with no `extproc`/shebang line at all -- true of every genuine
  Rexx file seen in real-world testing, since the convention exists
  specifically to route *away* from the system's default interpreter --
  is taken to be classic Rexx, unless its code uses ooRexx-only syntax
  (`~`, `~~`, `[ ]`, `::` directives, or environment symbols such as
  `.Array`). Then it is treated as ooRexx, and a `note` (not counted as a
  finding) says which construct decided it, e.g. "dialect inferred as
  ooRexx from '~' (message operator)".
- An interpreter name that's neither in the known-dialect table, the
  known-non-Rexx table, nor "rexx-shaped" by name is left alone entirely --
  this tool doesn't know what it is, and says so by doing nothing, rather
  than guessing either way. The parser's own attempt (and its normal
  parse-failure handling) is what actually decides that file's fate.

The dialect then decides which checks run:

- `nested-builtin-call` gives object-oriented advice (chained string
  methods), so it runs only when the dialect is `oorexx`, `orexx`,
  `executor`, `tutor` or `netrexx`: named by `--dialect`, by the file's own
  `extproc`/shebang or by a `.rxu` extension, or inferred from ooRexx
  syntax in the code. `stem-count-loop` (`.Array` with `DO OVER`) runs the
  same way for `oorexx`, `executor` and `tutor`. Neither
  runs for a file that names nothing and uses only classic Rexx.
- `dialect-mismatch` runs only for a file explicitly marked `classic`,
  `regina`, `zvm`, `omvs` or `tso`.
- `backslash-escape` does not run for `netrexx`, which does have backslash
  escapes in string literals.
- Every other check runs for every dialect.

The dialect also sets the Rexx Parser's mode (`lib/DialectParser.cls`):
`zvm`, `tso` and `omvs` files are parsed in its CMS mode, `executor`
files in its Executor mode, and `tutor` files in its UNICODE mode, which
reads the TUTOR string suffixes (`"abc"Y`, `"..."P`, `"..."G`, `"..."T`,
`"E9"U`, `"(Bell)"U`) as single strings -- in the default mode `"abc"Y` is
`"abc"` abutted to the variable `Y` -- and adds the TUTOR built-in
functions (`BYTES`, `CODEPOINTS`, `GRAPHEMES`, `TEXT`, `C2U`, `U2C`,
`N2P`, `P2N`, `STRINGTYPE`, `UNICODE`, `UTF8`, `ENCODE`, `DECODE`), so
`bif-signature` checks their arguments. Every other dialect uses the
default (ooRexx) mode. Those modes accept the NOT spellings the dialects allow beyond
ooRexx's backslash, `'AA'x` and `'AC'x`: the slash in `/=` and `/==`, and
the NOT sign U+00AC encoded in UTF-8, plus, for Executor, the circumflex
(`^=`, `^>`, ...). CMS mode rejects ooRexx syntax, so a file that fails to
parse in CMS mode is parsed again in the default mode, where
`dialect-mismatch` can report the ooRexx constructs; only if that also
fails is the file reported as unparseable, with the error from CMS mode.
The Executor and UNICODE modes accept all of ooRexx, so a failure there is
reported at once: a retry would hide real errors, such as an invalid
TUTOR U string (`"D800"U`, a surrogate), which the default mode reads as
`"D800"` abutted to the variable `U`. A parse failure is reported with
the parser's specific cause when it gives one, e.g. "Invalid Unicode
codepoint 'D800'".

**EBCDIC is not supported.** rexx-lint and the Rexx Parser read source
only in an ASCII-based code page, such as ISO-8859-*, UTF-8 or code page
850. EBCDIC is not ASCII-based; nearly every character has a different
code. A z/VM, TSO/E or z/OS data set must be converted to an ASCII-based
code page before it is linted. The code translation must convert the
logical NOT to `'AA'x` or `'AC'x`.

## Checks (implemented)

- **`shadowed-special-vars`** -- flags any assignment-like use of `RESULT`,
  `RC`, or `SIGL` (plain assignment, PARSE targets, USE ARG, DO/LOOP control
  and COUNTER variables, EXPOSE/USE LOCAL/PROCEDURE EXPOSE/DROP), using the
  parser's own `isAssigned` element attribute.
- **`keyword-as-variable`** -- flags a simple variable whose name is also a
  Rexx/ooRexx keyword instruction, keyword clause, or common subkeyword
  (`class = 5`, `do to = 1 to 10`, etc.). Legal Rexx, since keywords aren't
  reserved words, but a style hazard for the reader. See
  `checks/KeywordAsVariable.cls` for the word list and how it was derived.
  Reported once per variable, at its first use, with the number of uses.
- **`signal-control-flow`** -- flags `SIGNAL` used as an unconditional jump
  (a label, `SIGNAL VALUE expr`, etc.) rather than to arm/disarm a condition
  trap (`SIGNAL ON`/`SIGNAL OFF`, not flagged). `SIGNAL` drops the entire
  active call stack, unlike `CALL` -- including `CALL ON`, which is not
  flagged, since it preserves the stack regardless of form.
- **`backslash-escape`** -- flags a backslash inside a string literal
  followed by a letter that looks like a C/Python/JS-style escape code
  (`\n`, `\t`, `\\`, etc.). No Rexx dialect except NetRexx has backslash
  escapes in string literals; elsewhere a backslash in a string is always
  two literal characters, not an escape sequence -- a silent, easy-to-miss bug for anyone coming from
  a language where it is one.
- **`stem-paren-expression`** -- flags `stem.(expression)`, the classic
  mistaken attempt at indirect/computed stem-tail access. It isn't that in
  any dialect; it calls a routine literally named `STEM.` (trailing dot
  included), which either fails outright or silently calls the wrong
  thing. Classic Rexx has no indirect-tail syntax:
  set a variable first and use `stem.var`. In ooRexx only, `stem.[expr]`
  works, or use a real collection object.
- **`stem-count-loop`** -- flags `DO var = ... TO stem.0` (and the `LOOP`
  synonym), a manually-counted stem simulating an array. Superseded by
  `.Array` with `do over` -- except when the stem was filled by something
  else: `address ... with output stem`, or a function such as `SysFileTree`
  that returns its results in a stem. This purely syntactic check can't
  tell those apart from the array-simulation case; see the check class's
  own docstring. ooRexx, Executor and TUTOR only (see "Dialect support").
- **`nested-builtin-call`** -- flags a built-in function call whose first
  argument is itself an immediate built-in call (`translate(strip(x))`),
  as a candidate for chained-method style (`x~strip~translate`). The outer
  function must be a String method in the target dialect -- for ooRexx,
  Executor and TUTOR (whose string classes subclass String), as the
  running interpreter reports; for OREXX, the String
  class's methods in its reference (REXX.INF), which has no `LOWER` or
  `UPPER`; for NetRexx, the REXX class's built-in methods (NetRexx 4.02
  Language Reference). The inner call need not be one: `strip(linein(f))`
  becomes `linein(f)~strip`, while `linein(strip(f))` is not flagged.
  For NetRexx the advice is in its own notation (`x.strip.translate`).
  Deliberately narrow: only the immediately-nested case is flagged, not a
  nested call as a later argument or more than one level deep. ooRexx,
  OREXX, Executor, TUTOR and NetRexx only (see "Dialect support").
- **`dialect-mismatch`** -- flags ooRexx-only syntax (`~`, `~~`, `[ ]`,
  `::` directives) in a file explicitly marked as a non-ooRexx dialect,
  where it will not run. Environment symbols are not flagged there: in
  those dialects `.TRUE` is a legal constant symbol. One finding per kind
  of construct, with the number of uses.
- **`bif-signature`** -- checks a built-in function call against that
  function's signature: too many or too few arguments, an omitted required
  argument, and a literal argument that can't be right (a negative length,
  a position of 0, a non-number where a number is required, an option
  letter the function doesn't accept). Uses Josep Maria Blasco's own BIF
  table (`.Parser.BIFInfo`) rather than a copy, and is modelled on his
  `rxcheck` utility's BIF check, but reports every problem instead of
  stopping at the first. Only constants are type-checked, and BIFs with
  special argument rules (`D2C`, `MAX`, `STREAM`, the stream-I/O family,
  ...) get only the count and omitted-argument checks.
- **`boolean-comparison`** -- flags a boolean compared with a constant:
  `if flag = .false`, `if abbrev(a, b) = 0`, `if s~hasIndex(k) = 1`,
  `if (a > b) = '1'`. A boolean is already a condition; use it, or its
  negation with the NOT operator, directly. Any
  comparison with `.true` or `.false` is flagged; one with 0 or 1 only when
  the other side is known to be boolean (ABBREV, two-argument DATATYPE,
  RexxUtil's SysFileExists and SysIsFile family, methods such as
  `hasIndex`, `isEmpty` and `startsWith`, or a parenthesized comparison).
  A variable or numeric expression compared with 0 or 1 (a count, a
  position, a return code) is not flagged, and neither is a USE ARG
  default.

## Checks (planned)

None currently -- all originally-planned checks are implemented. Open to
suggestions; see "Collaboration" below.

## Real-world validation corpus

`samples/real-world/` holds real, third-party Rexx source (with
redistribution rights confirmed per file) used to validate rexx-lint
against code this project didn't write itself, beyond the synthetic
`tests/fixtures/` cases. See `samples/real-world/README.md` for what's
there and why. (`local-test-data/`, gitignored, holds additional
real-world files used the same way but without clear redistribution
rights -- local-only, never committed.)

## Platform

Developed on ArcaOS; Linux compatibility is a requirement from the start. Targets submission to RexxLA.

The Rexx sources are Latin-1 (ISO 8859-1), declared in `.editorconfig`:
the logical-NOT operator is written as the NOT sign (U+00AC), which is
byte `'AC'x` in Latin-1, not as
a backslash. ooRexx reads source as single bytes, so it cannot take UTF-8
here; set your editor to Latin-1 for `*.rex` and `*.cls`.

## Collaboration

Contributions and issue reports are welcome. If you have additional checks to suggest, or experience with Rexx dialects not yet covered, please open an issue or pull request, or incorporate whatever is useful into your own work.

## Author

Seymour J. Metz (H: Shmuel שמואל בן לייביש ולאה)
[smetz3@gmu.edu](mailto:smetz3@gmu.edu)
[mason.gmu.edu/~smetz3](https://mason.gmu.edu/~smetz3)
GitHub: [shmuelmetz](https://github.com/shmuelmetz)

## License

[MIT](LICENSE)
