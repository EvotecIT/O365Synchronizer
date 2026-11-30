Describe 'Managed personal contact photos' {
    InModuleScope O365Synchronizer {
        BeforeEach {
            $script:SourceId = '2361c98c-2a2c-423d-a2b3-c23825848606'
            $script:SourcePhoto = [byte[]] @(255, 216, 255, 1)
            $script:Existing = [ordered] @{}
            $script:PhotoStatus = [System.Net.HttpStatusCode]::OK
            $script:DestinationPhoto = $null
            $script:UploadFails = $false
            $script:FolderExists = $true
            Mock Get-O365ExistingMembers {
                @{
                    $script:SourceId = [pscustomobject] @{
                        Id = $script:SourceId
                        Type = 'Member'
                        DisplayName = 'Directory User'
                        Mail = 'source@contoso.com'
                    }
                }
            }
            Mock Get-MgUserContactFolder {
                if ($script:FolderExists) {
                    [pscustomobject] @{ Id = 'Folder/Id' }
                }
            }
            Mock New-MgUserContactFolder { throw 'The preview must not create a folder' }
            Mock Get-O365ExistingUserContacts { $script:Existing }
            Mock New-MgUserContactFolderContact { [pscustomobject] @{ Id = 'Contact+Id' } }
            Mock Invoke-MgGraphRequest {
                if ($Method -eq 'Put') {
                    if ($script:UploadFails) {
                        throw 'Service unavailable'
                    }
                    return
                }
                if ($Uri -like '*/photos/240x240/*') {
                    $Response = [System.Net.Http.HttpResponseMessage]::new($script:PhotoStatus)
                    $Response.Content = [System.Net.Http.ByteArrayContent]::new($script:SourcePhoto)
                    return $Response
                }
                if ($null -eq $script:DestinationPhoto) {
                    return [System.Net.Http.HttpResponseMessage]::new([System.Net.HttpStatusCode]::NotFound)
                }
                $Response = [System.Net.Http.HttpResponseMessage]::new([System.Net.HttpStatusCode]::OK)
                $Response.Content = [System.Net.Http.ByteArrayContent]::new($script:DestinationPhoto)
                $Response
            }
        }

        It 'uses the returned contact id in the correct folder and retries a photo failure on the existing card' {
            $script:UploadFails = $true
            $First = Sync-O365PersonalContact -UserId 'owner@contoso.com' -FolderName 'Work' -SyncField DisplayName -SyncPhotos -PassThru
            ($First | Where-Object Action -eq 'New').Status | Should -Be 'OK'
            ($First | Where-Object Action -eq 'Photo').Status | Should -Be 'Failed'

            $script:Existing[$script:SourceId] = [pscustomobject] @{
                Id = 'Contact+Id'
                FileAs = $script:SourceId
                DisplayName = 'Directory User'
                Nickname = 'Directory User'
            }
            $script:UploadFails = $false
            $Retry = Sync-O365PersonalContact -UserId 'owner@contoso.com' -FolderName 'Work' -SyncField DisplayName -SyncPhotos -PassThru
            ($Retry | Where-Object Action -eq 'Photo').Status | Should -Be 'OK'
            Should -Invoke New-MgUserContactFolderContact -Exactly -Times 1
            Should -Invoke Invoke-MgGraphRequest -Exactly -Times 2 -ParameterFilter {
                $Method -eq 'Put' -and
                $Uri -eq '/v1.0/users/owner%40contoso.com/contactFolders/Folder%2FId/contacts/Contact%2BId/photo/$value' -and
                $ContentType -eq 'image/jpeg' -and
                [System.Collections.StructuralComparisons]::StructuralEqualityComparer.Equals($Body, $script:SourcePhoto)
            }
        }

        It 'fetches a source photo once for multiple mailboxes and avoids writing matching photos' {
            $script:Existing[$script:SourceId] = [pscustomobject] @{
                Id = 'ExistingId'
                FileAs = $script:SourceId
                DisplayName = 'Directory User'
                Nickname = 'Directory User'
            }
            $script:DestinationPhoto = $script:SourcePhoto.Clone()
            $Actions = Sync-O365PersonalContact -UserId 'first@contoso.com','second@contoso.com' -SyncField DisplayName -SyncPhotos -PassThru
            @($Actions | Where-Object { $_.Action -eq 'Photo' -and $_.Details -eq 'Photo is unchanged' }).Count | Should -Be 2
            Should -Invoke Invoke-MgGraphRequest -Exactly -Times 1 -ParameterFilter { $Uri -like '*/photos/240x240/*' }
            Should -Invoke Invoke-MgGraphRequest -Exactly -Times 0 -ParameterFilter { $Method -eq 'Put' }
        }

        It 'preserves the target photo on a source 404 and reports permission failures' {
            $script:Existing[$script:SourceId] = [pscustomobject] @{
                Id = 'ExistingId'
                FileAs = $script:SourceId
                DisplayName = 'Directory User'
                Nickname = 'Directory User'
            }
            $script:PhotoStatus = [System.Net.HttpStatusCode]::NotFound
            $Actions = Sync-O365PersonalContact -UserId 'owner@contoso.com' -SyncField DisplayName -SyncPhotos -PassThru
            ($Actions | Where-Object Action -eq 'Photo').Details | Should -Be 'No source photo'

            $script:PhotoStatus = [System.Net.HttpStatusCode]::Forbidden
            $Actions = Sync-O365PersonalContact -UserId 'owner@contoso.com' -SyncField DisplayName -SyncPhotos -PassThru
            ($Actions | Where-Object Action -eq 'Photo').Status | Should -Be 'Failed'
            Should -Invoke Invoke-MgGraphRequest -Exactly -Times 0 -ParameterFilter { $Uri -like '*/contacts/*' }
        }

        It 'previews a missing photo without an upload and never requests photos by default' {
            $script:Existing[$script:SourceId] = [pscustomobject] @{
                Id = 'ExistingId'
                FileAs = $script:SourceId
                DisplayName = 'Directory User'
                Nickname = 'Directory User'
            }
            $Actions = Sync-O365PersonalContact -UserId 'owner@contoso.com' -SyncField DisplayName -PassThru
            @($Actions | Where-Object Action -eq 'Photo').Count | Should -Be 0
            Should -Invoke Invoke-MgGraphRequest -Exactly -Times 0

            $Actions = Sync-O365PersonalContact -UserId 'owner@contoso.com' -SyncField DisplayName -SyncPhotos -WhatIf -PassThru
            ($Actions | Where-Object Action -eq 'Photo').Status | Should -Be 'OK (WhatIf)'
            Should -Invoke Invoke-MgGraphRequest -Exactly -Times 0 -ParameterFilter { $Method -eq 'Put' }
        }

        It 'previews a photo in a new named folder without writing or using the default folder' {
            $script:FolderExists = $false
            $Actions = Sync-O365PersonalContact -UserId 'owner@contoso.com' -FolderName 'Work' -SyncField DisplayName -SyncPhotos -WhatIf -PassThru
            ($Actions | Where-Object Action -eq 'New').Status | Should -Be 'OK (WhatIf)'
            ($Actions | Where-Object Action -eq 'Photo').Status | Should -Be 'OK (WhatIf)'
            Should -Invoke New-MgUserContactFolder -Exactly -Times 0
            Should -Invoke Get-O365ExistingUserContacts -Exactly -Times 0
            Should -Invoke Invoke-MgGraphRequest -Exactly -Times 0 -ParameterFilter { $Method -eq 'Put' }
        }

        It 'still uploads to a matched contact after an ordinary field update fails' {
            $script:Existing[$script:SourceId] = [pscustomobject] @{ Id = 'ExistingId'; FileAs = $script:SourceId }
            Mock Set-O365InternalContact { [pscustomobject] @{ Action = 'Update'; Status = 'Failed' } }
            $Actions = Sync-O365PersonalContact -UserId 'owner@contoso.com' -SyncField DisplayName -SyncPhotos -PassThru
            ($Actions | Where-Object Action -eq 'Update').Status | Should -Be 'Failed'
            ($Actions | Where-Object Action -eq 'Photo').Status | Should -Be 'OK'
            Should -Invoke Invoke-MgGraphRequest -Exactly -Times 1 -ParameterFilter {
                $Method -eq 'Put' -and $Uri -eq '/v1.0/users/owner%40contoso.com/contacts/ExistingId/photo/$value'
            }
        }
    }
}
