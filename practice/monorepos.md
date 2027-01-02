# Combining repositories

Keep one product in one repository when a change often spans its parts. A component can still
have its own build, version and release. Keep unrelated products, shared libraries, company
standards, restricted content and live infrastructure in their own repositories.

## Before the move

- Confirm ownership, visibility, licenses and who may read the combined history. Check for
  secrets in the current files and all history being transferred. Resolve findings before copying.
- Record each source branch, commit and tree. Compare them with what is deployed. Account for
  open changes, issues, tags, releases, large files, submodules and recovery copies.
- Set up a [protected repository](repositories.md#settings) with the agreed access. Keep
  publishing and mirrors off until verified.

## Import

Put each component in an ordinary top-level directory. Preserve the original trees in an import
commit with the source commits as parents. Keep adaptations separate. A squash merge loses
ancestry, so retain the import under a signed, protected archive tag. Verify its signature,
parents and tree IDs from a fresh fetch. Keep the originals available for any other history.

Document the layout and how to retrieve history. Give each component a [README](writing.md#readme).
Provide root commands for development and verification. Test shared contracts across components.
Keep build contexts, artifact names and release channels separate where they differ.

## Cutover

Run the old and new checks side by side. Test builds without publishing. Compare the artifacts,
rehearse rollback and record the last working versions. Check for new source commits again.
Reconcile changes before switching writers. Only one pipeline may publish each artifact.

Use the [review rules](changes.md#review) and existing release authority. Verify deployments and
clients after switching. On failure, stop the new publisher, restore the previous artifacts and
writer, and verify recovery. Keep the old repositories until outstanding work and release
references are reconciled. Follow the [retirement rules](repositories.md#retiring-one).
