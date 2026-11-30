/* KeywordAsVariable.cls -- flags a simple variable whose name is
 * also a Rexx/ooRexx keyword instruction, keyword clause, or common
 * subkeyword (e.g., `class = 5`, `do to = 1 to 10`).
 *
 * This is legal Rexx: keywords are not reserved words, and the
 * Rexx Parser correctly resolves each occurrence by context (an
 * EL.KEYWORD/EL.SUBKEYWORD element in keyword position, an
 * EL.SIMPLE_VARIABLE element anywhere a variable is expected --
 * verified directly against the parser, e.g., `do to = 1 to 3` tags
 * the first "TO" EL.SIMPLE_VARIABLE and the second EL.SUBKEYWORD).
 * It is nonetheless a style hazard for the human reader, so this is
 * a warning, not an error -- rexx-lint checks style, not just
 * correctness.
 *
 * The word list below is not a claim of completeness. It covers the
 * top-level instruction keywords (cross-checked against
 * rexx-parser's own bin/KeywordInstructions.cls), the keyword
 * clauses (IF/DO/SELECT/WHEN/OTHERWISE/END/ELSE/LOOP, verified
 * empirically as EL.KEYWORD), common loop/parse subkeywords, and the
 * ooRexx OO-directive keywords (CLASS/METHOD/etc., which are never
 * EL.KEYWORD outside of "::" position, so as bare variable names
 * they parse as ordinary EL.SIMPLE_VARIABLE -- also verified
 * directly). CATCH, FINALLY and THROW are ooRexx 5.3 keywords (CATCH
 * and FINALLY clauses of DO/LOOP/SELECT, the THROW instruction; added
 * 2026-11-30 from the 5.3.0beta reference). The keyword options of the
 * instructions (DESCRIPTION, NAME, OVER, VAR, ...) were added the same
 * day, each a syntax-diagram word in that reference: his rule is that a
 * variable matching any keyword is bad form even where the parser has no
 * ambiguity. Extend as more are found.
 */

::requires 'Diagnostic.cls'

::class KeywordAsVariable public

::method watchedWords class
  return .Array~of( -
     'ADDRESS', 'ARG', 'CALL', 'DO', 'DROP', 'ELSE', 'END', 'EXIT', -
     'EXPOSE', 'FORWARD', 'GUARD', 'IF', 'INTERPRET', 'ITERATE', -
     'LEAVE', 'LOOP', 'NOP', 'NUMERIC', 'OPTIONS', 'OTHERWISE', -
     'PARSE', 'PROCEDURE', 'PULL', 'PUSH', 'QUEUE', 'RAISE', 'REPLY', -
     'RETURN', 'SAY', 'SELECT', 'SIGNAL', 'THEN', 'TRACE', 'UPPER', -
     'USE', 'WHEN', -
     'CATCH', 'FINALLY', 'THROW', -
     'ADDITIONAL', 'APPEND', 'ARGUMENTS', 'ARRAY', 'CASE', 'CASELESS', -
     'CONTINUE', 'COUNTER', 'DESCRIPTION', 'ENGINEERING', 'EXTERNAL', -
     'INPUT', 'LABEL', 'LINEIN', 'LOCAL', 'LOWER', 'MESSAGE', -
     'NAME', 'NORMAL', 'OUTPUT', 'OVER', 'PROPAGATE', 'REPLACE', -
     'SCIENTIFIC', 'SOURCE', 'STEM', 'STREAM', 'STRICT', 'USING', 'VAR', -
     'VERSION', -
     'BY', 'FOR', 'FOREVER', 'TO', 'WHILE', 'UNTIL', 'WITH', -
     'ON', 'OFF', 'VALUE', 'CONDITION', 'DIGITS', 'FORM', 'FUZZ', -
     'CLASS', 'METHOD', 'ROUTINE', 'REQUIRES', 'ATTRIBUTE', -
     'CONSTANT', 'RESOURCE' -
     )

::method name
  return 'keyword-as-variable'

::method run
  use strict arg parser

  words = self~class~watchedWords

  /* One finding per variable, at its first use, with the number of
   * uses; reporting every use buried the file in repeats. */
  first = .Directory~new
  uses = .Directory~new
  order = .Array~new
  element = parser~firstElement
  atClauseStart = 1
  skipClause = 0
  loop until element == .Nil
     if element < .EL.END_OF_CLAUSE then do
        atClauseStart = 1
        skipClause = 0
     end
     else if \element~ignorable, atClauseStart then do
        atClauseStart = 0
        skipClause = self~isNewClause(element)
     end
     if \skipClause, (element < .EL.SIMPLE_VARIABLE | element < .EL.EXPOSED_SIMPLE_VARIABLE) then do
        matched = self~matchedWord(element~value, words)
        if matched <> .Nil then do
           if ¬first~hasIndex(matched) then do
              first[matched] = element
              uses[matched] = 0
              order~append(matched)
           end
           uses[matched] = uses[matched] + 1
        end
     end
     element = element~next
  end

  diagnostics = .Array~new
  do word over order
     diagnostics~append(self~makeDiagnostic(first[word], word, uses[word]))
  end
  return diagnostics

/* ooRexx 5.3 adds CATCH and FINALLY clauses and the THROW instruction:
 * a clause that starts with one of these symbols, not followed by an
 * equal sign or a colon, is that clause (Reference 5.3.0beta, App. C.1).
 * The Rexx Parser (3c7208c) does not know them yet and reads such a
 * clause as a command, so its first word and THROW's options come out
 * as variables. Skip those clauses until the parser recognizes them;
 * `catch = 1` is still an assignment and still flagged. */
::method isNewClause private
  use strict arg element

  if \(element < .EL.SIMPLE_VARIABLE) then return 0
  if "CATCH FINALLY THROW"~caselessWordPos(element~value) = 0 then return 0
  nxt = element~next
  loop while nxt \== .Nil
     if \nxt~ignorable then leave
     nxt = nxt~next
  end
  if nxt == .Nil then return 1
  if nxt < .EL.END_OF_CLAUSE then return 1
  v = nxt~value
  if v~abbrev('=') | v == ':' then return 0
  return 1

::method matchedWord private
  use strict arg symbolValue, words

  do candidate over words
     if symbolValue~caselessEquals(candidate) then
        return candidate
  end
  return .Nil

::method makeDiagnostic private
  use strict arg element, word, count

  parse value element~from with lineNum colNum

  msg = "variable '"word"' is also a Rexx keyword; consider a less ambiguous name"
  if count > 1 then msg = msg '('count 'uses)'
  return .Diagnostic~new(lineNum, colNum, msg, self~name)
