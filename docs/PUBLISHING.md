# Publishing to GitHub

Nothing here has been run yet. Replace `YOUR_NAME` and `ID+YOUR_NAME` with your
own values.

## 1. Hide your email address (before the first push)

The existing commits carry a personal email address. GitHub gives you a private
one under Settings > Emails ("Keep my email addresses private"). It looks like
`ID+YOUR_NAME@users.noreply.github.com`.

This rewrites every commit, so do it only before anything has been pushed:

```sh
git config user.name  "YOUR_NAME"
git config user.email "ID+YOUR_NAME@users.noreply.github.com"
git rebase --root --exec 'git commit --amend --no-edit --reset-author'
git log --format='%an <%ae> | %cn <%ce>'    # check: no personal address left
```

Old commits stay in your local reflog but are not pushed.

## 2. Check the license

`LICENSE` names `jurassicteddy` as the copyright holder. Change it if you want
another name.

## 3. Create the repository and push

With the GitHub CLI (`brew install gh`, then `gh auth login`):

```sh
gh repo create dict-cli --private --source=. --remote=origin --push
```

Or create an empty repository on github.com, then:

```sh
git remote add origin https://github.com/YOUR_NAME/dict-cli.git
git push -u origin main
```

Pushing workflow files over HTTPS with a personal access token needs the
`workflow` scope.

Check that the **CI** run under the Actions tab passes. Make the repository
public when you are satisfied.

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

## Notes

- `dict` calls private Apple functions, so it cannot go on the Mac App Store.
- The binary is only ad-hoc signed. Notarizing it needs a paid Apple Developer
  account.
