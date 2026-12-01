---
name: add-tool
description: Use when adding, removing, moving or renaming a tool, plugin, skill, skill repository or group in this scoop-security-add bucket repository. Covers verifying the package source, editing groups.json, writing an own manifest when no official one exists, regenerating bucket/*.json and the README table, validating, and committing.
---

# Adding a tool to the scoop-security-add bucket

`groups.json` is the single source of truth. Never hand-edit the group manifests
(`bucket/<group>.json`) or the generated README table (between the `BEGIN/END GENERATED TOOLS TABLE`
markers). The only hand-written files in `bucket/` are the own app manifests (see below).

## 1. Verify the source (do not guess names)

| Source | How to verify | `package` value |
|---|---|---|
| `scoop` | `https://raw.githubusercontent.com/ScoopInstaller/<Main\|Extras\|Java\|Nonportable>/HEAD/bucket/<app>.json` returns 200 | `bucket/app`, e.g. `main/nmap` |
| `scoop` (own manifest) | no official manifest exists; write `bucket/<app>.json` here | `scoop-security-add/<app>` |
| `uv-tool` | `https://pypi.org/pypi/<dist>/json` | PyPI requirement, e.g. `sqlmap`; also set `command` and optionally `python` |
| `npm` | `https://registry.npmjs.org/<pkg>/latest` | npm name |
| `winget` | `manifests/<l>/<Publisher>/<Name>/` exists in microsoft/winget-pkgs | WinGet id, e.g. `Anthropic.Claude` |
| `claude-plugin` | plugin listed in the marketplace's `.claude-plugin/marketplace.json` | `plugin@marketplace` |
| `claude-skill` | `claude/skills/<name>/SKILL.md` exists with `name: <name>` frontmatter | `claude/skills/<name>` |
| `claude-skill-repo` | a public GitHub repository with folders containing `SKILL.md` | `owner/repo`, optional `path` (sub-folder) |

Prefer an official Scoop manifest. Manifests from `nonportable` that need admin rights get
`"admin": true`: they stay out of the metapackage and `install.ps1` reports `needs admin` in a normal shell.

## 2. Own manifests

For a tool that is not in any official bucket (today: `subfinder`, `httpx`, `john`):

- Write `bucket/<app>.json` with `version`, `description`, `homepage`, `license`, per-architecture `url` and
  `hash` (from the vendor's published checksums), `bin`, `checkver` and `autoupdate`.
- The app name must not clash with a group name.
- Reference it in `groups.json` as `scoop-security-add/<app>`.

## 3. Edit `groups.json`

Add the entry to the right group's `tools` (fields: `name`, `source`, `package`, `summary`,
`homepage`, optional `command` (a real shim from the manifest's `bin`), `requirements`, `requires`,
`integration`, `admin`, `path`). A new official bucket goes in `buckets`, a new plugin marketplace in
`claudeMarketplaces`. A new group must be lowercase, must not clash with an app name, and must be added
to `all.includes`.

If the dependencies of any metapackage change, bump `METAPACKAGE_VERSION` in `tools/catalog.py` so
`scoop update <group>` notices.

## 4. Regenerate and validate

```bash
python tools/catalog.py generate
python tools/catalog.py validate   # needs: pip install jsonschema
```

Update the expected tool counts in `tests/Test-Scripts.ps1` (the `all` dry run) if they change.

## 5. Commit

Small commits, catalog/manifests separate from script changes. CI
(`.github/workflows/validate.yml`) re-validates and performs real installs on Windows.
