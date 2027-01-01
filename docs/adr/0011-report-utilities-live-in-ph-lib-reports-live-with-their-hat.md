# Report utilities live in ph-lib; the reports that use them live with their hat

Generated HTML reports share two utilities: the **Report style**, which sets how
every report looks and builds it into one self-contained file, and the
**Publish step**, which promotes a Scratch artifact onto a pull request as a
Published PR artifact. Both live in `ph-lib` as Primitives, because `ph-plan`,
`ph-build`, and plugins still to come all produce reports, and `ph-lib` is the
only plugin every one of them can rely on.

A report that serves one hat's workflow lives with that hat, even when its
siblings are in `ph-lib`. The **Visual diff** is a front-end review step that
runs after a Verification skill and is called from Opening a PR, so it lives in
`ph-build`.

## Considered options

- **Visual diff in `ph-lib`, beside its siblings.** One place for everything
  visual. Rejected: it would be `ph-lib`'s first skill that belongs to one
  hat's work, which [ADR-0002](0002-ph-lib-is-a-library-not-a-hat.md) names as
  erosion. It is neither a Primitive another router needs for its own work nor
  an Operator tool that acts only on the conversation.
- **Both utilities in `ph-build`.** Rejected: `ph-plan` and future hats could
  not reach them without depending on another hat.

## Consequences

- Moving any of the three later is a rename across plugins, a major bump.
- A report in a hat degrades when a utility is missing rather than stopping:
  without the Report style it uses its own built-in look, and without the
  Publish step it stays in Scratch and says so.
- The test for a new report-related skill: does it care what the report says?
  If not, it is a utility and goes in `ph-lib`. If so, it goes with the hat
  whose workflow produces it.
