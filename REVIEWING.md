# Reviewing a pull request

The check writes a report in the summary of its run. Read it, then the changes.

- **Reject any contribution that touches anything outside `extensions/<id>/`.** A fork can change
  the check itself, so a green mark does not prove this: look at the list of changed files.
- It does what its README says, and nothing else.
- Every domain in `network` has a reason to be there.
- **Programs run with the user's permissions, and no domain limit applies to them.** Open each
  address the report lists: the repository must be the official one of that program, not a fork or
  a look-alike name. The code must call it only for what the README says, and pass secrets through
  `env` or `input`, never as arguments. The check compares the size and SHA-256 of the download;
  it does not say the program is safe.
- **Signing in gives the extension a token of the user's account.** Every address in `oauth`
  belongs to the provider it names: read the whole addresses in `zasbar.json`, not only the hosts
  in the report. A `clientId` must be the author's own app, never one copied from another product,
  and the scopes the fewest the README needs. A `clientSecret` in a manifest is public.
- Tokens and passwords only go to the service they belong to, in headers, never in addresses.
- Nothing of the user is written where others can read it (issues, comments, gists, public repos).
- Changes that delete or publish something ask first (`confirm`, `danger`).
- The code is readable.

To withdraw an extension, add its id to `removed.json`: Zasbar turns it off where it is installed.
