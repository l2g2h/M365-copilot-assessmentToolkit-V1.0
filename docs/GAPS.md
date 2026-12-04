# Filling checks that show "n/a" or "Not assessed"

This page lists, for every check that the toolkit cannot always fill by itself, where the data comes from, whether Microsoft offers a programmatic route, and what to do. It was reviewed against Microsoft Learn on 2026-12-03 and updated on 2026-12-04 after three of the automation candidates in section 4 were built. "No programmatic route found" means none was found in that review, not that Microsoft has confirmed none exists.

The dashboard says why each unscored domain has no score (see [USAGE.md](USAGE.md), "Domains with no score"). Use this page to act on that reason.

## 1. Collect everything the toolkit can read first

Run all collectors before exporting anything by hand. Most "Not collected" reasons disappear.

```powershell
# Day 1: collect, and ask SharePoint to generate the data access governance reports
./Invoke-CopilotReadinessAssessment.ps1 -TenantId <tenant> -CustomerName '<name>' `
    -Collect Graph, SharePoint, Purview, Exchange, PowerPlatform, Fabric `
    -SharePointAdminUrl 'https://<tenant>-admin.sharepoint.com' -DagMode Start

# Later, when the reports are ready: download them and analyze
./Invoke-CopilotReadinessAssessment.ps1 -TenantId <tenant> -CustomerName '<name>' `
    -Collect Graph, SharePoint, Purview, Exchange, PowerPlatform, Fabric `
    -SharePointAdminUrl 'https://<tenant>-admin.sharepoint.com' -DagMode Export `
    -EvidencePath '<folder with portal exports>'
```

Roles and consent for each collector are in [PERMISSIONS.md](PERMISSIONS.md). Activate PIM roles before signing in ([SETUP.md](SETUP.md)).

## 2. What each group of checks needs

| Checks | Read automatically today | Programmatic route (Microsoft Learn) | What to do when it is still not assessed |
|---|---|---|---|
| USE-01, USE-03, USE-04, LIC-02 (Copilot usage) | Yes, `-Collect Graph` (`getMicrosoft365CopilotUsageUserDetail`) | Yes, in use | Microsoft states this API "only returns usage data for users who have a Microsoft 365 Copilot license". With no Copilot licenses assigned there is nothing to read or export; the dashboard shows "No data returned". Re-run after licenses are assigned and used. [Source](https://learn.microsoft.com/en-us/microsoft-365/copilot/extensibility/api/admin-settings/reports/copilotreportroot-getmicrosoft365copilotusageuserdetail) |
| USE-05, LIC-03 (unlicensed Copilot Chat use) | No | No. Microsoft states "Unlicensed Copilot Chat usage data isn't available through Microsoft Graph reports APIs" and names the admin center Copilot Chat usage report, the Purview audit log, and `Search-UnifiedAuditLog` instead. [Source](https://learn.microsoft.com/en-us/microsoft-365/copilot/extensibility/api/admin-settings/reports/copilotreportroot-getmicrosoft365copilotusageuserdetail) | Export the Copilot Chat usage report (section 3.2). |
| USE-02 (Viva Insights weekly active rate) | No | No programmatic route found. Export is a preview feature of the Copilot Dashboard. [Source](https://learn.microsoft.com/en-us/viva/insights/org-team-insights/export-copilot-metrics) | Export from the Copilot Dashboard (section 3.3). Needs at least 50 assigned Copilot or Viva Insights licenses. |
| EP-01, EP-02 (update channel) | No | No programmatic route found for the readiness report. | Export the Copilot readiness report ([EVIDENCE.md](EVIDENCE.md), "Copilot readiness report: step by step"). Not available in GCC, GCC High, or DoD; use EP-05 there. |
| EP-05 (update channel per device, from the Microsoft 365 Apps inventory) | No (import) | No programmatic route found for the inventory. [Source](https://learn.microsoft.com/en-us/microsoft-365-apps/admin-center/inventory) | Export the inventory ([EVIDENCE.md](EVIDENCE.md), "Microsoft 365 Apps inventory: update channel per device"). The toolkit recognizes it as `IMP_AppsInventory`. See section 4, item 3. |
| LIC-04 (license counts reconcile) | Partly (directory side from Graph) | Readiness side is export only | Export the Copilot readiness report, as above. |
| LIC-05 (device-based licensing) | Yes, `-Collect Graph` | Yes, in use | Nothing. |
| LIC-06 (Exchange Online mailbox) | Yes, `-Collect Graph, Exchange` | Yes, in use (`Get-EXOMailbox`) | Run both collectors. Shows Info until a user holds a Copilot license. |
| DA-01 to DA-06, DA-10, IP-02 (oversharing, from data access governance reports) | Yes, `-Collect SharePoint -DagMode Start`, then `-DagMode Export` | Yes, in use (`Start-`, `Get-`, `Export-SPODataAccessGovernanceInsight`) | The reports require SharePoint Advanced Management, which Microsoft says is available as part of Microsoft 365 Copilot or as an add-on. Without it these stay not assessed. [Source](https://learn.microsoft.com/en-us/microsoft-365/copilot/microsoft-365-copilot-requirements#secure-and-governed-foundation) |
| DA-07, DA-08 (tenant sharing settings) | Yes. DA-07 with `-Collect Graph` or `SharePoint`; DA-08 with `-Collect SharePoint` | Yes, in use | Nothing. |
| DA-11 (Restricted Content Discovery in use) | Yes, `-Collect SharePoint -DagMode Start`, then `-DagMode Export` (dataset `SPO_RcdSites`) | Yes, in use (`Start-` and `Get-SPORestrictedContentDiscoverabilityReport`). Microsoft states it requires a Copilot license and SharePoint Advanced Management. Not yet confirmed in a tenant; see section 4, item 2. [Source](https://learn.microsoft.com/en-us/sharepoint/restricted-content-discovery) | Without `-DagMode`, or without SharePoint Advanced Management, it stays not assessed. Informational; never scored. |
| LC-01 (inactive sites) | Yes, `-Collect SharePoint` (`Get-SPOSite`) | Yes, in use | Or export Active sites from the SharePoint admin center. |
| LC-03 (storage on unlabeled sites) | No | Not reviewed | Export Active sites: SharePoint admin center > Sites > Active sites > Export. |
| IP-01, IP-03, IP-04, IP-05, LC-02 (labels, DLP, auto-labeling, retention) | Yes, `-Collect Purview` | Yes, in use | Nothing. |
| AM-01, AM-02 (audit on, Copilot interactions recorded) | Yes, `-Collect Exchange` | Yes, in use | AM-02 warns when there are no Copilot interactions yet. |
| AM-03 (DSPM AI activity) | Yes, `-Collect Purview` (dataset `PV_AiActivity`; interaction count only) | Yes, in use. `Export-ActivityExplorerData` (Security & Compliance PowerShell), filtered to CopilotInteraction and AIAppInteraction for the last 7 days. Not yet confirmed in a tenant; see section 4, item 1. [Source](https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/export-activityexplorerdata) | If the dataset shows Failed, or to include the count of interactions with sensitive information types, export from Purview: DSPM > Activity explorer > AI activities > Export. An imported export takes priority. |
| IP-06, AG-03, GOV-01 (DSPM data risk assessment, AI observability, apps and agents) | No | No programmatic route found | Export from the Purview portal (paths in [EVIDENCE.md](EVIDENCE.md)). |
| AG-01, AG-02 (agent ownership and adoption) | No | No programmatic route found for the usage report. | Export the Agents usage report (section 3.4) and the agent registry (Microsoft 365 admin center > Agents > All agents > Export). |
| DC-01 and the other Agent Catalog checks | Yes, `-Collect Graph`, when licensed | Yes, in use. Microsoft: the Package Management API "requires a Microsoft Agent 365 license". [Source](https://learn.microsoft.com/en-us/microsoft-365/copilot/extensibility/api/admin-settings/package/copilotpackages-list) | Without the license, record as not available. |
| PP-01, DV-01 (Power Platform environments and agents) | Yes, `-Collect PowerPlatform` | Yes, in use | Not enabled for government clouds; export instead. |
| PP-02, PP-03 (Managed Environments, agent authentication) | No | Not reviewed | Export: Power Platform admin center > Manage > Inventory > Agents > Export. |
| FB-01 (Fabric Copilot settings) | Yes, `-Collect Fabric` | Yes, in use | Informational; never scored. |
| CCS-02, CCS-03, CCS-04, DA-09, AM-04, AG-04, GOV-02, EP-03, EP-04 | No (Manual) | None found. For DA-09, the Restricted Content Discovery part is now read as DA-11 (see that row); Restricted Access Control and the other policies remain manual. | Verify in the portal named on the check and keep a screenshot. EP-04: run Microsoft's [connectivity test for the Copilot app](https://connectivity.m365.cloud.microsoft/copilot). |

## 3. Export steps

All usage reports share the same first steps and the same two prerequisites. Sources: [Usage reports overview](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/activity-reports), and the page for each report.

Prerequisites:

- A role that can view usage reports. Microsoft lists Global Administrator, Exchange Administrator, SharePoint Administrator, Usage Summary Reports Reader (no user details), Reports Reader, Teams Administrator, Teams Communications Administrator, User Experience Success Manager (no user details), and AI Administrator. Global Reader is not on the list.
- User names visible. Microsoft 365 admin center > Settings > Org settings > Services tab > Reports > clear **Conceal user, group, and site names in all reports** > Save. Microsoft states Global Administrators can change it and that it takes a few minutes to apply.

Common first steps:

1. Go to the [Microsoft 365 admin center](https://admin.microsoft.com).
2. Select **Reports** (select **Show all** first if it is not shown), then **Usage**.
3. Under Reports, select **Microsoft Copilot**.

### 3.1 Copilot readiness report (EP-01, EP-02, LIC-02, LIC-03, LIC-04)

See [EVIDENCE.md](EVIDENCE.md), "Copilot readiness report: step by step".

### 3.2 Copilot usage and Copilot Chat usage reports (USE-01, USE-03, USE-04, USE-05, LIC-02, LIC-03)

4. Select **Copilot**, then the **Usage** tab. Set the period to 180 days and select **Export**. The toolkit recognizes the file as `IMP_CopilotUsage`. With `-Collect Graph` this export is optional.
5. For unlicensed Copilot Chat use, open the Copilot Chat usage report under the same Reports > Usage area and select **Export**. The toolkit recognizes it as `IMP_CopilotChat`. Microsoft's page: [Microsoft Copilot Chat usage](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/microsoft-copilot-usage). The exact menu name was not confirmed in this review; follow that page if it differs.

### 3.3 Viva Insights Copilot Dashboard export (USE-02)

Source: [Export Copilot metrics from the Microsoft Copilot Dashboard (preview)](https://learn.microsoft.com/en-us/viva/insights/org-team-insights/export-copilot-metrics).

Prerequisites Microsoft states: at least 50 Copilot or Viva Insights licenses assigned in the tenant, and global access to the Copilot Dashboard (for example a Viva Insights Analyst with global access, or a Global Administrator). Data processing takes up to seven days after licenses are assigned.

1. Open the Copilot Dashboard in Viva Insights.
2. Select **Export data**.
3. Select **Export by week** (last six months). The toolkit expects person-week rows.
4. Wait for the download to start. Microsoft notes that large files take additional time to process.

A tenant below 50 licenses cannot produce this export, so USE-02 stays not assessed there.

### 3.4 Agents usage report (AG-02)

Source: [Microsoft Copilot Agents usage report](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/microsoft-365-copilot-agents-new). Microsoft has deprecated the earlier agent usage report in favor of this one.

4. Select **Agents**.
5. Export each tab the toolkit reads: Agents, Users and agents, and Users (see the table in [EVIDENCE.md](EVIDENCE.md) for the columns it looks for). The report covers the last 7 or 30 days.

Not available in GCC, GCC High, or DoD according to Microsoft's report availability table.

### 3.5 Other exports

Paths for the SharePoint, Purview, and Power Platform exports are in the table in [EVIDENCE.md](EVIDENCE.md). Those portal paths come from the original toolkit and were not re-checked against Microsoft Learn in this review.

## 4. Candidates for more automation

The review on 2026-12-03 found four candidates with a Microsoft source for the data. Items 1 to 3 are now built; item 4 is not. None of the three built items has been confirmed in a live tenant yet.

1. **Built: DSPM AI activity (AM-03)** with `Export-ActivityExplorerData` in the Purview collector (dataset `PV_AiActivity`). Open points: Microsoft's page does not name the role the cmdlet needs, and the property names read from the returned records (Activity, Application, Happened, Workload) need a run in a tenant with AI activity. The count of interactions with sensitive information types still comes only from the portal export. [Source](https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/export-activityexplorerdata)
2. **Built: Restricted Content Discovery (check DA-11; was part of DA-09)**. The SharePoint collector uses the tenant report (`Start-SPORestrictedContentDiscoverabilityReport` and `Get-SPORestrictedContentDiscoverabilityReport`) when `-DagMode` is used (dataset `SPO_RcdSites`). Microsoft also documents `Get-SPOSite -Identity <site-url> | Select RestrictContentOrgWideSearch` per site, which the toolkit does not use. Requires a Copilot license and SharePoint Advanced Management. Open point: Microsoft's page shows the commands but not their output, so the report's properties and the downloaded file's layout need a tenant run. [Source](https://learn.microsoft.com/en-us/sharepoint/restricted-content-discovery)
3. **Built: update channel per device (check EP-05)** from the Microsoft 365 Apps admin center inventory, which lists each device's update channel and last signed-in user and can be exported from **Inventory > Show all devices**. It is a second import (`IMP_AppsInventory`), useful where the readiness report is unavailable. No API was found for it. Open point: the column names come from Microsoft's page; the header row of a real export has not been checked. [Source](https://learn.microsoft.com/en-us/microsoft-365-apps/admin-center/inventory)
4. **Not built: operating system versions** for the Copilot app requirement, from Intune managed devices through Microsoft Graph. Needs the Intune read permission added to the app registration.
