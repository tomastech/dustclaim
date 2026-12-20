# Release DUSTCLAIM

The version comes from `project.godot`. The first pre-release uses **0.1.0** and the tag **v0.1.0**. Creating a package does not create a tag or publish anything.

## Make the downloads

Use a clean checkout, Godot 4.8 stable with matching Web templates, Python 3.10+, Node.js 24 and Google Chrome. The browser check uses a fresh profile and a temporary loopback port. The game tests also use port 18743 for the local relay.

```sh
npm ci --prefix .umpire --ignore-scripts --no-audit --no-fund
python3 .umpire/game.py all
python3 tools/release.py
cd build/release
shasum -a 256 -c SHA256SUMS
```

The packager archives a clean Git HEAD, imports that archive in a temporary directory, exports the single-threaded Web preset and adds the bundled notices. Before the very first commit it can also verify a fully staged initial tree. It prints the exact Git object ID used. Chrome loads the extracted Web ZIP under `/dustclaim/`, makes landfall, pauses the field and opens and cancels construction. A failed check stops the replacement of the downloads.

Use `python3 .umpire/game.py large` for a seven-rival stress test and `python3 .umpire/game.py voyage` for successive landings. After a HUD change, export and start the [local preview](README.md#build-and-verify) on port 8078, then run `node .umpire/browser.mjs --phone` and `node .umpire/browser.mjs --safe`.

## Publish after approval

1. Review the source list, commit identity, licensing choice and [pre-release notes](CHANGELOG.md). Keep credentials and local saves out of Git. The repository includes design records and playtest media. [Archive rules](.gitattributes) exclude these from the source ZIP. The packager rejects unexpected files.
2. Push the reviewed `main` branch and let **Verify** finish. The workflow skips the planning media, checks the editor and template downloads by checksum and builds fresh packages. Pull requests cannot deploy the site.
3. Keep **Settings → Pages → Source** set to **GitHub Actions**. Run **Deploy to GitHub Pages** manually from `main`. Enter the full approved commit ID. A new dispatch must match that revision. The workflow verifies the archive digest and reuses the tested site from a single successful first-attempt **Verify** push. If the artifact is missing, expired or inconsistent, it calls **Verify** again. Only the deploy job gets Pages write and identity-token permissions.
4. Open the [live game](https://tomastech.github.io/dustclaim/). Check a fresh landing, audio activation, touch controls, reload and a saved checkpoint. Verify the browser serves the WebAssembly file as `application/wasm`.
5. Tag the exact commit verified for deployment. Attach the two ZIPs and `SHA256SUMS` from the same **Dustclaim** workflow artifact to the GitHub release. Select **Set as a pre-release**. Check both downloads against their checksums.

GitHub Pages hosts the static game files. Keep the optional local model and relay endpoints off the public site.
