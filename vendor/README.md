# Vendored third-party code

Copies of outside projects that our scripts run, kept in this repository so that everything installed by
[mac.learnlinuxforwork.com](https://mac.learnlinuxforwork.com) comes from here and not from someone else's live repository.

| Folder | Upstream | Pinned commit | License |
|---|---|---|---|
| [`snd_hda_macbookpro/`](snd_hda_macbookpro/) | [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro) | `1931615` (2026-11-14), see [`UPSTREAM`](snd_hda_macbookpro/UPSTREAM) | GPL-2.0 ([`LICENSE`](snd_hda_macbookpro/LICENSE)). **Not** AGPL: it keeps its own license |

The code is unmodified apart from leaving out the two large test WAV files.

## Checking for upstream changes

```bash
scripts/check-upstream-cs8409.sh            # is upstream ahead of our copy?
scripts/check-upstream-cs8409.sh --diff     # show what changed
```

The [`upstream-check`](../.github/workflows/upstream-check.yml) workflow runs this every week and opens an issue when upstream has new commits.
`install-cs8409-driver.sh` also runs the check (read-only) before installing, and always installs **our** copy.

## Taking an upstream update

1. `scripts/check-upstream-cs8409.sh --diff` and **review every change**: this code runs in the kernel and as root.
2. Replace the folder at the new commit, without the test WAV files:

   ```bash
   git clone https://github.com/davidjo/snd_hda_macbookpro.git /tmp/up
   rm -rf vendor/snd_hda_macbookpro.new && mkdir vendor/snd_hda_macbookpro.new
   git -C /tmp/up archive NEW_COMMIT | tar -x -C vendor/snd_hda_macbookpro.new
   rm -f vendor/snd_hda_macbookpro.new/tests/*.wav
   cp vendor/snd_hda_macbookpro/UPSTREAM vendor/snd_hda_macbookpro.new/
   rm -rf vendor/snd_hda_macbookpro && mv vendor/snd_hda_macbookpro.new vendor/snd_hda_macbookpro
   ```

3. Update `UPSTREAM_COMMIT`, `UPSTREAM_DATE` and `REVIEWED` in `UPSTREAM`, and the commit in the guide and site.
4. Test on a Mac with the CS8409 chip, then merge: the site publishes the new copy.
