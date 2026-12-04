# Word report

Add `-WordReport` to any run to also write a customer-facing Word document next to the dashboard:

```powershell
./Invoke-CopilotReadinessAssessment.ps1 -TenantId <tenant> -CustomerName 'Contoso' -Collect Graph, Exchange `
    -WordReport -PreparedBy 'Your Company'
```

The file is `CopilotReadiness-<customer>.docx` in the run's output folder. Word does not need to be installed on the machine that runs the toolkit.

The report is built from the same checks as the dashboard. Nothing in it is typed by hand, so re-running the toolkit after changes produces an updated report.

## What the reader sees

| Dot | Words | Meaning | Toolkit status |
|---|---|---|---|
| Green | Meets requirement | The item meets the requirement that was checked. | Pass |
| Yellow | Partial | Partly in place, or a decision is needed. | Warning |
| Red | Action needed | Not configured, or nothing close to it is in place. | Fail |
| Grey | Not assessed | The data was not available. Not a failure. | Not assessed |
| Grey | To verify | No report or interface exists; someone has to confirm it in a portal. | Manual |
| none | For information | Context such as counts; not rated. | Info |

Every dot is followed by its words, so the report reads the same in black and white. Within each section, items that need action are listed first.

An item that could not be assessed is never shown as red. Its row says what data was missing, gives the recommendation for that item, and links the Microsoft guidance, so the customer can see why the item matters before Copilot is rolled out.

An area's dot is red when at least one item needs action, yellow when at least one is partly in place, green when the items that could be checked meet the requirement, and grey when nothing in it could be checked.

The colors and the area rule are toolkit conventions. They are not Microsoft ratings.

## Sections

1. Cover page (image, title, who prepared it, date)
2. Introduction
3. How to read this report
4. Summary (one row per area)
5. One section per area, each with a table: Aspect, Status, Findings, Recommendations
6. Action plan (red and yellow items, most important first)
7. Conclusion and next steps
8. Appendix A: data used in this assessment
9. Appendix B: check reference (identifier, rule, Microsoft guidance)

## Choosing what goes in

Edit `config/word-report.json`, or copy it and pass the copy with `-WordReportConfig <path>`.

| Setting | What it does |
|---|---|
| `Sections.<name>` | `true` or `false` for each section in the list above. |
| `Areas` | The customer-facing areas, in order. Each has a `Title`, an `Intro` sentence, the toolkit `Domains` it covers, and `Include`. Set `Include` to `false` to leave an area out. Move a domain code to another area to regroup. |
| `ShowInformational` | `false` hides the "For information" rows. |
| `ShowMicrosoftLinks` | `false` removes the Microsoft links from the Recommendations column (they stay in Appendix B). |

For one run, `-WordExcludeDomains` leaves domains out without editing the file, for example `-WordExcludeDomains FB, DV`. Domain codes: LIC, USE, CCS, ID, EP, DA, IP, LC, AM, AG, PP, DV, FB, DC, GOV.

A domain that the settings file does not mention is reported under "Other areas", so a newly added domain is never dropped silently.

## Branding

In `config/word-report.json`, section `Branding`:

| Setting | What it does |
|---|---|
| `CompanyName` | Printed as "Prepared by ...". `-PreparedBy` on the command line overrides it. |
| `CoverImage` | A PNG or JPEG shown at the top of the cover page. A path relative to the toolkit folder, or a full path. Leave empty for no image. |
| `CoverImageWidthInches` | Image width on the page, up to 6.5. |
| `AccentColor` | Six-digit hex color for the title and headings, for example `1F3864`. |

The cover image set by default is `config/branding/cover-mt-baker.png`, a photo of Mount Baker added by the repository owner. It is 540 by 360 pixels, so it looks soft at the full 6.5 inch width; set `CoverImageWidthInches` lower or use a larger photo for a sharper cover. Where the photo came from and its license are not recorded in this repository, so confirm you have the right to use it before sending a report to a customer. A drawn placeholder with no such question, `config/branding/cover-placeholder.png`, is also included. To use your own image, save a PNG or JPEG in `config/branding/` and set `CoverImage` to its path. Use only an image you have the right to use; for a photo from the web, check its license first.

## Limits

- The wording of findings and recommendations comes from the checks. Review the document before sending it; it is a draft for the consultant, not a finished deliverable.
- The report does not include the overall score. The dashboard has it.
- Tables are fixed-width for US Letter portrait.
