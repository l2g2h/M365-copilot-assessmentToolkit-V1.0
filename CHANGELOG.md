# Changelog

## Unreleased (l2g2h fork)

Changes made in this fork after 1.0.1. Each links to its pull request or commit so it can be reviewed or reverted on its own. Sources are Microsoft Learn pages; items marked "toolkit design" have no Microsoft source.

Fixes

- **Copilot user count summary no longer returns Bad Request (A1).** The request used `period='D30'`, which is a report version v1 value. The report version defaults to v2, which accepts D7, D28, D90, D180, and ALL, so the request now uses D28. The path stays on Graph API `/v1.0`. [Pull request 1](https://github.com/l2g2h/M365-copilot-assessmentToolkit-V1.0.14/pull/1). Source: [getMicrosoft365CopilotUserCountSummary](https://learn.microsoft.com/en-us/microsoft-365/copilot/extensibility/api/admin-settings/reports/copilotreportroot-getmicrosoft365copilotusercountsummary).
- **`-NoTypeInformation` removed from `Export-Csv` calls (A2).** It has been the default since PowerShell 6.0 and newer PowerShell versions print a warning for it. `src/Common.ps1` (commit 461f767) and `tests/New-SampleEvidence.ps1` ([pull request 8](https://github.com/l2g2h/M365-copilot-assessmentToolkit-V1.0.14/pull/8)). Source: [Export-Csv](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/export-csv).
- **Check DA-09 points to Restricted Content Discovery (A5).** Restricted SharePoint Search is retiring and Microsoft blocks new enablement from July 31, 2026, so the recommendation no longer suggests it. [Pull request 5](https://github.com/l2g2h/M365-copilot-assessmentToolkit-V1.0.14/pull/5). Sources: [Restricted SharePoint Search](https://learn.microsoft.com/en-us/sharepoint/restricted-sharepoint-search), [Restricted Content Discovery](https://learn.microsoft.com/en-us/sharepoint/restricted-content-discovery).

New checks

- **LIC-05: Copilot users are not on device-based licensing (B1).** Microsoft states Copilot "isn't available with device-based licensing for Microsoft 365 Apps for enterprise". The check reads the license list already collected (SKU `OFFICE_PROPLUS_DEVICE1`) and warns when the tenant owns any. It never fails, because owning the license does not show which users rely on it. Licensing and Deployment now gets a score whenever Graph is collected. [Pull request 11](https://github.com/l2g2h/M365-copilot-assessmentToolkit-V1.0.14/pull/11). Sources: [Copilot requirements](https://learn.microsoft.com/en-us/microsoft-365/copilot/microsoft-365-copilot-requirements), [Product names and service plan identifiers](https://learn.microsoft.com/en-us/entra/identity/users/licensing-service-plan-reference).
- **LIC-06: Copilot licensed users have an Exchange Online mailbox (B2).** The Exchange collector now reads the mailbox list (`Get-EXOMailbox`, new dataset `EXO_Mailboxes`, sign-in name and mailbox type only) and compares it with Copilot licensed users. Warn when any licensed user has no mailbox; Info when nobody holds a Copilot license. Warn rather than Fail is a toolkit design choice. [Pull request 13](https://github.com/l2g2h/M365-copilot-assessmentToolkit-V1.0.14/pull/13). Sources: [Copilot requirements, mailbox](https://learn.microsoft.com/en-us/microsoft-365/copilot/microsoft-365-copilot-requirements#mailbox-requirements), [Get-EXOMailbox](https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/get-exomailbox).
- **EP-03 (third-party cookies) and EP-04 (network and WebSockets), both Manual (B4).** Microsoft lists both as required, but they are set on devices, browsers and the network, so no tenant API or export reports them. [Pull request 12](https://github.com/l2g2h/M365-copilot-assessmentToolkit-V1.0.14/pull/12). Source: [Copilot requirements](https://learn.microsoft.com/en-us/microsoft-365/copilot/microsoft-365-copilot-requirements).

The toolkit now has 59 checks (55 in 1.0.1).

Dashboard

- **Unscored domains say why (N1, toolkit design).** A domain that shows "n/a" now states the reason (Informational only, Manual review only, Not collected, Needs export, Needs license, Collection failed, or No data returned) on the Overview, in the sidebar tooltip, and on the domain page. See docs/USAGE.md, section 5. [Pull request 7](https://github.com/l2g2h/M365-copilot-assessmentToolkit-V1.0.14/pull/7).
- **Sidebar footer removed (toolkit design).** The "Toolkit v<version> / Read-only collection" text no longer appears under the navigation (commit 0047cbb). The toolkit version is still shown on the About page and in `manifest.json`.

Documentation

- **App registration needs a second redirect URI (A3).** `ms-appx-web://Microsoft.AAD.BrokerPlugin/<application-id>` is required for Windows broker sign-in; without it sign-in fails with AADSTS500113. Also documents `Set-MgGraphOption -DisableLoginByWAM $true`. [Pull request 3](https://github.com/l2g2h/M365-copilot-assessmentToolkit-V1.0.14/pull/3). Source: [Authentication types, Microsoft Graph PowerShell](https://learn.microsoft.com/en-us/powershell/microsoftgraph/authentication-commands?view=graph-powershell-1.0#authentication-types).
- **Sign in again after activating PIM roles (A4).** A session that signed in before activation keeps a token without the roles. [Pull request 4](https://github.com/l2g2h/M365-copilot-assessmentToolkit-V1.0.14/pull/4). Source: [Activate Microsoft Entra roles in PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-activate-role).
- **Graph_CopilotPackages Forbidden explained (A6).** Microsoft Learn states the Package Management API requires a Microsoft Agent 365 license. [Pull request 6](https://github.com/l2g2h/M365-copilot-assessmentToolkit-V1.0.14/pull/6). Source: [List copilotPackages](https://learn.microsoft.com/en-us/microsoft-365/copilot/extensibility/api/admin-settings/package/copilotpackages-list).
- **Copilot readiness report export, step by step.** `docs/EVIDENCE.md` gains numbered steps for the export that feeds the update channel checks (EP-01, EP-02); Microsoft publishes no API for it. Also records that Global Reader is not among the roles that can view usage reports and that the report is not available in GCC, GCC High, or DoD. [Pull request 10](https://github.com/l2g2h/M365-copilot-assessmentToolkit-V1.0.14/pull/10). Sources: [Copilot readiness report](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/microsoft-365-copilot-readiness), [Usage reports overview](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/activity-reports).
- **New page docs/GAPS.md.** For every check that can show "n/a" or "Not assessed": whether the toolkit reads it automatically, whether Microsoft offers a programmatic route, export steps, and four candidates for further automation. Reviewed against Microsoft Learn on 2026-12-03.

Verification status (2026-12-03)

- Automated tests: the repository's `validate` workflow (offline self-test, mock-tenant collector test, script analysis, module import on Windows and Linux) passed on `main` after every merge listed above.
- Live tenant: not yet run since these changes. A1, LIC-05, and LIC-06 in particular need one live run with `-Collect Graph, Exchange`.
- Not regenerated: `docs/sample-dashboard.html` still shows the 55 checks from 1.0.1.
- Toolkit version: the version recorded in the output (dashboard About page, `manifest.json`, run log) is now read from the toolkit folder name when it carries a three-part version such as `V1.0.21`, and falls back to `1.0.21` otherwise. Toolkit design; no Microsoft source.

## 1.0.1 (2026-10-02)

Fixes found in the first live customer run, where every collector failed and the report was empty.

- **Collectors now run in separate PowerShell processes.** Microsoft Graph, SharePoint Online, Exchange Online, and Az modules ship conflicting versions of MSAL and System.Text.Json; loaded into one process, the second module to sign in failed ("Could not load file or assembly Microsoft.Identity.Client", "No valid OAuth 2.0 authentication session exists"). Each group (Graph, SharePoint, Purview plus Exchange, Power Platform plus Fabric) now loads its module in a clean process and hands its results back to the main run.
- **Microsoft.Graph.Authentication 2.41.0 is skipped.** It fails to load System.Text.Json 10.0.0.0 on PowerShell 7.5 (msgraph-sdk-powershell issue 3810). The toolkit uses the newest other installed version, and Install-Prerequisites.ps1 installs 2.40.0 when only 2.41.0 is present (config/modules.json).
- **Missing API properties no longer stop a collector.** StrictMode is removed and every API field is read safely, so an omitted property (for example `linkedEnvironmentMetadata` or `enabledSecurityGroups`) becomes an empty value.
- **Graph paging fixed.** `@odata.nextLink` is now followed correctly.
- **Power Platform inventory request fixed** (HTTP 400): the request body now follows the Microsoft Learn example with `$type` first in each clause, and includes environment type and Managed Environment state, which now feed checks PP-01 and PP-02 when no portal export is supplied.
- **Fabric tenant settings** read from `tenantSettings` as documented, with continuation paging.
- **SharePoint** retries through Windows PowerShell compatibility when the native sign-in fails, as Microsoft Learn recommends for PowerShell 7.
- **Graph Copilot usage JSON** column names (for example `wordCopilotLastActivityDate`) are mapped for per-app metrics.
- **Evidence import** skips the toolkit's own files and earlier run outputs when -EvidencePath points at the toolkit folder, and warns.
- **Visibility:** a collection summary is printed after collection, an error line appears when no tenant data was collected, and the dashboard shows a red banner linking to Diagnostics when collectors fail.
- **Tests:** a mock tenant (tests/Mock-Tenant.ps1) now exercises every live collector end to end in separate processes, and a Windows CI job installs the real Microsoft modules and verifies each group loads in isolation (tests/Test-ModuleLoad.ps1).

## 1.0.0 (2026-10-01)

First release of the rebuilt toolkit (replaces NeoCore3/m365-copilot-assessmen).

- Hybrid model: read-only collection (Microsoft Graph, SharePoint Online, Security & Compliance, Exchange Online audit, Power Platform, Fabric) plus automatic recognition of 24 portal export types by header row (CSV and XLSX, including Purview exports with title blocks).
- Commercial, GCC, and GCC High cloud profiles.
- Analysis engine producing about 90 metrics with denominators and sources, and 55 checks across 15 readiness domains with Microsoft Learn references.
- Automated readiness indicator with risk-weighted domain scores, coverage, and confidence flags; missing data reported as NO DATA AVAILABLE and never scored as a failure.
- Self-contained HTML dashboard (overview, domains, checks with details panel, metrics, data coverage, evidence inventory with SHA-256, diagnostics, dark mode, print).
- CSV exports for metrics, checks, domain scores, dataset status, evidence inventory, diagnostics, and normalized source data; manifest and run log.
- Repairs the Copilot Search export (unquoted commas), detects OneDrive versus SharePoint DAG reports by URL, splits Everyone and EEEU item reports, keeps older snapshots as prior versions, labels portal-capped exports as samples.
- Permissions verified against Microsoft Learn: docs/PERMISSIONS.md (roles, Graph scopes, consent options, per-API requirements, access request template), Test-Prerequisites.ps1, and -GraphClientId for a client-registered app.
- Global-service-only Graph APIs (Copilot reports, report settings, Copilot packages) are marked Unsupported in GCC High instead of being called.
- Synthetic sample evidence generator, offline self-test, and GitHub Actions validation on Windows and Linux.
