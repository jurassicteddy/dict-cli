# Publishing

The code is in the private repository `jurassicteddy/dict-cli`. Commits use the
GitHub no-reply email address.

## 1. Check the license

`LICENSE` names `jurassicteddy` as the copyright holder.

## 2. Check the build

Confirm that the latest **CI** run under the Actions tab passes.

## 3. Make the repository public

When you are satisfied, use Settings > General > Danger Zone > Change
visibility. The demo in `docs/media` contains short excerpts of commercial
dictionaries; decide whether to keep it first.

Do the same for `jurassicteddy/homebrew-tap`, then check that Homebrew can
install it:

```sh
brew tap jurassicteddy/tap
brew install jurassicteddy/tap/jtdict
brew test jtdict
```

This cannot work while `dict-cli` is private: Homebrew downloads source in a
sandbox that has no access to your GitHub sign-in.

## 4. Release

1. Set the version in `Sources/DictCore/Version.swift`.
2. In `CHANGELOG.md`, replace "unreleased" with the date. Commit and push.
3. Tag and push the tag:

```sh
git tag v0.1.0
git push origin v0.1.0
```

The **Release** workflow tests, packages and attaches the archive and its
checksum to a new GitHub release.

4. In `homebrew-tap`, set `revision` in `Formula/jtdict.rb` to the tagged commit
   (`git rev-parse v0.1.0`) and `version` to match, then commit and push.

## Notes

- `jtdict` calls private Apple functions, so it cannot go on the Mac App Store.
- The binary is only ad-hoc signed. Notarizing it needs a paid Apple Developer
  account.
