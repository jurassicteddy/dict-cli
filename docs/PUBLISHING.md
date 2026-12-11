# Releasing

The project is public at `jurassicteddy/dict-cli`, with a Homebrew formula in
`jurassicteddy/homebrew-tap`.

## New version

1. Set the version in `Sources/DictCore/Version.swift`.
2. Add a dated section to `CHANGELOG.md`. Commit and push, and wait for CI.
3. Tag and push the tag:

```sh
git tag v0.2.0
git push origin v0.2.0
```

   The **Release** workflow tests, packages and attaches the archive and its
   checksum to a new GitHub release.

4. In `homebrew-tap`, set `tag`, `revision` (`git rev-parse v0.2.0`) and
   `version` in `Formula/jtdict.rb`, then commit and push.
5. Check the result:

```sh
brew update
brew install jurassicteddy/tap/jtdict
brew test jtdict
```

## Notes

- `jtdict` calls private Apple functions, so it cannot go on the Mac App Store.
- The binary is only ad-hoc signed. Notarizing it needs a paid Apple Developer
  account.
- Commits use the GitHub no-reply email address.
