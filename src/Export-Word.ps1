# Word report: a customer-facing .docx built from the same checks as the dashboard.
# No Word installation is needed. A .docx file is a ZIP package of XML parts (Open Packaging Conventions,
# WordprocessingML); this file writes those parts directly.
# What goes in the report is controlled by config/word-report.json (see docs/WORD-REPORT.md).
#
# Status colors (toolkit design, not a Microsoft rating):
#   green  = Pass          "Meets requirement"
#   yellow = Warn          "Partial"
#   red    = Fail          "Action needed"
#   grey   = NotAssessed   "Not assessed"   (data was not available; never shown as red)
#   grey   = Manual        "To verify"      (no API or export exists; a person has to check)
#   Info checks are listed without a dot.
# Every dot is followed by its words, so the report still reads in black and white.

$script:WordStatus = [ordered]@{
    Fail        = @{ Label = 'Action needed'; Color = 'C62828'; Order = 1 }
    Warn        = @{ Label = 'Partial'; Color = 'E0A100'; Order = 2 }
    NotAssessed = @{ Label = 'Not assessed'; Color = '8A8A8A'; Order = 3 }
    Manual      = @{ Label = 'To verify'; Color = '8A8A8A'; Order = 4 }
    Pass        = @{ Label = 'Meets requirement'; Color = '2E7D32'; Order = 5 }
    Info        = @{ Label = 'For information'; Color = ''; Order = 6 }
}

function ConvertTo-WordXml {
    param($Text)
    if ($null -eq $Text) { return '' }
    $t = [string]$Text
    # Remove characters that are not allowed in XML 1.0, then escape.
    $t = [regex]::Replace($t, '[^\u0009\u000A\u000D -퟿-�]', '')
    return [System.Security.SecurityElement]::Escape($t)
}

function New-WordRun {
    param([string]$Text, [switch]$Bold, [switch]$Italic, [string]$Color = '', [int]$Size = 0)
    $rpr = ''
    if ($Bold) { $rpr += '<w:b/>' }
    if ($Italic) { $rpr += '<w:i/>' }
    if ($Color) { $rpr += "<w:color w:val=`"$Color`"/>" }
    if ($Size -gt 0) { $rpr += "<w:sz w:val=`"$Size`"/><w:szCs w:val=`"$Size`"/>" }
    if ($rpr) { $rpr = "<w:rPr>$rpr</w:rPr>" }
    return "<w:r>$rpr<w:t xml:space=`"preserve`">$(ConvertTo-WordXml $Text)</w:t></w:r>"
}

function New-WordParagraph {
    # -Runs takes ready-made run XML; -Text is a shortcut for one plain run.
    param([string]$Text = '', [string]$Runs = '', [string]$Style = '', [switch]$Bullet, [switch]$KeepNext)
    $ppr = ''
    if ($Style) { $ppr += "<w:pStyle w:val=`"$Style`"/>" }
    if ($KeepNext) { $ppr += '<w:keepNext/>' }
    if ($Bullet) { $ppr += '<w:ind w:left="360" w:hanging="240"/>' }
    if ($ppr) { $ppr = "<w:pPr>$ppr</w:pPr>" }
    $body = if ($Runs) { $Runs } else { New-WordRun -Text $Text }
    if ($Bullet) { $body = (New-WordRun -Text ([string][char]0x2022 + ' ')) + $body }
    return "<w:p>$ppr$body</w:p>"
}

function New-WordStatusRuns {
    # A colored dot followed by the status words.
    param([string]$Status, [switch]$Bold)
    $s = $script:WordStatus[$Status]
    if (-not $s) { return (New-WordRun -Text $Status) }
    $dot = if ($s.Color) { New-WordRun -Text ([string][char]0x25CF + ' ') -Color $s.Color -Size 26 } else { '' }
    return $dot + (New-WordRun -Text $s.Label -Bold:$Bold)
}

function New-WordLink {
    # External hyperlink. Registers the relationship and returns the run XML.
    param([string]$Url, [string]$Text)
    $script:WordRelCount++
    $id = "rId$($script:WordRelCount + 100)"
    $script:WordRels.Add("<Relationship Id=`"$id`" Type=`"http://schemas.openxmlformats.org/officeDocument/2006/relationships/hyperlink`" Target=`"$(ConvertTo-WordXml $Url)`" TargetMode=`"External`"/>")
    return "<w:hyperlink r:id=`"$id`" w:history=`"1`"><w:r><w:rPr><w:rStyle w:val=`"Hyperlink`"/></w:rPr><w:t xml:space=`"preserve`">$(ConvertTo-WordXml $Text)</w:t></w:r></w:hyperlink>"
}

function Get-WordLinkText {
    param([string]$Url)
    $seg = ($Url -split '[?#]')[0].TrimEnd('/') -split '/' | Select-Object -Last 1
    if (-not $seg) { $seg = 'Microsoft Learn' }
    return "Microsoft Learn: $seg"
}

function New-WordCell {
    # -Content is paragraph XML (one or more <w:p>). Width is in twentieths of a point.
    param([string]$Content, [int]$Width, [string]$Fill = '')
    $shd = if ($Fill) { "<w:shd w:val=`"clear`" w:color=`"auto`" w:fill=`"$Fill`"/>" } else { '' }
    if (-not $Content) { $Content = '<w:p/>' }
    return "<w:tc><w:tcPr><w:tcW w:w=`"$Width`" w:type=`"dxa`"/>$shd</w:tcPr>$Content</w:tc>"
}

function New-WordTable {
    # -Header is an array of column titles; -Rows is an array of arrays of cell paragraph XML; -Widths in twentieths of a point.
    param([string[]]$Header, [object[]]$Rows, [int[]]$Widths)
    $grid = ($Widths | ForEach-Object { "<w:gridCol w:w=`"$_`"/>" }) -join ''
    $b = '<w:tblBorders><w:top w:val="single" w:sz="4" w:space="0" w:color="BFBFBF"/><w:left w:val="single" w:sz="4" w:space="0" w:color="BFBFBF"/><w:bottom w:val="single" w:sz="4" w:space="0" w:color="BFBFBF"/><w:right w:val="single" w:sz="4" w:space="0" w:color="BFBFBF"/><w:insideH w:val="single" w:sz="4" w:space="0" w:color="BFBFBF"/><w:insideV w:val="single" w:sz="4" w:space="0" w:color="BFBFBF"/></w:tblBorders>'
    $x = "<w:tbl><w:tblPr><w:tblW w:w=`"$(($Widths | Measure-Object -Sum).Sum)`" w:type=`"dxa`"/>$b<w:tblLayout w:type=`"fixed`"/><w:tblCellMar><w:top w:w=`"60`" w:type=`"dxa`"/><w:left w:w=`"100`" w:type=`"dxa`"/><w:bottom w:w=`"60`" w:type=`"dxa`"/><w:right w:w=`"100`" w:type=`"dxa`"/></w:tblCellMar></w:tblPr><w:tblGrid>$grid</w:tblGrid>"
    $cells = for ($i = 0; $i -lt $Header.Count; $i++) { New-WordCell -Content (New-WordParagraph -Runs (New-WordRun -Text $Header[$i] -Bold)) -Width $Widths[$i] -Fill 'E7E6E6' }
    $x += "<w:tr><w:trPr><w:cantSplit/><w:tblHeader/></w:trPr>$($cells -join '')</w:tr>"
    foreach ($r in $Rows) {
        $cells = for ($i = 0; $i -lt $Header.Count; $i++) { New-WordCell -Content ([string](@($r)[$i])) -Width $Widths[$i] }
        $x += "<w:tr><w:trPr><w:cantSplit/></w:trPr>$($cells -join '')</w:tr>"
    }
    # Word requires a paragraph after a table.
    return $x + '</w:tbl><w:p/>'
}

function Get-WordAreaStatus {
    # The status of a group of checks: red if anything needs action, else yellow, else green, else grey.
    param($Checks)
    if (@($Checks | Where-Object Status -eq 'Fail').Count) { return 'Fail' }
    if (@($Checks | Where-Object Status -eq 'Warn').Count) { return 'Warn' }
    if (@($Checks | Where-Object Status -eq 'Pass').Count) { return 'Pass' }
    if (@($Checks | Where-Object Status -eq 'NotAssessed').Count) { return 'NotAssessed' }
    if (@($Checks | Where-Object Status -eq 'Manual').Count) { return 'Manual' }
    return 'Info'
}

function Get-WordCountText {
    param($Checks)
    $parts = foreach ($k in 'Fail', 'Warn', 'Pass', 'NotAssessed', 'Manual') {
        $n = @($Checks | Where-Object Status -eq $k).Count
        if ($n) { "{0} {1}" -f $n, $script:WordStatus[$k].Label.ToLowerInvariant() }
    }
    if (-not $parts) { return 'Informational only' }
    return ($parts -join '; ')
}

function Get-WordFindingText {
    param($Check)
    if ($Check.Status -eq 'NotAssessed') {
        $need = if ($Check.DataNeeded) { " Data needed: $($Check.DataNeeded)." } else { '' }
        return "Not assessed. The data for this item was not available in this assessment.$need"
    }
    return [string]$Check.Finding
}

function New-WordRecommendationCell {
    param($Check, [bool]$WithLinks)
    if ($Check.Status -eq 'Pass') { return (New-WordParagraph -Text 'None.') }
    $x = New-WordParagraph -Text ([string]$Check.Recommendation)
    if ($WithLinks) {
        foreach ($u in @(([string]$Check.Learn) -split ' ' | Where-Object { $_ -match '^https://' })) { $x += New-WordParagraph -Runs (New-WordLink -Url $u -Text (Get-WordLinkText $u)) }
    }
    return $x
}

function Get-WordImageSize {
    # Pixel width and height of a PNG or JPEG, read from the file header (no System.Drawing, so it works on any platform).
    param([byte[]]$Bytes)
    if ($Bytes.Length -gt 24 -and $Bytes[0] -eq 0x89 -and $Bytes[1] -eq 0x50) {
        $w = ([int]$Bytes[16] -shl 24) -bor ([int]$Bytes[17] -shl 16) -bor ([int]$Bytes[18] -shl 8) -bor [int]$Bytes[19]
        $h = ([int]$Bytes[20] -shl 24) -bor ([int]$Bytes[21] -shl 16) -bor ([int]$Bytes[22] -shl 8) -bor [int]$Bytes[23]
        return @($w, $h)
    }
    if ($Bytes.Length -gt 4 -and $Bytes[0] -eq 0xFF -and $Bytes[1] -eq 0xD8) {
        $i = 2
        while ($i + 9 -lt $Bytes.Length) {
            if ($Bytes[$i] -ne 0xFF) { $i++; continue }
            $m = $Bytes[$i + 1]
            if ($m -ge 0xC0 -and $m -le 0xCF -and $m -ne 0xC4 -and $m -ne 0xC8 -and $m -ne 0xCC) {
                $h = ([int]$Bytes[$i + 5] -shl 8) -bor [int]$Bytes[$i + 6]; $w = ([int]$Bytes[$i + 7] -shl 8) -bor [int]$Bytes[$i + 8]
                return @($w, $h)
            }
            $len = ([int]$Bytes[$i + 2] -shl 8) -bor [int]$Bytes[$i + 3]
            if ($len -lt 2) { break }
            $i += 2 + $len
        }
    }
    return @(0, 0)
}

function New-WordImageParagraph {
    # Inline picture. Sizes are in EMU (914,400 per inch).
    param([string]$RelId, [long]$Cx, [long]$Cy)
    $a = 'http://schemas.openxmlformats.org/drawingml/2006/main'
    return "<w:p><w:r><w:drawing><wp:inline distT=`"0`" distB=`"0`" distL=`"0`" distR=`"0`"><wp:extent cx=`"$Cx`" cy=`"$Cy`"/><wp:docPr id=`"1`" name=`"Cover image`" descr=`"Cover image`"/><wp:cNvGraphicFramePr><a:graphicFrameLocks xmlns:a=`"$a`" noChangeAspect=`"1`"/></wp:cNvGraphicFramePr><a:graphic xmlns:a=`"$a`"><a:graphicData uri=`"http://schemas.openxmlformats.org/drawingml/2006/picture`"><pic:pic xmlns:pic=`"http://schemas.openxmlformats.org/drawingml/2006/picture`"><pic:nvPicPr><pic:cNvPr id=`"1`" name=`"cover`"/><pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed=`"$RelId`"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill><pic:spPr><a:xfrm><a:off x=`"0`" y=`"0`"/><a:ext cx=`"$Cx`" cy=`"$Cy`"/></a:xfrm><a:prstGeom prst=`"rect`"><a:avLst/></a:prstGeom></pic:spPr></pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>"
}

function Get-WordReportConfig {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { throw "Word report settings file not found: $Path" }
    return (Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json)
}

function Test-WordSection {
    param($Config, [string]$Name)
    $v = Get-Prop $Config "Sections.$Name"
    if ($null -eq $v) { return $true }
    return [bool]$v
}

function Export-WordReport {
    param($Scores, [string]$ToolkitVersion, [string]$Mode, [string]$ConfigPath, [string]$PreparedBy = '', [string[]]$ExcludeDomains = @(), [string]$Root = '')
    $cfg = Get-WordReportConfig -Path $ConfigPath
    $script:WordRels = [System.Collections.Generic.List[string]]::new(); $script:WordRelCount = 0
    # Branding (settings file, section "Branding"): company name, cover image, accent color.
    if (-not $PreparedBy) { $PreparedBy = [string](Get-Prop $cfg 'Branding.CompanyName') }
    if (-not $PreparedBy) { $PreparedBy = [string](Get-Prop $cfg 'PreparedBy') }
    $accent = [string](Get-Prop $cfg 'Branding.AccentColor'); if ($accent -notmatch '^[0-9A-Fa-f]{6}$') { $accent = '1F3864' }
    $imgBytes = $null; $imgExt = ''
    $imgPath = [string](Get-Prop $cfg 'Branding.CoverImage')
    if ($imgPath) {
        if (-not [System.IO.Path]::IsPathRooted($imgPath)) { $imgPath = Join-Path $(if ($Root) { $Root } else { Split-Path -Parent (Split-Path -Parent $ConfigPath) }) $imgPath }
        $e = [System.IO.Path]::GetExtension($imgPath).TrimStart('.').ToLowerInvariant()
        if ((Test-Path -LiteralPath $imgPath) -and $e -in @('png', 'jpg', 'jpeg')) { $imgBytes = [System.IO.File]::ReadAllBytes($imgPath); $imgExt = $(if ($e -eq 'png') { 'png' } else { 'jpeg' }) }
        else { Write-Log "Word report: cover image not used (file not found, or not PNG or JPEG): $imgPath" 'Warn' }
    }
    $customer = if ($script:Ctx.CustomerName) { $script:Ctx.CustomerName } else { 'the customer' }
    $runDate = $script:Ctx.StartedUtc.ToString('yyyy-MM-dd')
    $showInfo = $true; $si = Get-Prop $cfg 'ShowInformational'; if ($null -ne $si) { $showInfo = [bool]$si }
    $withLinks = $true; $wl = Get-Prop $cfg 'ShowMicrosoftLinks'; if ($null -ne $wl) { $withLinks = [bool]$wl }
    $all = @($script:Ctx.Checks)
    $knownDomains = @($script:Domains.Keys)

    # Areas: customer-facing groups of the toolkit's domains, in the order given in the settings file.
    $areas = [System.Collections.Generic.List[object]]::new(); $used = @()
    foreach ($a in @(Get-Prop $cfg 'Areas')) {
        $inc = Get-Prop $a 'Include'; if ($null -ne $inc -and -not [bool]$inc) { $used += @($a.Domains); continue }
        $doms = @($a.Domains | Where-Object { $_ -in $knownDomains -and $_ -notin $ExcludeDomains })
        $used += @($a.Domains)
        if (-not $doms.Count) { continue }
        $areas.Add([pscustomobject]@{ Title = [string]$a.Title; Intro = [string](Get-Prop $a 'Intro'); Domains = $doms; Checks = @($all | Where-Object { $_.Domain -in $doms }) })
    }
    # Any domain the settings file does not mention is still reported, so a new domain is never silently dropped.
    $rest = @($knownDomains | Where-Object { $_ -notin $used -and $_ -notin $ExcludeDomains })
    if ($rest.Count) { $areas.Add([pscustomobject]@{ Title = 'Other areas'; Intro = ''; Domains = $rest; Checks = @($all | Where-Object { $_.Domain -in $rest }) }) }
    $inScope = @($areas | ForEach-Object { $_.Checks })

    $x = [System.Text.StringBuilder]::new()
    # ---- Title and cover
    $cover = Test-WordSection $cfg 'CoverPage'
    if ($cover -and $imgBytes) {
        $sz = Get-WordImageSize -Bytes $imgBytes
        $inches = 6.5; $wi = Get-Prop $cfg 'Branding.CoverImageWidthInches'; if ($wi -and [double]$wi -gt 0 -and [double]$wi -le 6.5) { $inches = [double]$wi }
        $cx = [long]($inches * 914400); $cy = if ($sz[0] -gt 0) { [long]($cx * $sz[1] / $sz[0]) } else { [long]($cx * 0.4) }
        [void]$x.Append((New-WordImageParagraph -RelId 'rIdCover' -Cx $cx -Cy $cy))
    }
    else { $imgBytes = $null }
    [void]$x.Append((New-WordParagraph -Text 'Microsoft 365 Copilot Readiness Assessment' -Style 'Title'))
    $by = if ($PreparedBy) { "Prepared by $PreparedBy for $customer" } else { "Prepared for $customer" }
    [void]$x.Append((New-WordParagraph -Text $by -Style 'Subtitle'))
    [void]$x.Append((New-WordParagraph -Text "Assessment date: $runDate"))
    if ($cover) { [void]$x.Append('<w:p><w:r><w:br w:type="page"/></w:r></w:p>') }

    # ---- Introduction
    if (Test-WordSection $cfg 'Introduction') {
        [void]$x.Append((New-WordParagraph -Text 'Introduction' -Style 'Heading1'))
        [void]$x.Append((New-WordParagraph -Text "This document presents the results of the Microsoft 365 Copilot readiness assessment carried out for $customer on $runDate. Its purpose is to show what is already in place, what needs attention before Copilot is rolled out, and what could not be checked."))
        [void]$x.Append((New-WordParagraph -Text 'The assessment reads settings and reports from the Microsoft 365 tenant without changing anything, and compares them with a set of checks. Each check refers to the Microsoft guidance it is based on. The pass marks used are assessment conventions, not Microsoft ratings, and a result here is not a Microsoft certification.'))
        [void]$x.Append((New-WordParagraph -Text 'The assessment covers the following areas:'))
        foreach ($a in $areas) { [void]$x.Append((New-WordParagraph -Text $a.Title -Bullet)) }
    }

    # ---- How to read
    if (Test-WordSection $cfg 'HowToRead') {
        [void]$x.Append((New-WordParagraph -Text 'How to read this report' -Style 'Heading1'))
        [void]$x.Append((New-WordParagraph -Text 'Every item carries a colored dot and a status in words:'))
        $legend = [ordered]@{
            Pass        = 'The item meets the requirement that was checked. No action is needed.'
            Warn        = 'The item is partly in place, or a decision is needed. Plan to address it.'
            Fail        = 'The item is not configured, or nothing close to it is in place. Address it before rolling out Copilot.'
            NotAssessed = 'The data was not available, so the item could not be checked. This is not a failure. The recommendation explains what Microsoft advises for this item and what is needed to check it.'
            Manual      = 'No report or interface exists for this item. Someone has to confirm it in the admin portal named in the item.'
        }
        foreach ($k in $legend.Keys) { [void]$x.Append((New-WordParagraph -Runs ((New-WordStatusRuns -Status $k -Bold) + (New-WordRun -Text (': ' + $legend[$k]))))) }
        [void]$x.Append((New-WordParagraph -Text 'Items marked "For information" report context such as counts and are not rated. Within each section, items that need action are listed first.'))
    }

    # ---- Summary
    if (Test-WordSection $cfg 'Summary') {
        [void]$x.Append((New-WordParagraph -Text 'Summary' -Style 'Heading1'))
        $n = @{}; foreach ($k in $script:WordStatus.Keys) { $n[$k] = @($inScope | Where-Object Status -eq $k).Count }
        [void]$x.Append((New-WordParagraph -Text ("Of {0} items reviewed: {1} need action, {2} are partly in place, {3} meet the requirement, {4} could not be assessed, and {5} are to be verified by hand." -f ($inScope.Count - $n.Info), $n.Fail, $n.Warn, $n.Pass, $n.NotAssessed, $n.Manual)))
        $rows = [System.Collections.Generic.List[object]]::new()
        foreach ($a in $areas) { $rows.Add(@((New-WordParagraph -Text $a.Title), (New-WordParagraph -Runs (New-WordStatusRuns -Status (Get-WordAreaStatus $a.Checks))), (New-WordParagraph -Text (Get-WordCountText $a.Checks)))) }
        [void]$x.Append((New-WordTable -Header 'Area', 'Status', 'Items' -Rows $rows.ToArray() -Widths 3600, 2300, 3460))
        [void]$x.Append((New-WordParagraph -Text 'An area is red when at least one item needs action, yellow when at least one item is partly in place, green when the items that could be checked meet the requirement, and grey when nothing in it could be checked.' -Style 'Note'))
    }

    # ---- Areas
    if (Test-WordSection $cfg 'Areas') {
        foreach ($a in $areas) {
            [void]$x.Append((New-WordParagraph -Text $a.Title -Style 'Heading1'))
            [void]$x.Append((New-WordParagraph -Runs ((New-WordRun -Text 'Overall: ' -Bold) + (New-WordStatusRuns -Status (Get-WordAreaStatus $a.Checks)) + (New-WordRun -Text ('  (' + (Get-WordCountText $a.Checks) + ')')))))
            if ($a.Intro) { [void]$x.Append((New-WordParagraph -Text $a.Intro)) }
            foreach ($d in $a.Domains) {
                $cs = @($a.Checks | Where-Object { $_.Domain -eq $d })
                if (-not $showInfo) { $cs = @($cs | Where-Object { $_.Status -ne 'Info' }) }
                if (-not $cs.Count) { continue }
                if ($a.Domains.Count -gt 1) { [void]$x.Append((New-WordParagraph -Text $script:Domains[$d].Name -Style 'Heading2')) }
                $cs = @($cs | Sort-Object @{ Expression = { $script:WordStatus[$_.Status].Order } }, Id)
                $rows = [System.Collections.Generic.List[object]]::new()
                foreach ($c in $cs) { $rows.Add(@((New-WordParagraph -Text $c.Title), (New-WordParagraph -Runs (New-WordStatusRuns -Status $c.Status)), (New-WordParagraph -Text (Get-WordFindingText $c)), (New-WordRecommendationCell -Check $c -WithLinks $withLinks))) }
                [void]$x.Append((New-WordTable -Header 'Aspect', 'Status', 'Findings', 'Recommendations' -Rows $rows.ToArray() -Widths 2100, 1500, 2780, 2980))
            }
        }
    }

    # ---- Action plan
    if (Test-WordSection $cfg 'ActionPlan') {
        [void]$x.Append((New-WordParagraph -Text 'Action plan' -Style 'Heading1'))
        $riskOrder = @{ Critical = 1; High = 2; Medium = 3; Low = 4 }
        $todo = @($inScope | Where-Object { $_.Status -in @('Fail', 'Warn') } | Sort-Object @{ Expression = { $script:WordStatus[$_.Status].Order } }, @{ Expression = { $riskOrder[[string]$_.Risk] } }, Id)
        if ($todo.Count) {
            [void]$x.Append((New-WordParagraph -Text 'The items below need action or are partly in place, most important first.'))
            $rows = [System.Collections.Generic.List[object]]::new()
            foreach ($c in $todo) { $rows.Add(@((New-WordParagraph -Runs (New-WordStatusRuns -Status $c.Status)), (New-WordParagraph -Text ([string]$c.Risk)), (New-WordParagraph -Text $c.Title), (New-WordParagraph -Text ([string]$c.Recommendation)))) }
            [void]$x.Append((New-WordTable -Header 'Status', 'Priority', 'Item', 'Recommended action' -Rows $rows.ToArray() -Widths 1500, 1000, 2760, 4100))
        }
        else { [void]$x.Append((New-WordParagraph -Text 'No item that could be checked needs action.')) }
        $open = @($inScope | Where-Object { $_.Status -in @('NotAssessed', 'Manual') })
        if ($open.Count) { [void]$x.Append((New-WordParagraph -Text ("{0} items could not be assessed or must be verified by hand. They are listed in each section with what is needed to complete them. Completing them is recommended before the results are treated as final." -f $open.Count))) }
    }

    # ---- Conclusion
    if (Test-WordSection $cfg 'Conclusion') {
        [void]$x.Append((New-WordParagraph -Text 'Conclusion and next steps' -Style 'Heading1'))
        [void]$x.Append((New-WordParagraph -Text "This document has presented the results of the Microsoft 365 Copilot readiness assessment for $customer. The next steps are to review the findings together, agree owners and dates for the items in the action plan, complete the items that could not be assessed, and repeat the assessment after changes are made."))
    }

    # ---- Appendix A: what was collected
    if (Test-WordSection $cfg 'AppendixCollection') {
        [void]$x.Append((New-WordParagraph -Text 'Appendix A: data used in this assessment' -Style 'Heading1'))
        [void]$x.Append((New-WordParagraph -Text "Mode: $Mode. Toolkit version: $ToolkitVersion."))
        $rows = [System.Collections.Generic.List[object]]::new()
        foreach ($s in @($script:Ctx.Status)) { $rows.Add(@((New-WordParagraph -Text ([string]$s.Dataset)), (New-WordParagraph -Text ([string]$s.Status)), (New-WordParagraph -Text ([string]$s.Rows)), (New-WordParagraph -Text ([string]$s.Source)))) }
        if ($rows.Count) { [void]$x.Append((New-WordTable -Header 'Dataset', 'Status', 'Rows', 'Source' -Rows $rows.ToArray() -Widths 2900, 1400, 900, 4160)) }
    }

    # ---- Appendix B: check reference
    if (Test-WordSection $cfg 'AppendixChecks') {
        [void]$x.Append((New-WordParagraph -Text 'Appendix B: check reference' -Style 'Heading1'))
        [void]$x.Append((New-WordParagraph -Text 'Each item in this report, with its identifier, the rule applied, and the Microsoft guidance it refers to.'))
        $rows = [System.Collections.Generic.List[object]]::new()
        foreach ($c in @($inScope | Sort-Object Domain, Id)) {
            $links = ''
            foreach ($u in @(([string]$c.Learn) -split ' ' | Where-Object { $_ -match '^https://' })) { $links += New-WordParagraph -Runs (New-WordLink -Url $u -Text (Get-WordLinkText $u)) }
            $rows.Add(@((New-WordParagraph -Text $c.Id), (New-WordParagraph -Text $c.Title), (New-WordParagraph -Text ([string]$c.Threshold)), $links))
        }
        [void]$x.Append((New-WordTable -Header 'ID', 'Item', 'Rule', 'Microsoft guidance' -Rows $rows.ToArray() -Widths 900, 2900, 2760, 2800))
    }

    $ns = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing"'
    $document = "<?xml version=`"1.0`" encoding=`"UTF-8`" standalone=`"yes`"?><w:document $ns><w:body>$($x.ToString())<w:sectPr><w:pgSz w:w=`"12240`" w:h=`"15840`"/><w:pgMar w:top=`"1440`" w:right=`"1440`" w:bottom=`"1440`" w:left=`"1440`" w:header=`"720`" w:footer=`"720`" w:gutter=`"0`"/></w:sectPr></w:body></w:document>"
    $coverRel = ''
    if ($imgBytes) { $coverRel = '<Relationship Id="rIdCover" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/cover.' + $imgExt + '"/>' }
    $docRels = "<?xml version=`"1.0`" encoding=`"UTF-8`" standalone=`"yes`"?><Relationships xmlns=`"http://schemas.openxmlformats.org/package/2006/relationships`"><Relationship Id=`"rId1`" Type=`"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles`" Target=`"styles.xml`"/>$coverRel$($script:WordRels -join '')</Relationships>"
    $contentTypes = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Default Extension="png" ContentType="image/png"/><Default Extension="jpeg" ContentType="image/jpeg"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/><Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/></Types>'
    $rootRels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>'
    $styles = (Get-WordStylesXml) -replace '1F3864', $accent.ToUpperInvariant()

    $safe = if ($script:Ctx.CustomerName) { ($script:Ctx.CustomerName -replace '[^A-Za-z0-9\-_ ]', '').Trim() -replace '\s+', '-' } else { 'Assessment' }
    $path = Join-Path $script:Ctx.OutDir "CopilotReadiness-$safe.docx"
    if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force }
    Add-Type -AssemblyName System.IO.Compression -ErrorAction SilentlyContinue
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
    $fs = [System.IO.File]::Open($path, [System.IO.FileMode]::CreateNew)
    try {
        $zip = [System.IO.Compression.ZipArchive]::new($fs, [System.IO.Compression.ZipArchiveMode]::Create)
        try {
            $utf8 = [System.Text.UTF8Encoding]::new($false)
            $parts = [ordered]@{ '[Content_Types].xml' = $utf8.GetBytes($contentTypes); '_rels/.rels' = $utf8.GetBytes($rootRels); 'word/document.xml' = $utf8.GetBytes($document); 'word/styles.xml' = $utf8.GetBytes($styles); 'word/_rels/document.xml.rels' = $utf8.GetBytes($docRels) }
            if ($imgBytes) { $parts["word/media/cover.$imgExt"] = $imgBytes }
            foreach ($name in $parts.Keys) {
                $entry = $zip.CreateEntry($name)
                $stream = $entry.Open()
                try { $bytes = [byte[]]$parts[$name]; $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
            }
        }
        finally { $zip.Dispose() }
    }
    finally { $fs.Dispose() }
    return $path
}

function Get-WordStylesXml {
    return @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
<w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri" w:eastAsia="Calibri"/><w:sz w:val="21"/><w:szCs w:val="21"/><w:lang w:val="en-US"/></w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:spacing w:after="120" w:line="264" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults>
<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/></w:style>
<w:style w:type="character" w:default="1" w:styleId="DefaultParagraphFont"><w:name w:val="Default Paragraph Font"/><w:uiPriority w:val="1"/><w:semiHidden/></w:style>
<w:style w:type="paragraph" w:styleId="Title"><w:name w:val="Title"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/><w:pPr><w:spacing w:after="60"/></w:pPr><w:rPr><w:sz w:val="52"/><w:szCs w:val="52"/><w:color w:val="1F3864"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Subtitle"><w:name w:val="Subtitle"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/><w:rPr><w:sz w:val="28"/><w:szCs w:val="28"/><w:color w:val="595959"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/><w:pPr><w:keepNext/><w:spacing w:before="360" w:after="120"/><w:outlineLvl w:val="0"/></w:pPr><w:rPr><w:sz w:val="34"/><w:szCs w:val="34"/><w:color w:val="1F3864"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading2"><w:name w:val="heading 2"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/><w:pPr><w:keepNext/><w:spacing w:before="240" w:after="80"/><w:outlineLvl w:val="1"/></w:pPr><w:rPr><w:b/><w:sz w:val="26"/><w:szCs w:val="26"/><w:color w:val="2F5496"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Note"><w:name w:val="Note"/><w:basedOn w:val="Normal"/><w:qFormat/><w:rPr><w:i/><w:sz w:val="18"/><w:szCs w:val="18"/><w:color w:val="595959"/></w:rPr></w:style>
<w:style w:type="character" w:styleId="Hyperlink"><w:name w:val="Hyperlink"/><w:basedOn w:val="DefaultParagraphFont"/><w:uiPriority w:val="99"/><w:unhideWhenUsed/><w:rPr><w:color w:val="0563C1"/><w:u w:val="single"/></w:rPr></w:style>
</w:styles>
'@
}
