# AGENTS Instructions

- All newly added or modified methods must include concise method documentation.
- Preferred format is YARD-style comments directly above the method.
- Minimum required doc fields for public/protected methods:
  - `@param` for non-obvious inputs
  - `@return` with type/shape
  - one short behavior note when side effects, defaults, or fallbacks matter
- Private helper methods may skip full docs only when they are trivial and self-explanatory (for example simple value normalization or key formatting); otherwise document them too.
- After every code change, add or update automated tests that cover the changed behavior.
- Method documentation must explicitly describe method parameters (`@param`) for all non-trivial inputs.
