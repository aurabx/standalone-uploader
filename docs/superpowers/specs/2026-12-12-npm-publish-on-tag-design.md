# Design: Publish to npm on `v*` tag push

## Goal

When a `v*` git tag is pushed to GitHub, CI publishes `@aurabx/standalone-uploader` to the public npm registry and creates a GitHub Release for that tag.

## Decisions

| Topic | Choice |
| --- | --- |
| Trigger | Push of tags matching `v*` (for example `v1.2.0`) |
| npm auth | Trusted Publishing (OIDC). No `NPM_TOKEN` secret |
| Version source | CI rewrites `package.json` `version` from the tag (strip leading `v`) |
| GitHub Release | Yes, with body from `CHANGELOG.md` |
| Package manager | pnpm via `pnpm/action-setup`, which reads `packageManager` in `package.json`. Corepack is not used because Node 25+ no longer bundles it |
| Publish command | `npm publish`, not `pnpm publish`. npm's OIDC support is the reference implementation (decided 2026-12-17) |
| `package.json` `repository` | Required. npm provenance rejects a publish whose `repository.url` does not match the source repo |

## Workflow

File: `.github/workflows/publish.yml`

### Permissions

- `contents: write` — create or update the GitHub Release
- `id-token: write` — npm Trusted Publishing / provenance

### Steps (in order)

1. Checkout the tagged commit.
2. Set up pnpm (from `packageManager`) and Node.js LTS.
3. `pnpm install --frozen-lockfile`
4. Derive version from `GITHUB_REF_NAME` by stripping a leading `v`. Reject the tag if the remainder is not valid semver.
5. Rewrite only the `version` field in `package.json` to that value (runner workspace only; do not commit).
6. `pnpm test`
7. `pnpm build`
8. `npm publish --provenance --access public` (npm CLI 11.5.1 or later, for Trusted Publishing)
9. Create a GitHub Release for the tag:
   - Release name is the tag (for example `v1.2.0`).
   - Body is the `## [<version>]` section from `CHANGELOG.md` (heading excluded).
   - Fail if that section is missing or empty.
   - Prefer updating an existing release for the same tag over creating a duplicate; otherwise fail with a clear error.

### Failure order

Test, build, and npm publish run before the Release step. A failed publish does not create a Release. A failed Release after a successful publish leaves the package on npm; that is acceptable.

## Operator setup (outside the repo)

Before the first successful publish, an npm maintainer for `@aurabx/standalone-uploader` must add a Trusted Publisher:

- Publisher type: GitHub Actions
- Organization / owner: `aurabx`
- Repository: `standalone-uploader`
- Workflow filename: `publish.yml`

Document these steps in a short **Releasing** section of `README.md`.

## Docs

Add a **Releasing** section to `README.md` covering:

1. Update `CHANGELOG.md` with a `## [<version>]` section.
2. Push a `v*` tag on the commit to release.
3. First-time Trusted Publisher setup on npm (link to npm docs if useful).

No new top-level directories. Spec lives under existing `docs/`.

## Out of scope

- Separate PR CI (test-on-PR) workflow
- Automated changelog or version-bump commits
- `workflow_dispatch`
- Publishing to GitHub Packages
- Dry-run publish in CI
- Prerelease / npm dist-tag handling (for example `v1.2.0-beta.1` → `--tag beta`); assume release tags publish to `latest`

## Done when

- `.github/workflows/publish.yml` exists and matches this design
- `README.md` has a Releasing section with Trusted Publisher steps
- Changes are on a reviewable PR
