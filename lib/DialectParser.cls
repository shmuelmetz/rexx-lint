/* DialectParser.cls -- parses a file with the Rexx Parser in the mode
 * that matches its dialect.
 *
 * z/VM, TSO/E and z/OS UNIX (omvs) files are parsed in the Rexx
 * Parser's CMS mode, and Executor files in its Executor mode. Those
 * modes accept the NOT spellings the dialects allow beyond ooRexx's
 * backslash, 'AA'x and 'AC'x: the slash (/=, /==) and U+00AC encoded in
 * UTF-8, plus the circumflex (^=, ^>, ...) for Executor. TUTOR files
 * (RXU, Josep Maria Blasco's Unicode preprocessor for ooRexx) are parsed
 * in its UNICODE mode, which accepts the Y, P, G, T and U string
 * suffixes and knows the TUTOR built-in functions. Every other dialect
 * is parsed in the default (ooRexx) mode.
 *
 * CMS mode rejects ooRexx syntax such as ~ and ::. So when a file fails
 * to parse in CMS mode, it is parsed again in the default mode, and
 * dialect-mismatch can then report the ooRexx syntax the dialect cannot
 * run. Only when that fails too is the file unparseable; the error
 * reported is the one from CMS mode. The Executor and UNICODE modes
 * accept all of ooRexx, so a failure there is a real error, and the file
 * is not parsed again: a retry would hide it -- "D800"U, an invalid
 * TUTOR U string, parses in the default mode as "D800" abutted to the
 * variable U.
 *
 * Source must be in an ASCII-based code page; neither rexx-lint nor the
 * Rexx Parser reads EBCDIC. A mainframe data set is linted after it has
 * been converted; the code translation must convert the logical NOT to
 * 'AA'x or 'AC'x.
 */

::class DialectParser public

/* mode -- the Rexx Parser option for a dialect, or '' for the default. */
::method mode class
  use strict arg dialect
  if 'zvm tso omvs'~caselessWordPos(dialect) > 0 then return 'CMS'
  if dialect~caselessEquals('executor') then return 'EXECUTOR'
  if dialect~caselessEquals('tutor') then return 'UNICODE'
  return ''

/* parse -- a .Rexx.Parser for file (source may be .Nil: the parser then
 * loads the file itself). Returns .Nil, after saying why, when a CMS
 * file cannot be parsed in either mode. Any other parse failure raises
 * the parser's SYNTAX condition for the caller to report. */
::method parse class
  use strict arg file, source, dialect
  mode = self~mode(dialect)
  if mode ¬== 'CMS' then do
     if mode == '' then return .Rexx.Parser~new(file, source)
     return .Rexx.Parser~new(file, source, .Array~of(.Array~of(mode, 1)))
  end

  signal on syntax name ModeFailed
  return .Rexx.Parser~new(file, source, .Array~of(.Array~of(mode, 1)))

ModeFailed:
  modeError = self~reason(condition('O'))
  signal on syntax name BothFailed
  return .Rexx.Parser~new(file, source)

BothFailed:
  say file': could not parse ('modeError')'
  return .Nil

/* reason -- why the Rexx Parser rejected a file, from its SYNTAX condition
 * object: the message, plus the specific cause when the parser gives one
 * (e.g. "Error 22 ...: Invalid character string: Invalid Unicode name
 * 'No such name'"). The parser raises 98.900 with ADDITIONAL holding the
 * standard message, then the cause, then a Directory with the position. */
::method reason class
  use strict arg cond
  message = cond~message~strip('T', '.')
  more = cond~additional
  if more~isA(.Array), more~items >= 2, more[2]~isA(.String) then
     return message':' more[2]
  return message

::requires 'Rexx.Parser.cls'
