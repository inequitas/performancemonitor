#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

# release.sh — automates the Performance Monitor release process.
#
# Usage:
#   scripts/release.sh [VERSION] [--publish]
#   scripts/release.sh VERSION --beta [--publish]
#
# Without --publish, the script stops right after the build with a dry-run
# summary — nothing is tagged or published. VERSION defaults to the contents
# of VERSION; passing it explicitly overrides (but does not write back to)
# that file.
#
# Stable releases (no --beta) require an X.Y.Z version and behave exactly as
# before. Beta releases (--beta) require an X.Y.Z-beta.N version, build with
# build_app.sh --beta, and publish with `gh release create --prerelease`. A
# beta version without --beta (or vice versa) is rejected.
#
# Steps:
#   a) resolve + validate the version (and channel)
#   b) require a clean git working tree
#   c) stable: require a CHANGELOG.md section for that version — if none
#      exists but an "## Unreleased" heading does, it is renamed to the
#      version + today's date (the only automatic rewrite this script
#      performs; everything else about the changelog is checked, never
#      rewritten). beta: a CHANGELOG.md section is used if present, but not
#      required — falls back to short default release notes.
#   d) swift test && bash build_app.sh [--beta]
#   e) [--publish only] git tag -a vVERSION (signed if tag.gpgsign is set)
#   f) [--publish only] gh release create vVERSION <zip> <zip>.sig
#      --title <title> --notes-file <notes> [--prerelease for beta]
#   g) [--publish, stable only] best-effort scripts/update_tap.sh bump of the
#      Homebrew cask in inequitas/homebrew-tap — a failure here warns but
#      never fails the release, which has already succeeded by this point.

PUBLISH=false
BETA=false
VERSION_ARG=""
for arg in "$@"; do
    case "$arg" in
        --publish) PUBLISH=true ;;
        --beta) BETA=true ;;
        -*) echo "Unknown flag: $arg" >&2; exit 1 ;;
        *) VERSION_ARG="$arg" ;;
    esac
done

# --- (a) resolve + validate version + channel --------------------------------
if [ -n "$VERSION_ARG" ]; then
    VERSION="$VERSION_ARG"
else
    VERSION="$(tr -d '[:space:]' < VERSION)"
fi

STABLE_VERSION_RE='^[0-9]+\.[0-9]+\.[0-9]+$'
BETA_VERSION_RE='^[0-9]+\.[0-9]+\.[0-9]+-beta\.[0-9]+$'

if [ "$BETA" = true ]; then
    if ! [[ "$VERSION" =~ $BETA_VERSION_RE ]]; then
        echo "ERROR: --beta requires a version like X.Y.Z-beta.N (got '${VERSION}')." >&2
        exit 1
    fi
else
    if [[ "$VERSION" =~ $BETA_VERSION_RE ]]; then
        echo "ERROR: version '${VERSION}' is a beta version — pass --beta." >&2
        exit 1
    fi
    if ! [[ "$VERSION" =~ $STABLE_VERSION_RE ]]; then
        echo "ERROR: version '${VERSION}' is not in X.Y.Z format." >&2
        exit 1
    fi
fi
TAG="v${VERSION}"
echo "==> Version: ${VERSION} (tag ${TAG}, channel $([ "$BETA" = true ] && echo beta || echo stable))"

# --- (b) clean working tree --------------------------------------------------
if [ -n "$(git status --porcelain)" ]; then
    echo "ERROR: working tree is not clean. Commit or stash changes first." >&2
    git status --short
    exit 1
fi
echo "==> Working tree is clean."

# --- (c) CHANGELOG.md section (required for stable, optional for beta) -------
CHANGELOG="CHANGELOG.md"
# The trailing class allows a colon so headings like "## v1.2.0: Title" match:
# changelog headings used to separate the version from its title with an em
# dash, and dropping those em dashes left the colon directly against the
# version number.
VERSION_HEADING_RE="^#{2,3}[[:space:]]+v${VERSION}([[:space:]:]|\$)"
DEFAULT_BETA_NOTES="Beta build ${TAG}. See CHANGELOG.md (Unreleased) for in-progress changes — beta releases don't require their own changelog section. This is a pre-release, offered only to installs on the beta update channel."

if [ "$BETA" = true ] && ! grep -qE "$VERSION_HEADING_RE" "$CHANGELOG"; then
    TITLE="${TAG}"
    NOTES_FILE="$(mktemp -t release-notes)"
    printf '%s\n' "$DEFAULT_BETA_NOTES" > "$NOTES_FILE"
    echo "==> No CHANGELOG.md section for ${TAG} — using default beta release notes (not required for beta)."
else
    if ! grep -qE "$VERSION_HEADING_RE" "$CHANGELOG"; then
        if grep -qE '^##[[:space:]]+Unreleased([[:space:]:]|$)' "$CHANGELOG"; then
            TODAY="$(date +%Y-%m-%d)"
            echo "==> Renaming '## Unreleased' -> '## ${TAG} *(${TODAY})*' in ${CHANGELOG}..."
            # Only the single heading line is rewritten; every other line
            # (including the rest of that section's body) is left untouched.
            # Two shapes: a bare "## Unreleased", and a titled
            # "## Unreleased: Something", whose title is carried over rather
            # than thrown away. Keep this in step with the grep above.
            sed -i '' -E \
                -e "s/^##[[:space:]]+Unreleased:[[:space:]]*(.+)\$/## ${TAG}: \1 *(${TODAY})*/" \
                -e "s/^##[[:space:]]+Unreleased[[:space:]]*\$/## ${TAG} *(${TODAY})*/" \
                "$CHANGELOG"
        else
            echo "ERROR: ${CHANGELOG} has no section for ${TAG} and no 'Unreleased' heading to rename." >&2
            echo "       Add a '## ${TAG}' (or '### ${TAG}') section before releasing." >&2
            exit 1
        fi
    fi
    echo "==> CHANGELOG.md has a section for ${TAG}."

    # Extract that section (heading + body, up to the next ##/### heading) for
    # the GitHub release title/notes.
    HEADING_LINE="$(grep -E "$VERSION_HEADING_RE" "$CHANGELOG" | head -1)"
    TITLE="$(printf '%s' "$HEADING_LINE" | sed -E 's/^#{2,3}[[:space:]]+//; s/[[:space:]]*\*\([^)]*\)\*[[:space:]]*$//')"

    NOTES_FILE="$(mktemp -t release-notes)"
    awk -v re="$VERSION_HEADING_RE" '
        $0 ~ re { found=1; next }
        found && /^#{2,3}[[:space:]]/ { exit }
        found { print }
    ' "$CHANGELOG" > "$NOTES_FILE"

    if [ ! -s "$NOTES_FILE" ]; then
        echo "ERROR: could not extract a non-empty changelog section for ${TAG}." >&2
        exit 1
    fi
fi

# --- (d) test + build ----------------------------------------------------
echo "==> Running swift test..."
# Via scripts/test.sh, which adds the search paths a Command-Line-Tools-only
# Mac needs to find swift-testing (a plain `swift test` there fails with "no
# such module 'Testing'"). PM_SWIFT_TEST_FLAGS still overrides, and is passed
# straight through.
bash scripts/test.sh

echo "==> Running build_app.sh $([ "$BETA" = true ] && echo '--beta')..."
if [ "$BETA" = true ]; then
    # build_app.sh --beta now builds BOTH variants from one compiled binary
    # (stable -> dist/PerformanceApp.zip, beta -> dist/PerformanceApp-Beta.zip),
    # so a single beta release ships assets for both update channels — the
    # app's per-channel AssetSelector then always finds its exact asset by name.
    bash build_app.sh --beta
    ZIP_PATH="dist/PerformanceApp-Beta.zip"
    ASSETS=("dist/PerformanceApp.zip" "dist/PerformanceApp.zip.sig" "dist/PerformanceApp-Beta.zip" "dist/PerformanceApp-Beta.zip.sig")
else
    bash build_app.sh
    ZIP_PATH="dist/PerformanceApp.zip"
    ASSETS=("dist/PerformanceApp.zip" "dist/PerformanceApp.zip.sig")
fi

if [ "$PUBLISH" != true ]; then
    echo ""
    echo "==> Dry run complete — nothing was tagged or published."
    echo "    Version:   ${VERSION}"
    echo "    Channel:   $([ "$BETA" = true ] && echo beta || echo stable)"
    echo "    Tag:       ${TAG}"
    echo "    Title:     ${TITLE}"
    echo "    Build:     ${ZIP_PATH}"
    if [ -f "${ZIP_PATH}.sig" ]; then
        echo "    Signature: ${ZIP_PATH}.sig (present)"
    else
        echo "    Signature: MISSING — signed updates need scripts/private_key.txt"
    fi
    if [ "$BETA" = true ]; then
        echo "    Also:      dist/PerformanceApp.zip (stable asset, same release)"
        if [ -f "dist/PerformanceApp.zip.sig" ]; then
            echo "    Signature: dist/PerformanceApp.zip.sig (present)"
        else
            echo "    Signature: MISSING — signed updates need scripts/private_key.txt"
        fi
    fi
    echo "    Notes:     ${NOTES_FILE}"
    echo ""
    echo "Re-run with --publish to tag and publish this release."
    exit 0
fi

# --- (e) tag -------------------------------------------------------------
echo "==> Tagging ${TAG}..."
# Annotated, and signed when the repo has tag.gpgsign set. A bare `git tag`
# fails outright under that setting because a signed tag needs a message.
git tag -a "$TAG" -m "$TITLE"
# gh release create refuses local-only tags — push it first.
git push origin "$TAG"

# --- (f) publish -----------------------------------------------------------
for ASSET in "${ASSETS[@]}"; do
    if [ ! -f "$ASSET" ]; then
        echo "ERROR: ${ASSET} missing — cannot publish an unsigned/missing build." >&2
        exit 1
    fi
done

echo "==> Publishing GitHub release ${TAG}..."
if [ "$BETA" = true ]; then
    gh release create "$TAG" "${ASSETS[@]}" \
        --title "${TITLE}" \
        --notes-file "$NOTES_FILE" \
        --prerelease
else
    gh release create "$TAG" "${ASSETS[@]}" \
        --title "${TITLE}" \
        --notes-file "$NOTES_FILE"
fi

echo "==> Released ${TAG}."

# --- (g) best-effort Homebrew tap bump (stable only) ------------------------
if [ "$BETA" = false ]; then
    echo "==> Updating Homebrew tap..."
    if ! bash scripts/update_tap.sh "$VERSION" "$ZIP_PATH"; then
        echo "WARNING: failed to update inequitas/homebrew-tap for ${TAG}." >&2
        echo "         The GitHub release itself succeeded — update the cask manually:" >&2
        echo "         scripts/update_tap.sh ${VERSION} ${ZIP_PATH}" >&2
    fi
fi
