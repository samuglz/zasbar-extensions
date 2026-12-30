# Reviewing a pull request

The check writes a report in the summary of its run. Read it, then the changes.

- **Reject any contribution that touches anything outside `extensions/<id>/`.** A fork can change
  the check itself, so a green mark does not prove this: look at the list of changed files.
- It does what its README says, and nothing else.
- Every domain in `network` has a reason to be there.
- Tokens and passwords only go to the service they belong to, in headers, never in addresses.
- Nothing of the user is written where others can read it (issues, comments, gists, public repos).
- Changes that delete or publish something ask first (`confirm`, `danger`).
- The code is readable.

To withdraw an extension, add its id to `removed.json`: Zasbar turns it off where it is installed.
