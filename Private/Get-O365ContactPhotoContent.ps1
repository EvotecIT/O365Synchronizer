function Get-O365ContactPhotoContent {
    <#
    .SYNOPSIS
    Reads a Graph photo as bytes and returns no value for an absent photo.
    #>
    [CmdletBinding()]
    param([string] $Uri)

    $Response = Invoke-MgGraphRequest -Method GET -Uri $Uri -OutputType HttpResponseMessage -SkipHttpErrorCheck -Debug:$false -ErrorAction Stop
    try {
        if ($Response.StatusCode -eq [System.Net.HttpStatusCode]::NotFound) {
            return
        }
        $null = $Response.EnsureSuccessStatusCode()
        $Content = $Response.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult()
        return ,$Content
    } finally {
        $Response.Dispose()
    }
}
