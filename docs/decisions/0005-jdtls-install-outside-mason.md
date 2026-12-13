# 0005. Install jdtls from Eclipse milestones, not Mason

- Status: Accepted
- Date: 2026-12-13

## Context
Mason's `jdtls` package pins an Eclipse snapshot file by build timestamp. Eclipse prunes old snapshots, so on 2026-12-13 the install failed with a 404 (`jdt-language-server-1.64.0-202610191322.tar.gz`). Java is the focus of this config and must install at first launch.

## Options considered
- Keep Mason and wait for a registry fix: Java breaks on fresh machines until then.
- Install a pinned milestone ourselves: milestones are permanent; checksums are published next to each tarball.

## Decision
`lua/lang/java_server.lua` downloads the pinned milestone (`1.64.0`) from `download.eclipse.org/jdtls/milestones`, verifies its SHA-256, and extracts it to `stdpath('data')/jdtls/<version>`. It runs at first launch and when a Java file is opened before it finishes. Needs `curl`, `tar`, and `sha256sum` or `shasum`. Other languages still use Mason.

## Consequences
- Bumping jdtls is a one-line version change in `java_server.lua`.
- Java debug and test bundles (later) come from Mason (`java-debug-adapter`, `java-test`) or the same mechanism if their packages break.
