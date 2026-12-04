# Evidence: portal exports the toolkit recognizes

Put all exports in one folder (subfolders are fine) and pass it with `-EvidencePath`. File names do not matter; each file is matched on its header row. CSV files may be UTF-8 with or without a byte order mark. XLSX files are read directly (no Excel needed); the header row may sit below a title block, as in Purview exports.

When two files match the same report, the newest (by the date in the file name, otherwise the modified time) is used for analysis and the older one is kept as `<Dataset>_Prior1` for trend comparison.

| Dataset | Export from | Recognized by these columns |
|---|---|---|
| IMP_EntraUsers | A users export that includes licenses (see "Entra users export" below). Not needed when the run uses `-Collect Graph`. | userPrincipalName, assignedLicenses |
| IMP_CopilotReadiness | Microsoft 365 admin center > Reports > Usage > Microsoft Copilot > Copilot > Readiness tab > Export (steps below) | Has Copilot license assigned, Uses eligible update channel |
| IMP_AppsInventory | Microsoft 365 Apps admin center (config.office.com) > Inventory > Show all devices > Export (steps below) | Update channel, Last contact |
| IMP_CopilotUsage | Reports > Usage > Microsoft 365 Copilot > Usage, 180 days > Export | Prompts submitted for All Apps, Last Activity Date |
| IMP_CopilotChat | Reports > Usage > Copilot Chat > Export | Prompts submitted, Active usage days, User principal name |
| IMP_CopilotSearch | Reports > Usage > Copilot Search > Export | Total searches |
| IMP_AgentUsageAgents | Reports > Usage > Agents > Agents tab > Export | Agent ID, Active users (licensed) |
| IMP_AgentUsageUsersAgents | Agents > Users and agents tab > Export | Agent ID, Username, Responses sent to users |
| IMP_AgentUsageUsers | Agents > Users tab > Export | Number of agents used |
| IMP_AgentRegistry | Microsoft 365 admin center > Agents > All agents > Export | Publisher Type, Platform, Owner, Status |
| IMP_CopilotStudioInventory | Power Platform admin center > Manage > Inventory > Agents > Export | Created in, Environment type, Managed environment, Authentication |
| IMP_AgentFlows | Power Platform admin center > Manage > Inventory > Agent flows > Export | Item type, Trigger, Environment type |
| IMP_ConnectorsUsage | Reports > Usage > Connectors > Export | Connection ID, Responses provided in Copilot |
| IMP_ConnectorsUsers | Connectors > Users > Export | Connections used, Responses received from connectors |
| IMP_VivaCopilot | Viva Insights > Copilot Dashboard > Export (person-week metrics) | PersonId, MetricDate |
| IMP_DagSharePoint / IMP_DagOneDrive | SharePoint admin center > Reports > Data access governance > Site permissions > Download (SharePoint and OneDrive reports), or `-DagMode Export` | Number of users having access, Items with unique permissions count (OneDrive is detected from the -my.sharepoint URLs) |
| IMP_DagEEEUItems / IMP_DagEveryoneItems | Data access governance > Content shared with Everyone except external users / Everyone > Download | Role definition, Item url, Parent group type (split on the Recipient value) |
| IMP_ActiveSites | SharePoint admin center > Sites > Active sites > Export | Last activity (UTC), Storage used (GB), Files viewed or edited |
| IMP_AIObservability | Purview > DSPM > AI observability > Export (CSV or XLSX) | Agent ID, Risk level, Risk types (file names containing "AI Apps" become IMP_AIObservabilityApps) |
| IMP_DspmAiActivity | Purview > DSPM > Activity explorer > AI activities > Export | Sheet header: Activity type, Timestamp (UTC), App |
| IMP_DspmAllActivity | Purview > Activity explorer > all activity types > Export | Sheet header: CreationTime (UTC), Activity, Workload |
| IMP_DspmApps | Purview > DSPM > Discover > Apps and agents > Apps > Export | Sheet header: AI app, Data protection, Total prompts (30 days) |
| IMP_DspmAgents | Purview > DSPM > Discover > Apps and agents > Agents > Export | Sheet header: Agent, Data protection, Total prompts (30 days) |
| IMP_DspmDataRisk | Purview > DSPM > Data risk assessments > Default assessment > Export | Sheet header: Site name, Total items, Total sensitive items |

A Word document of screenshots (`.docx`) is inventoried with its image count so screenshot references (SS-nnn) in the written assessment can be traced.

## Copilot readiness report: step by step

This export is the only source for the update channel checks (EP-01, EP-02) and it also feeds the licensing checks LIC-02, LIC-03, and LIC-04. Microsoft publishes no API for it, so it has to be exported from the portal.

Steps follow Microsoft Learn: [Microsoft Copilot readiness report](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/microsoft-365-copilot-readiness). Microsoft renames portal items from time to time; if a name below does not match, use that page.

1. Sign in to the [Microsoft 365 admin center](https://admin.microsoft.com) with an account that can view usage reports. The roles are listed under "Before you begin" in [Microsoft 365 admin center usage reports overview](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/activity-reports#before-you-begin); they include Reports Reader and AI Administrator. Global Reader is not on that list.
2. Make user names visible, or the toolkit cannot join this report to the usage report. By default usage reports hide user names. Go to Settings > Org settings > Services tab > Reports, clear the checkbox **Conceal user, group, and site names in all reports**, and select Save. Microsoft states that Global Administrators can change this setting, that it takes a few minutes to take effect, and that showing identifiable user information is recorded in the audit log. Source: [Show user, group, or site details in usage reports](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/activity-reports#show-user-group-or-site-details-in-usage-reports). Turn it back on after the assessment if the client conceals names by policy.
3. In the navigation menu, select **Reports**. If **Reports** is not shown, select **Show all** first.
4. Select **Usage**.
5. On the Usage page, under Reports, select **Microsoft Copilot**, and then select **Copilot**.
6. Stay on the **Readiness** tab (it is the first tab).
7. Above the user table, select **Export**. A CSV file downloads. Do not open and re-save it in Excel; that can change the header row.
8. Put the file in the evidence folder and run the toolkit with `-EvidencePath <folder>`. The file name does not matter.

How to tell it worked: the dashboard Evidence files page lists the file as `IMP_CopilotReadiness`, and the Endpoint and App Readiness domain shows a score. If the file shows "Not recognized", the header row lacks the columns the toolkit looks for (`Has Copilot license assigned` and `Uses eligible update channel`); export again from the Readiness tab.

Things Microsoft states about this report that affect how to read the result:

- It becomes available within 72 hours, and its data can be up to 72 hours behind.
- The Readiness section covers the past 28 days.
- The export contains users with any engagement in Teams meetings, Teams chat, Outlook email, or Office documents in the past 30 days. Users with no such activity are not in the file, so percentages are of active users, not of all users.
- The readiness report is listed for the public (commercial) cloud only; Microsoft's report table shows it as not available in GCC, GCC High, and DoD.
- "Uses eligible update channel" means the user's devices are on Current Channel or Monthly Enterprise Channel.

## Entra users export

Only needed for offline runs. With `-Collect Graph` the toolkit reads users and their licenses itself (dataset `Graph_Users`), and that is the reliable route.

The toolkit recognizes a users file by the columns `userPrincipalName` and `assignedLicenses`. Source for the points below: [Download a list of users](https://learn.microsoft.com/entra/identity/users/users-bulk-download).

- The standard **Download users** file has a fixed set of attributes that does not include licenses, so the toolkit shows it as "Not recognized". That is expected.
- The newer **Download users (Preview)** exports the columns shown in the All users list, and Microsoft lists **Assigned licenses** among the attributes that can be added. Add that column to the list view before downloading. Not confirmed: the exact header and value format of that column in the file. A file downloaded with the default columns was checked on 2026-12-04; it had no license column and was not recognized.
- A Graph export of users that includes `assignedLicenses` is recognized.

## Microsoft 365 Apps inventory: update channel per device

A second source for the update channel, for check EP-05. Use it where the Copilot readiness report is not available (for example GCC, GCC High, DoD) or to see devices, not users. Source: [Overview of inventory in the Microsoft 365 Apps admin center](https://learn.microsoft.com/en-us/microsoft-365-apps/admin-center/inventory).

1. Sign in to the [Microsoft 365 Apps admin center](https://config.office.com) with an admin account.
2. Go to **Inventory**. If it has never been used, select **Get started** to turn it on; Microsoft states provisioning usually takes up to 10 minutes, after which devices start to register.
3. Under **Devices**, select **Show all devices**.
4. Export the full list of devices from that view.
5. Put the file in the evidence folder and run the toolkit with `-EvidencePath <folder>`.

How to tell it worked: the dashboard Evidence files page lists the file as `IMP_AppsInventory`, and check EP-05 shows a result. The toolkit looks for the columns `Update channel` and `Last contact`, which are the names on Microsoft's Inventory page; the header row of a real export has not been confirmed. If the file shows "Not recognized", send the header row to the toolkit maintainer.

What Microsoft states that affects the result: the inventory covers Microsoft 365 Apps on Windows, version 2008 or later; it reports the channel from the installed build, so a device that was just switched still shows its previous channel; and the export contains the last signed-in user and email for each device, so handle it as personal data.

## Export tips

- Before exporting usage reports, confirm that reports show user names (Microsoft 365 admin center > Settings > Org settings > Reports) for the assessment window, or user-level joins are skipped.
- Export the Copilot usage report for 180 days and the readiness report on the same day where possible; the dashboard states the refresh date of each.
- Activity explorer exports are capped at 10,000 rows. Filter by date to export complete slices, or treat the export as a sample (the dashboard does).
- Keep the exports in the client's evidence location. Do not copy them into this repository.

## Adding a new export type

Add an entry to `config/import-rules.json` with a `Dataset` id, `Workstream`, `Format` (`csv`, `xlsx`, or `any`), the `Columns` (CSV) or `SheetHeader` (XLSX) that identify it, and the `Portal` path. Then add metrics for it in `src/Analyze.ps1`.
