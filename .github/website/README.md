# Release website

Edit the HTML and CSS here. The **Refresh release website** workflow renders the
latest stable release into the existing gh-pages branch. That branch also
holds the domain, fonts, icon, licenses and camera switcher. The game build
and signing process are independent.

- Keep the three installer names used by the game updater and upload SHA256SUMS.
  Publish the complete release as latest. Missing files stop publication.
- Write highlights as paragraphs or bullets before an Install, Upgrade or
  Downloads heading. The page links to the complete original release notes.
- Commit camera0–3.jpg and the route images under game/assets with the game.
  Route numbers index MAPS in game/src/run.gd. The gallery shows new or updated
  PNG, JPEG and WebP screenshots in docs compared with the previous public
  release. Use simple descriptive filenames such as sunny-coast.png.
- Publishing or editing a release triggers a refresh. A scheduled check and
  manual Desktop installation runs cover missed events, including older tags.
  For a retry, run Refresh release website from main. An unchanged snapshot
  generates no new commit.

Run tests with `python3 .github/website/test_build.py`. For a manual preview,
save the latest release API response as latest.json and check out its tag
and gh-pages into separate temporary directories. Run
`python3 .github/website/build.py latest.json tagged site` with GitHub CLI
authenticated. Use a disposable site directory because the generator
replaces its screenshot gallery, HTML and styles.
