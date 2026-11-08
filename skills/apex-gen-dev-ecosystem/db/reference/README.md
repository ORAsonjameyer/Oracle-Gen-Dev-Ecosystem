# Previous playground data: reference only

These files preserve the previous sample schema, seed rows and search view from
the parent of commit `b8fc285`. They are historical reference material for
implementing the current application specification. They are not mounted into
the database container, are not installer scripts, and must not be executed
automatically. In particular, the old seed uses update-on-match MERGE and must
not be run unchanged against an existing user schema. Preserve user data while
adapting the examples to the current application and ORDS retrieval.
