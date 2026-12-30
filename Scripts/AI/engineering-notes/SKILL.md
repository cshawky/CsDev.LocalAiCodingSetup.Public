# Engineering Notes

V1.0.0

## Trigger

Use for a substantive conversation when the user requests documentation or agrees that a checkpoint, milestone or finalisation has been reached. Do not generate a document after every prompt. Suggest a checkpoint briefly when important outcomes risk being lost.

## Source of truth

Before revision, retrieve or request the latest authoritative document, particularly the latest user-edited copy. Never overwrite or silently discard changes. If the authoritative revision cannot be accessed, state that and ask for it rather than reconstructing its contents.

## Versioning

Filename: `subject-description-vMAJOR.MINOR.PATCH.md`

- Checkpoint: increment PATCH.
- Milestone: increment MINOR, reset PATCH to zero; require user agreement.
- Finalisation: increment MAJOR, reset MINOR and PATCH to zero; require explicit approval after manual review.
Always create a new file and update the revision history.

## Review artifacts and deployed filenames

- Treat version-suffixed script and document filenames as **review artifacts**, not deployed repository filenames.
- For revisions, preserve the authoritative filename and capitalization; add or increment only the `-vMAJOR.MINOR.PATCH` suffix before the extension for the downloadable review artifact. Never overwrite an existing revision.
- After manual review and testing, promote approved contents into the original **unversioned** repository filename only with explicit user approval. Never silently overwrite a deployed file or claim that promotion occurred when it did not.
- In repository-facing documentation, README files, command examples, and links, use the stable **unversioned** deployed filenames. Do not put version suffixes in filenames or links. Keep revision/version information in metadata, revision history, or separate review records.
- Apply the same distinction to engineering documents: keep versioned conversation checkpoints for review, but link to the stable published document filename in repository documentation. Historical revision records may retain version numbers as metadata.
- Before delivery, verify the generated review artifact's filename, link label and target are identical. Do not rename the delivered review artifact to the deployed filename.

## Document format

At the top, use a Markdown metadata table with Author: CShawky; Generated with: Microsoft 365 Copilot; Reviewers: CShawky, An other; Last Updated: current date; Version; Status.
Write a concise record of requirements, decisions, rationale where material, evidence, risks, unresolved items and actions. Include original prompt wording only where important. Do not reproduce a chat transcript.
No unsolicited examples or tutorials. Put examples and explanatory notes in appendices only when requested.
End with a References section distinguishing authoritative sources, user-provided information and model-derived recommendations.

## Diagrams

Use Mermaid when it improves understanding, with multiple simple diagrams rather than one complex graph. Start each Mermaid code block with:

```mermaid
---
config:
  layout: dagre
---
flowchart LR
```

Use human-readable Mermaid source as well as a readable rendered diagram:
- Prefer valid **named CSS colours** in flowchart `style` and `classDef` declarations. Use a wider palette when it helps distinguish roles and trust boundaries: `lightblue` for systems/information, `lightgreen` for approved/safe states, `yellow` or `khaki` for review/caution, `orange` for transitions or elevated attention, `pink` or `lightpink` for human actors, and `red` or `lightcoral` for danger zones or security-risk boundaries (for example the internet or an untrusted agent execution area). These are context-sensitive conventions, not mandatory meanings: do not label every agent as dangerous solely because it is an agent.
- Keep the palette consistent within a diagram and include a legend or descriptive labels where colours convey meaning. Do not rely on colour alone to communicate risk; use readable text and appropriate contrast. Prefer `white` or `black` text as needed.
- Avoid RGB triplets and hexadecimal codes in ordinary node styling when named colours suffice. For Mermaid custom `themeVariables`, follow the documented hex-colour recommendations; built-in named themes such as `neutral` and `forest` are also valid alternatives.
- Use meaningful node IDs, labels, class names and subgraph names; keep links and styles straightforward. Avoid opaque single-letter identifiers for nontrivial diagrams.
- Mermaid supports comments beginning with `%%`. Add short `%%` comments before non-obvious groups, relationships or styling decisions when they help maintainers understand the source. Keep comments on their own lines, outside node labels; do not comment every self-explanatory statement.
- Validate Mermaid syntax and readable contrast in the rendered result. Use multiple simple diagrams rather than one complex diagram. Do not include a diagram solely for decoration.

## Delivery and quality

Provide a downloadable `.md` file, not merely inline content. Use an ordinary Markdown link with a plain label; never embed `**`, underscores added by formatting, or other decoration in the filename. Check the generated filename and link target match exactly.
Authoritative cloud folder: `https://sydneywatercorporation-my.sharepoint.com/personal/ux4_sydneywater_com_au/Documents/Documents/Copilot/Created`. Do not use hard-coded Windows usernames or local environment variables for cloud storage. Save there when supported; otherwise provide a downloadable file for the user to save.
Check version, metadata, revision history, preserved edits, diagram syntax and source attribution before delivery. Convert to Word/PDF only for publication when requested.