/* Fixture: ooRexx 5.3 CATCH, FINALLY and THROW clauses -- real
 * keywords, not variables; keyword-as-variable should find nothing. */

do i = 1 to 3
  call work i
catch c = syntax 42.3, any
  say c~message
finally
  say "done"
end
throw user oops description "x"
exit
work: return
