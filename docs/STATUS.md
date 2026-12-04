# Status and handover notes

Written 2026-12-04. This page records what is known about the toolkit at the point where active development paused, so that someone picking it up later (or coming back to it) does not have to rediscover it. It describes this fork, not the original repository.

## Where things stand

- The toolkit works: 66 checks in 15 domains, an HTML dashboard, CSV output, and an optional Word report (`-WordReport`).
- It is in maintenance mode. Small corrections are still made; larger new work (sign-in without a user, device and network checks, more identity checks) is planned as a separate Maester pack written from scratch, not as additions here.
- Licence: this repository has no licence file, and neither does the repository it was forked from. Most of the code is the original author's. Treat it as "all rights reserved" unless that changes; do not copy its code into projects that need a clear licence.

## What has been verified, and how

| Area | Automated tests | Live tenant |
|---|---|---|
| Script parsing, script analysis, module import (Windows and Linux) | Yes, on every pull request | n/a |
| Import of portal exports, analysis, scoring (synthetic data) | Yes | Readiness report and Active sites exports recognized in one run |
| Graph collector | Mock tenant | Yes, one small tenant without Copilot licenses |
| Power Platform inventory and environments, Fabric tenant settings | Mock tenant | Yes, same tenant |
| Word report | Structure checked by the tests | Produced from a live run and checked by converting it with LibreOffice. Not opened in Microsoft Word. |
| SharePoint collector, including data access governance and Restricted Content Discovery reports (DA-11) | Mock tenant | **No.** Not run since these were added. |
| Purview collector, including AI activity through `Export-ActivityExplorerData` (AM-03) | Mock tenant | **No.** |
| Exchange collector, including the mailbox check (LIC-06) | Mock tenant | **No.** |
| Microsoft 365 Apps inventory import (EP-05) | Synthetic file | **No.** Column names come from Microsoft's page, not from a real export. |
| Anything that needs assigned Copilot licenses (usage, adoption, idle licenses) | Synthetic data | **No.** The test tenant had none. |

"Mock tenant" means the collector ran against canned responses, which proves the plumbing and not Microsoft's real output.

## Assumptions that a live run should confirm

- `Export-ActivityExplorerData`: the role it needs (Microsoft's page names none) and the property names read from its records (Activity, Application, Happened, Workload).
- Restricted Content Discovery report: that the report list has a `Status` and a `ReportId` or `Id` property, that the download is a CSV in the current folder, and that each row is one site.
- Microsoft 365 Apps inventory export: that the header row contains `Update channel` and `Last contact`.
- Entra "Download users (Preview)": the header and value format of the Assigned licenses column. The standard download has no license column and is not recognized; `-Collect Graph` is the reliable source for users and licenses.
- SharePoint Online PowerShell with Global Reader only: Microsoft's pages disagree; see [PERMISSIONS.md](PERMISSIONS.md), section 3.

## Things a first-time user trips over

- The SharePoint, Exchange and Purview collectors need `Microsoft.Online.SharePoint.PowerShell` and `ExchangeOnlineManagement`. Run `./Install-Prerequisites.ps1` first. Without them those collectors fail and most data-security checks show as not assessed.
- Without `-SharePointAdminUrl` the SharePoint collector is skipped, even with `-Collect All`.
- The oversharing reports are two runs: `-DagMode Start` asks SharePoint to generate them, `-DagMode Export` downloads them later. `Start` is the only thing the toolkit does that is not a pure read.
- Activate PIM roles before signing in, and sign in again afterwards; a session from before activation does not have the roles.
- `Graph_CopilotPackages` returning Forbidden is expected without a Microsoft Agent 365 license.
- A tenant with no Copilot licenses produces no usage data, so the Usage and Adoption domain stays unscored.
- A score from a run where few checks could be assessed says little. Read the "percent of checks scored" figure next to it.

## Known gaps and ideas not built

- `docs/sample-dashboard.html` still shows the 55 checks of version 1.0.1; regenerating it needs a run of the offline self-test.
- No comparison between two runs (before and after remediation).
- No check of operating system versions against the Copilot app requirement (would read Intune managed devices through Microsoft Graph).
- Governance checks considered and not built: Restricted Access Control, an exact match of the DLP policy to the Microsoft 365 Copilot location, DLP for prompts, audit log retention policies.
- Found in Microsoft's own readiness tool and not present here: risky users, and Power Platform DLP policies and connectors. Added since this page was first written, and checked against a mock tenant only: guest, app-consent and cross-tenant settings (ID-06 to ID-08), active versus eligible Global Administrators (ID-09), MFA registration per user (ID-10, opt-in with `-IncludeMfaRegistration`), and Insider Risk policies read automatically (AM-04).
- Sign-in is delegated (a person signs in). There is no app-only sign-in.
- ID-01 counts only enforced Conditional Access policies. A policy in report-only mode is not counted and is not mentioned in the finding.

## Comparison with Microsoft's readiness tool

Microsoft publishes https://github.com/microsoft/m365-copilot-automated-readiness-assessment (Python and PowerShell, MIT licence, CSV and Excel output). Reviewed 2026-12-04 at its commit of 2026-10-01. It is organized around license service plans (about 190 recommendation modules, one per plan) with tenant data added in places, and is strongest on Entra, Defender, Purview policies and Power Platform. It does not read SharePoint oversharing, Copilot usage, update channel or mailbox prerequisites, and it has no scoring, dashboard or Word report. The two tools overlap little; the identity and Power Platform items listed above are the main things it has that this toolkit lacks.

## Where to look

- What each check measures and its threshold: [CHECKS.md](CHECKS.md)
- Why a check shows "Not assessed" and how to fill it: [GAPS.md](GAPS.md)
- Roles and consent: [PERMISSIONS.md](PERMISSIONS.md)
- Portal exports: [EVIDENCE.md](EVIDENCE.md)
- The Word report: [WORD-REPORT.md](WORD-REPORT.md)
- History of changes in this fork, each with its pull request: [../CHANGELOG.md](../CHANGELOG.md)
