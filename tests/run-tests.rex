/* run-tests.rex -- fixture-based regression tests for rexx-lint.
 *
 * Requires the Rexx Parser to be on the program search path (run
 * its setenv script first). Run from anywhere; paths below are
 * relative to this file's own directory.
 */

parse arg argLine
exit main(argLine)

::requires 'Rexx.Parser.cls'
::requires 'Diagnostic.cls'
::requires 'CheckSelector.cls'
::requires 'ExtprocDialect.cls'
::requires 'ShadowedSpecialVars.cls'
::requires 'KeywordAsVariable.cls'
::requires 'SignalControlFlow.cls'
::requires 'BackslashEscape.cls'
::requires 'StemParenExpression.cls'
::requires 'BooleanComparison.cls'
::requires 'DialectParser.cls'
::requires 'StemCountLoop.cls'
::requires 'NestedBuiltinCall.cls'
::requires 'BifSignature.cls'
::requires 'DialectMismatch.cls'
::requires 'OoRexxSyntax.cls'

::routine main
  use strict arg argLine

  here = filespec('location', .context~package~name)

  failures = 0
  failures = failures + assertFindingCount(here'fixtures/shadowed-vars-bad.rex', .ShadowedSpecialVars~new, 15)
  failures = failures + assertFindingCount(here'fixtures/shadowed-vars-good.rex', .ShadowedSpecialVars~new, 0)
  failures = failures + assertFindingCount(here'fixtures/keyword-as-variable-bad.rex', .KeywordAsVariable~new, 2)
  failures = failures + assertFindingCount(here'fixtures/keyword-as-variable-good.rex', .KeywordAsVariable~new, 0)
  failures = failures + assertFindingCount(here'fixtures/keyword-as-variable-53.rex', .KeywordAsVariable~new, 4)
  failures = failures + assertFindingCount(here'fixtures/keyword-as-variable-53-good.rex', .KeywordAsVariable~new, 0)
  failures = failures + assertFindingCount(here'fixtures/signal-control-flow-bad.rex', .SignalControlFlow~new, 2)
  failures = failures + assertFindingCount(here'fixtures/signal-control-flow-good.rex', .SignalControlFlow~new, 0)
  failures = failures + assertFindingCount(here'fixtures/backslash-escape-bad.rex', .BackslashEscape~new, 3)
  failures = failures + assertFindingCount(here'fixtures/backslash-escape-good.rex', .BackslashEscape~new, 0)
  failures = failures + assertFindingCount(here'fixtures/backslash-escape-known-limitation.rex', .BackslashEscape~new, 2)
  failures = failures + assertFindingCount(here'fixtures/stem-paren-expression-bad.rex', .StemParenExpression~new, 1)
  failures = failures + assertFindingCount(here'fixtures/stem-paren-expression-good.rex', .StemParenExpression~new, 0)
  failures = failures + assertFindingCount(here'fixtures/stem-count-loop-bad.rex', .StemCountLoop~new, 1)
  failures = failures + assertFindingCount(here'fixtures/stem-count-loop-good.rex', .StemCountLoop~new, 0)
  failures = failures + assertFindingCount(here'fixtures/nested-builtin-call-bad.rex', .NestedBuiltinCall~new, 2)
  failures = failures + assertFindingCount(here'fixtures/nested-builtin-call-good.rex', .NestedBuiltinCall~new, 0)
  failures = failures + assertFindingCountIn(here'fixtures/nested-builtin-call-dialects.rex', .NestedBuiltinCall~new, 'oorexx', 4)
  failures = failures + assertFindingCountIn(here'fixtures/nested-builtin-call-dialects.rex', .NestedBuiltinCall~new, 'orexx', 3)
  failures = failures + assertFindingCountIn(here'fixtures/nested-builtin-call-dialects.rex', .NestedBuiltinCall~new, 'netrexx', 4)
  /* TUTOR: parsed in the Rexx Parser's UNICODE mode, which adds the TUTOR
   * built-in functions; in the default mode they are user functions. */
  failures = failures + assertDialectFindingCount(here'fixtures/tutor-bif-arity.rxu', 'tutor', .BifSignature~new, 2)
  failures = failures + assertDialectFindingCount(here'fixtures/tutor-bif-arity.rxu', 'oorexx', .BifSignature~new, 0)
  failures = failures + assertDialectFindingCount(here'fixtures/tutor-strings.rxu', 'tutor', .NestedBuiltinCall~new, 1)
  /* An invalid U string is a parse failure in tutor, with the parser's
   * cause, not hidden by a retry in the default mode. */
  failures = failures + assertParseFails(here'fixtures/tutor-bad-ustring.rxu', 'tutor', ,
     "Invalid Unicode codepoint 'D800'")
  failures = failures + assertFindingCount(here'fixtures/dialect-mismatch-bad.rex', .DialectMismatch~new, 4)
  failures = failures + assertFindingCount(here'fixtures/dialect-mismatch-good.rex', .DialectMismatch~new, 0)
  failures = failures + assertFindingCount(here'fixtures/boolean-comparison-bad.rex', .BooleanComparison~new, 73)
  failures = failures + assertFindingCount(here'fixtures/boolean-comparison-good.rex', .BooleanComparison~new, 0)
  /* Parsed in the dialect's Rexx Parser mode: every NOT spelling it accepts. */
  failures = failures + assertDialectFindingCount(here'fixtures/boolean-comparison-cms.rex', 'zvm', .BooleanComparison~new, 38)
  failures = failures + assertDialectFindingCount(here'fixtures/boolean-comparison-cms.rex', 'tso', .BooleanComparison~new, 38)
  failures = failures + assertDialectFindingCount(here'fixtures/boolean-comparison-executor.rex', 'executor', .BooleanComparison~new, 44)
  /* ooRexx syntax fails in CMS mode; the default-mode retry lets
   * dialect-mismatch report it. */
  failures = failures + assertDialectFindingCount(here'fixtures/dialect-mismatch-bad.rex', 'zvm', .DialectMismatch~new, 4)
  failures = failures + assertSignCount(here'fixtures/dialect-mismatch-bad.rex', 5, ,
     'ooRexx syntax found: ~, ~~, [], :: and an environment symbol')
  failures = failures + assertSignCount(here'fixtures/dialect-mismatch-good.rex', 1, ,
     'classic file: only the environment-symbol-shaped constant .TRUE')

  /* CheckSelector.cls unit tests -- tested directly in-process rather
   * than via a CLI subprocess. address system does support this (a
   * simple one-argument call works fine, verified via trace i), but
   * a command string with two quoted, backslash-laden path arguments
   * specifically and reproducibly fails silently (rc=0, no output,
   * no error) even though the identical string runs correctly both
   * typed directly and via the child's own ::REQUIRES resolution --
   * confirmed with trace i that the constructed command string
   * itself is byte-for-byte correct either way. Recorded as a real
   * finding in AI-Priming/ooRexx/RULES.md rather than chased further;
   * testing the selection logic directly sidesteps it entirely and
   * is more in keeping with how every other check here is tested. */
  allChecks = .Array~of(.ShadowedSpecialVars~new, .KeywordAsVariable~new, .SignalControlFlow~new)
  failures = failures + assertSelectedNames( ,
     .CheckSelector~select(allChecks, 'shadowed-special-vars', '', ''), ,
     'shadowed-special-vars', '--checks= selects only the named check')
  failures = failures + assertSelectedNames( ,
     .CheckSelector~select(allChecks, '', 'keyword-as-variable', ''), ,
     'shadowed-special-vars signal-control-flow', ,
     '--disable= excludes the named check, keeps the rest')
  failures = failures + assertSelectedNames( ,
     .CheckSelector~select(allChecks, '', '', ''), ,
     'shadowed-special-vars keyword-as-variable signal-control-flow', ,
     'no selection at all returns every check')

  configFile = here'fixtures/sample.rexxlintrc'
  call lineout configFile, '# comment and a blank line follow'
  call lineout configFile, ''
  call lineout configFile, 'signal-control-flow'
  call stream configFile, 'c', 'close'
  failures = failures + assertSelectedNames( ,
     .CheckSelector~select(allChecks, '', '', configFile), ,
     'signal-control-flow', ,
     '--config=PATH selects the names listed in the file, skipping blanks/comments')

  /* ExtprocDialect.cls unit tests -- written to small temp files
   * under this fixtures directory (cleaned up after) since the class
   * reads a file's own leading lines directly, not parser output.
   * assertDetect(dir, fname, line1, line2, expectInterp, expectDialect,
   * expectIsNonRexx, expectSource, label). Pass '' for line2 when the
   * fixture is only one line long. */
  extprocDir = here'fixtures/'
  failures = failures + assertDetect(extprocDir, 'perl-extproc.tmp', ,
     'extproc G:\emx\bin\perl -STw', '', ,
     'G:\emx\bin\perl', '', .True, 'extproc', ,
     'extproc perl -- known non-Rexx interpreter')
  failures = failures + assertDetect(extprocDir, 'perl-shebang-env.tmp', ,
     '#!/usr/bin/env perl', '', ,
     'perl', '', .True, 'shebang', ,
     '#!/usr/bin/env perl -- interpreter taken from after env')
  failures = failures + assertDetect(extprocDir, 'regina.tmp', ,
     'extproc regina', '', ,
     'regina', 'regina', .False, 'extproc', ,
     'extproc regina -- known Rexx dialect from the table')
  failures = failures + assertDetect(extprocDir, 'oorexx-bare.tmp', ,
     'extproc rexx', '', ,
     'rexx', 'oorexx', .False, 'extproc', ,
     'extproc rexx -- bare name not in the table, falls back to oorexx')
  failures = failures + assertDetect(extprocDir, 'unknown-nonrexx.tmp', ,
     'extproc frobnicate', '', ,
     'frobnicate', '', .False, 'extproc', ,
     'extproc frobnicate -- unrecognized, not rexx-shaped, left unknown')
  failures = failures + assertDetect(extprocDir, 'unknown-rexxish.tmp', ,
     'extproc myrexxvariant', '', ,
     'myrexxvariant', 'oorexx', .False, 'extproc', ,
     'extproc myrexxvariant -- unrecognized but rexx-shaped by name')
  failures = failures + assertDetect(extprocDir, 'no-marker.tmp', ,
     '/* just a comment */', 'say "hi"', ,
     '', '', .False, 'none', ,
     'no extproc/shebang at all -- true of every genuine Rexx file seen')
  failures = failures + assertDetect(extprocDir, 'batch.cmd', ,
     'ECHO ON', 'SETLOCAL', ,
     'CMD.EXE', '', .True, 'batch', ,
     '.cmd whose first line is not a comment -- an OS/2 batch file')
  failures = failures + assertDetect(extprocDir, 'batch-rexx.cmd', ,
     '/* REXX */', 'say 1', ,
     '', '', .False, 'none', ,
     '.cmd that begins with a comment -- Rexx')
  failures = failures + assertDetect(extprocDir, 'batch-indented.cmd', ,
     '  /* REXX */', 'say 1', ,
     'CMD.EXE', '', .True, 'batch', ,
     '.cmd with blanks before the opening comment -- a batch file (column one)')
  failures = failures + assertDetect(extprocDir, 'batch-perl.cmd', ,
     'extproc perl -Sx', '', ,
     'perl', '', .True, 'extproc', ,
     '.cmd with extproc perl -- the extproc decides, not the batch rule')
  failures = failures + assertDetect(extprocDir, 'not-batch.rex', ,
     'say 1', '', ,
     '', '', .False, 'none', ,
     '.rex with no comment -- the batch rule is for .cmd only')
  failures = failures + assertDetect(extprocDir, 'prog.rxu', ,
     'say "E9"U', '', ,
     '', 'tutor', .False, 'extension', ,
     '.rxu with no extproc/shebang -- TUTOR by extension')
  failures = failures + assertDetect(extprocDir, 'rxu-shebang.tmp', ,
     '#!/usr/bin/env rxu', '', ,
     'rxu', 'tutor', .False, 'shebang', ,
     '#!/usr/bin/env rxu -- TUTOR from the table')

  failures = failures + assertUnsupported(extprocDir, 'crexx-shebang.tmp', ,
     '#!/usr/bin/env crexx', '', 'cREXX', 'shebang', ,
     '#!/usr/bin/env crexx -- cREXX, not misfiled as ooRexx')
  failures = failures + assertUnsupported(extprocDir, 'crexx-extproc.tmp', ,
     'extproc rxvm', '', 'cREXX', 'extproc', ,
     'extproc rxvm -- cREXX VM named by extproc')
  failures = failures + assertUnsupported(extprocDir, 'rexxscript.tmp', ,
     '#!/usr/bin/rexxscript', '', 'cREXX', 'shebang', ,
     '#!/usr/bin/rexxscript -- name contains rexx, still cREXX')
  failures = failures + assertUnsupported(extprocDir, 'prog.crexx', ,
     'options levelb', 'say 1', 'cREXX', 'extension', ,
     '.crexx extension with no shebang/extproc')
  failures = failures + assertUnsupported(extprocDir, 'bom-shebang.tmp', ,
     x2c('EFBBBF') || '#!/usr/bin/env crexx', '', 'cREXX', 'shebang', ,
     'UTF-8 BOM before #!/usr/bin/env crexx -- BOM ignored')
  failures = failures + assertDetect(extprocDir, 'bom-extproc.tmp', ,
     x2c('EFBBBF') || 'extproc perl -STw', '', ,
     'perl', '', .True, 'extproc', ,
     'UTF-8 BOM before extproc perl -- BOM ignored')
  failures = failures + assertParseSource(extprocDir, 'extproc-first.cmd', ,
     'extproc d:\os2\cmd.exe', '/* REXX */', 'rc = 1', 3, '', 1, ,
     'EXTPROC in line one is blanked; the rest parses, line numbers kept')
  failures = failures + assertParseSource(extprocDir, 'bom-extproc.cmd', ,
     x2c('EFBBBF') || 'EXTPROC REXX', '/* REXX */', 'rc = 1', 3, '', 1, ,
     'BOM and EXTPROC in line one: both removed')
  failures = failures + assertParseSource(extprocDir, 'plain.cmd', ,
     '/* REXX */', 'rc = 1', '', 0, .Nil, 1, ,
     'no BOM or EXTPROC: the parser loads the file itself')
  failures = failures + assertUnsupported(extprocDir, 'nodot', ,
     '/* plain */', 'say 1', '', 'none', ,
     'file name with no extension at all -- no crash')
  failures = failures + assertUnsupported(extprocDir, 'plain.rexx.tmp', ,
     '/* plain */', 'say 1', '', 'none', ,
     'plain Rexx file -- not flagged')

  failures = failures + assertBomLint(extprocDir, 'bom-lint.tmp', ,
     'a UTF-8 BOM before the first line is stripped before parsing')

  failures = failures + assertKnownArgTypes()

  /* Dialect applicability: appliesTo(dialect, explicit). */
  failures = failures + assertApplies(.NestedBuiltinCall~new, 'oorexx', .True, .True)
  failures = failures + assertApplies(.NestedBuiltinCall~new, 'oorexx', .False, .False)
  failures = failures + assertApplies(.NestedBuiltinCall~new, 'regina', .True, .False)
  failures = failures + assertApplies(.NestedBuiltinCall~new, 'orexx', .True, .True)
  failures = failures + assertApplies(.NestedBuiltinCall~new, 'netrexx', .True, .True)
  failures = failures + assertApplies(.NestedBuiltinCall~new, 'tutor', .True, .True)
  failures = failures + assertApplies(.StemCountLoop~new, 'tutor', .True, .True)
  failures = failures + assertApplies(.DialectMismatch~new, 'tutor', .True, .False)
  failures = failures + assertApplies(.StemCountLoop~new, 'executor', .True, .True)
  failures = failures + assertApplies(.StemCountLoop~new, 'tso', .True, .False)
  failures = failures + assertApplies(.BackslashEscape~new, 'netrexx', .True, .False)
  failures = failures + assertApplies(.BackslashEscape~new, 'oorexx', .False, .True)
  failures = failures + assertApplies(.DialectMismatch~new, 'tso', .True, .True)
  failures = failures + assertApplies(.DialectMismatch~new, 'classic', .False, .False)
  failures = failures + assertApplies(.DialectMismatch~new, 'oorexx', .True, .False)

  if failures == 0 then do
     say 'All tests passed.'
     return 0
  end
  say failures 'test(s) failed.'
  return 1

/* assertDialectFindingCount -- as assertFindingCount, but the fixture is
 * parsed for a dialect, in the Rexx Parser mode rexx-lint uses for it. */
::routine assertDialectFindingCount
  use strict arg file, dialect, check, expectedCount

  parser = .DialectParser~parse(file, .Nil, dialect)
  if parser == .Nil then do
     say 'FAIL 'file' ('dialect'): could not parse'
     return 1
  end
  diagnostics = check~run(parser)
  if diagnostics~items == expectedCount then do
     say 'ok  'file' ('dialect', 'expectedCount' finding(s))'
     return 0
  end
  say 'FAIL 'file' ('dialect'): expected 'expectedCount' finding(s), got 'diagnostics~items
  do d over diagnostics
     say '     'd~format
  end
  return 1

::routine assertFindingCount
  use strict arg file, check, expectedCount

  /* A missing fixture must fail, not pass as zero findings. */
  if ¬.File~new(file)~isFile then do
     say 'FAIL 'file': fixture not found'
     return 1
  end
  diagnostics = check~run(.Rexx.Parser~new(file))

  if diagnostics~items == expectedCount then do
     say 'ok  'file' ('expectedCount' finding(s))'
     return 0
  end

  say 'FAIL 'file': expected 'expectedCount' finding(s), got 'diagnostics~items
  do d over diagnostics
     say '     'd~format
  end
  return 1

::routine assertSelectedNames
  use strict arg selectedChecks, expectedNamesBlank, label

  gotNames = ''
  do check over selectedChecks
     gotNames = gotNames check~name
  end
  gotNames = gotNames~strip

  if gotNames == expectedNamesBlank then do
     say 'ok  'label' ('gotNames')'
     return 0
  end

  say 'FAIL 'label': expected ['expectedNamesBlank'], got ['gotNames']'
  return 1

/* assertParseSource -- writes a three-line .cmd file, then checks
 * ExtprocDialect~sourceForParser: the item count (expectItems, 0 when
 * .Nil is expected), line one (expectLine1, or .Nil for "no source"),
 * and that the result parses with expectFindings shadowed-special-vars
 * findings. */
::routine assertParseSource
  use strict arg dir, fname, line1, line2, line3, expectItems, expectLine1, ,
     expectFindings, label

  file = dir || fname
  call stream file, 'c', 'open write replace'
  call lineout file, line1
  call lineout file, line2
  if line3 ¬== '' then call lineout file, line3
  call stream file, 'c', 'close'

  source = .ExtprocDialect~sourceForParser(file)
  if source == .Nil then do
     ok = expectLine1 == .Nil
     parser = .Rexx.Parser~new(file)
  end
  else do
     ok = source~items == expectItems & source[1] == expectLine1
     parser = .Rexx.Parser~new(file, source)
  end
  found = .ShadowedSpecialVars~new~run(parser)~items
  ok = ok & found == expectFindings

  call sysfiledelete file

  if ok then do
     say 'ok  'label
     return 0
  end
  say 'FAIL 'label': findings='found
  return 1

::routine assertDetect
  use strict arg dir, fname, line1, line2, expectInterp, expectDialect, ,
     expectIsNonRexx, expectSource, label

  file = dir || fname
  call stream file, 'c', 'open write replace'
  call lineout file, line1
  if line2 ¬== '' then call lineout file, line2
  call stream file, 'c', 'close'

  info = .ExtprocDialect~detect(file)

  call sysfiledelete file

  ok = info~at('INTERPRETER') == expectInterp ,
     & info~at('DIALECT') == expectDialect ,
     & info~at('ISNONREXX') == expectIsNonRexx ,
     & info~at('SOURCE') == expectSource

  if ok then do
     say 'ok  'label
     return 0
  end

  say 'FAIL 'label': expected interp=['expectInterp'] dialect=['expectDialect']' ,
      'isNonRexx=['expectIsNonRexx'] source=['expectSource'], got' ,
      'interp=['info~at('INTERPRETER')'] dialect=['info~at('DIALECT')']' ,
      'isNonRexx=['info~at('ISNONREXX')'] source=['info~at('SOURCE')']'
  return 1

::routine assertUnsupported
  use strict arg dir, fname, line1, line2, expectUnsupported, expectSource, label

  file = dir || fname
  call stream file, 'c', 'open write replace'
  call lineout file, line1
  if line2 ¬== '' then call lineout file, line2
  call stream file, 'c', 'close'

  info = .ExtprocDialect~detect(file)

  call sysfiledelete file

  if info~at('UNSUPPORTED') == expectUnsupported , info~at('SOURCE') == expectSource then do
     say 'ok  'label
     return 0
  end

  say 'FAIL 'label': expected unsupported=['expectUnsupported'] source=['expectSource'], got' ,
      'unsupported=['info~at('UNSUPPORTED')'] source=['info~at('SOURCE')']'
  return 1

/* assertKnownArgTypes -- every argument type in the parser's BIF table
 * must be either one of bif-signature's named types or a set of option
 * letters. A failure here means the parser has a new named type and
 * BifSignature's NAMEDTYPES needs it. */
::routine assertKnownArgTypes
  unknown = .Set~new
  do name over .Parser.BIFInfo
     types = .Parser.BIFInfo[name]~argType
     if types == .Nil then iterate
     do type over types
        if type == .Nil then iterate
        if .BifSignature~NAMEDTYPES~wordpos(type) > 0 then iterate
        if .BifSignature~isLetterSet(type) then iterate
        unknown[] = type
     end
  end

  if unknown~items = 0 then do
     say 'ok  every parser argument type is a named type or a letter set'
     return 0
  end

  say 'FAIL parser argument types unknown to bif-signature:' unknown~allItems~sort~makeString('L', ' ')
  return 1

::routine assertSignCount
  use strict arg file, expected, label

  parser = .Rexx.Parser~new(file)
  got = .OoRexxSyntax~signs(parser)~items
  if got = expected then do
     say 'ok  'label' ('got')'
     return 0
  end
  say 'FAIL 'label': expected 'expected' kinds, got 'got
  return 1

/* assertFindingCountIn -- as assertFindingCount, for a check whose
 * findings depend on the dialect it was told (via appliesTo). */
::routine assertFindingCountIn
  use strict arg file, check, dialect, expectedCount

  if ¬.File~new(file)~isFile then do
     say 'FAIL 'file': fixture not found'
     return 1
  end
  check~appliesTo(dialect, .True)
  diagnostics = check~run(.Rexx.Parser~new(file))

  if diagnostics~items == expectedCount then do
     say 'ok  'file' in 'dialect' ('expectedCount' finding(s))'
     return 0
  end

  say 'FAIL 'file' in 'dialect': expected 'expectedCount' finding(s), got 'diagnostics~items
  do d over diagnostics
     say '     'd~format
  end
  return 1

/* assertParseFails -- parsing file in dialect's mode must raise SYNTAX,
 * and DialectParser~reason must name the cause (expectText). */
::routine assertParseFails
  use strict arg file, dialect, expectText

  signal on syntax name Raised
  parser = .DialectParser~parse(file, .Nil, dialect)
  say 'FAIL 'file' ('dialect'): parsed, expected an error'
  return 1

Raised:
  reason = .DialectParser~reason(condition('O'))
  if reason~pos(expectText) > 0 then do
     say 'ok  'file' ('dialect'): could not parse ('reason')'
     return 0
  end
  say 'FAIL 'file' ('dialect'): expected "'expectText'", got "'reason'"'
  return 1

::routine assertApplies
  use strict arg check, dialect, explicit, expected

  label = check~name 'for' dialect '(explicit='explicit')'
  if check~appliesTo(dialect, explicit) = expected then do
     say 'ok  'label' -> 'expected
     return 0
  end
  say 'FAIL 'label': expected 'expected
  return 1

::routine assertBomLint
  use strict arg dir, fname, label

  file = dir || fname
  call lineout file, x2c('EFBBBF') || '/* bom */'
  call lineout file, "x = substr('a')"
  call stream file, 'c', 'close'

  source = .ExtprocDialect~sourceWithoutBom(file)
  noBomFile = dir || 'plain-nobom.tmp'
  call lineout noBomFile, '/* plain */'
  call stream noBomFile, 'c', 'close'
  plain = .ExtprocDialect~sourceWithoutBom(noBomFile)
  call sysfiledelete noBomFile

  parser = .Rexx.Parser~new(file, source)
  diagnostics = .BifSignature~new~run(parser)
  call sysfiledelete file

  if source ¬== .Nil, plain == .Nil, diagnostics~items == 1 then do
     say 'ok  'label
     return 0
  end

  say 'FAIL 'label': source' (source == .Nil) 'plainNil' (plain == .Nil) 'findings' diagnostics~items
  return 1
