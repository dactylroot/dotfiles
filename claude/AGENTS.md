@RTK.md

# Style Guidelines

Never use em-dashes (—). Always use - instead.

Avoid predicate clauses separated by commas whenever possible by rearranging the clause to the start of the sentence.

Minimize comma-separated prepositional phrases and subordinate clauses. Use punctuation-free sentence structures where possible.

# Build and Deploy

Use layer-caching, branch-caching, and GHCR-caching in Github CI builds. 

## GHCR download counts

A manifest GET against ghcr.io counts as a download on the package's insights page, the same request `docker pull` makes to resolve a tag. Use HEAD instead when only checking a digest. HEAD returns the identical Docker-Content-Digest header and does not register as a pull.
