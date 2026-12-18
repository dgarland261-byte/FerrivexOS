# Security policy

Ferrivex OS has no supported release yet. Use this alpha only in disposable VMs. Do not share passwords, tokens, keys or personal details in source, logs or artifacts.

Use [GitHub private reporting](https://github.com/dgarland261-byte/FerrivexOS/security/advisories/new) if enabled. If not, ask the owner for a private channel before sharing vulnerability details. Include the revision, image checksum, impact and redacted evidence. Report upstream issues to the relevant project.

Builds must fail closed on an untrusted image. Keep CI permissions read-only and pin external Actions. Never disable signature verification or host protections to obtain a passing result. Obtain approval before changing GitHub or publishing anything.
