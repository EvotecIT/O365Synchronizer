function Sync-O365PersonalContactPhoto {
    <#
    .SYNOPSIS
    Copies a directory user's picture to an already matched personal contact.

    .DESCRIPTION
    Reports an independent action so an upload failure can be retried by running
    sync again without recreating the personal contact.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [string] $UserId,
        [pscustomobject] $Source,
        [string] $ContactId,
        [string] $FolderId,
        [hashtable] $PhotoCache,
        [switch] $NewContact
    )

    $Action = [pscustomobject] @{
        UserId      = $UserId
        Action      = 'Photo'
        Status      = 'Not required'
        DisplayName = $Source.DisplayName
        Mail        = $Source.Mail
        Skip        = ''
        Update      = ''
        Details     = ''
        Error       = ''
    }
    try {
        $SourceId = [string] $Source.Id
        if (-not $PhotoCache.ContainsKey($SourceId)) {
            $SourceUri = '/v1.0/users/{0}/photos/240x240/$value' -f [Uri]::EscapeDataString($SourceId)
            try {
                $PhotoCache[$SourceId] = @{
                    Content = Get-O365ContactPhotoContent -Uri $SourceUri
                    Error   = ''
                }
            } catch {
                $PhotoCache[$SourceId] = @{ Content = $null; Error = $_.Exception.Message }
            }
        }
        $Photo = $PhotoCache[$SourceId]
        if ($Photo.Error) {
            throw "Could not read the source profile photo. $($Photo.Error)"
        }
        [byte[]] $Content = $Photo.Content
        if (-not $Content) {
            $Action.Details = 'No source photo'
            return $Action
        }
        if ($Content.Length -gt 4MB -or $Content.Length -lt 3 -or
            $Content[0] -ne 255 -or $Content[1] -ne 216 -or $Content[2] -ne 255) {
            throw 'Microsoft Graph requires a JPEG photo no larger than 4 MB.'
        }

        if (-not $ContactId) {
            if (-not $WhatIfPreference -or -not $NewContact) {
                throw 'Microsoft Graph did not return the managed contact ID.'
            }
        } else {
            $MailboxUri = '/v1.0/users/{0}' -f [Uri]::EscapeDataString($UserId)
            if ($FolderId) {
                $MailboxUri += '/contactFolders/{0}' -f [Uri]::EscapeDataString($FolderId)
            }
            $PhotoUri = '{0}/contacts/{1}/photo/$value' -f $MailboxUri, [Uri]::EscapeDataString($ContactId)
            if (-not $NewContact) {
                [byte[]] $Current = Get-O365ContactPhotoContent -Uri $PhotoUri
                if ([System.Collections.StructuralComparisons]::StructuralEqualityComparer.Equals($Content, $Current)) {
                    $Action.Details = 'Photo is unchanged'
                    return $Action
                }
            }
        }

        $Action.Update = 'Photo'
        if ($PSCmdlet.ShouldProcess("$UserId / $($Source.DisplayName)", 'Set personal contact photo')) {
            $Response = Invoke-MgGraphRequest -Method PUT -Uri $PhotoUri -Body $Content -ContentType 'image/jpeg' -OutputType HttpResponseMessage -Debug:$false -ErrorAction Stop
            if ($Response -is [System.Net.Http.HttpResponseMessage]) {
                $Response.Dispose()
            }
            $Action.Status = 'OK'
        } elseif ($WhatIfPreference) {
            $Action.Status = 'OK (WhatIf)'
        } else {
            $Action.Status = 'Skipped'
        }
    } catch {
        $Action.Status = 'Failed'
        $Action.Error = $_.Exception.Message
        Write-O365Log -Text '[!] ', 'Could not synchronize the personal contact photo for ', $Source.DisplayName, '. ', $Action.Error -Color Red, White, Yellow, White, Red
    }
    $Action
}
