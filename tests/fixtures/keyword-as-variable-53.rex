/* Fixture: variable names that are ooRexx 5.3 keywords (CATCH,
 * FINALLY, THROW) -- legal, since the clause is an assignment, but
 * confusing next to CATCH and FINALLY clauses. */

catch = 1
finally = 2
throw = catch + finally
say throw

name = 'x'
say name
