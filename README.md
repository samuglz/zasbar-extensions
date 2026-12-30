# Zasbar extensions

The extensions of the [Zasbar](https://github.com/samuglz/zasbar) store. Every new extension and
every update is reviewed before it is published.

Extensions are third-party code. They come with no warranty: install the ones you trust.

## Publish yours

1. Read [how to write an extension](https://github.com/samuglz/zasbar/blob/main/docs/extensions.md).
2. Add it as `extensions/<id>/`, with a `README.md`, an icon and a `version` like `1.0.0`. Set
   `author` in `zasbar.json` to your GitHub user name.
3. Check it: `zasbar.exe --check extensions\<id> | Out-String`.
4. Open a pull request that only changes your folder. To update it, raise the version.

Source must be readable: no minified or generated code. Contributions are published under the
[MIT license](LICENSE) of this repository.
