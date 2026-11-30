function Sync-InternalO365PersonalContact {
    <#
    .SYNOPSIS
    Synchronizes personal contacts for a single mailbox.

    .DESCRIPTION
    Creates, updates, and removes personal contacts based on the
    provided GAL users/contacts and existing mailbox contacts.

    .PARAMETER UserId
    User mailbox identifier to synchronize.

    .PARAMETER MemberTypes
    Member types included in synchronization (Member/Guest/Contact).

    .PARAMETER RequireEmailAddress
    When set, skips users without an email address.

    .PARAMETER GuidPrefix
    Optional prefix used to identify synchronized contacts.

    .PARAMETER FolderInformation
    Folder metadata for the target contact folder.

    .PARAMETER ExistingUsers
    Users and contacts from GAL used as sync sources.

    .PARAMETER ExistingContacts
    Existing personal contacts from the mailbox.

    .PARAMETER Category
    Categories assigned to synchronized personal contacts.

    .PARAMETER SyncField
    Fields managed by synchronization. Unselected fields are preserved.

    .PARAMETER NicknameSource
    Directory property used for the personal contact nickname.

    .PARAMETER PhotoCache
    When supplied, enables photo sync and caches source reads across mailboxes.
    #>
    [cmdletBinding(SupportsShouldProcess)]
    param(
        [string] $UserId,
        [ValidateSet('Member', 'Guest', 'Contact')][string[]] $MemberTypes,
        [switch] $RequireEmailAddress,
        [string] $GuidPrefix,
        [object] $FolderInformation,
        [System.Collections.IDictionary] $ExistingUsers,
        [System.Collections.IDictionary] $ExistingContacts,
        [string[]] $Category,
        [ValidateSet('DisplayName', 'MailNickname')][string] $NicknameSource = 'DisplayName',
        [string[]] $SyncField = @('All'),
        [hashtable] $PhotoCache
    )
    $ListActions = [System.Collections.Generic.List[object]]::new()
    foreach ($UsersInternalID in $ExistingUsers.Keys) {
        $User = $ExistingUsers[$UsersInternalID]
        if ($User.Mail) {
            Write-O365Log -Text "[i] ", "Processing ", $User.DisplayName, " / ", $User.Mail -Color Yellow, White, Cyan, White, Cyan
        } else {
            Write-O365Log -Text "[i] ", "Processing ", $User.DisplayName -Color Yellow, White, Cyan
        }
        $Entry = $User.Id
        $Contact = $ExistingContacts[$Entry]
        $ContactId = $null
        $SyncPhoto = $null -ne $PhotoCache -and $User.Type -in 'Member', 'Guest'

        if ($Contact) {
            # Contact exists, lets check if we need to update it
            $setInternalSplat = @{
                UserID  = $UserId
                User    = $User
                Contact = $Contact
                NicknameSource = $NicknameSource
                SyncField = $SyncField
            }
            if ($FolderInformation -and $FolderInformation.Id) {
                $setInternalSplat['FolderId'] = [string] $FolderInformation.Id
            }
            if ($PSBoundParameters.ContainsKey('Category')) {
                $setInternalSplat['Category'] = $Category
            }
            $OutputObject = Set-O365InternalContact @setInternalSplat
            $ContactId = $Contact.Id
            $ListActions.Add($OutputObject)
        } else {
            # Contact does not exist, lets create it
            $newInternalSplat = @{
                UserId             = $UserId
                User               = $User
                GuidPrefix         = $GuidPrefix
                RequireEmailAddress = $RequireEmailAddress
                FolderInformation  = $FolderInformation
                NicknameSource     = $NicknameSource
                SyncField          = $SyncField
            }
            if ($PSBoundParameters.ContainsKey('Category')) {
                $newInternalSplat['Category'] = $Category
            }
            if ($SyncPhoto) {
                $newInternalSplat['CreatedContactId'] = [ref] $ContactId
            }
            $OutputObject = New-O365InternalContact @newInternalSplat
            $ListActions.Add($OutputObject)
        }
        if ($SyncPhoto -and ($Contact -or $OutputObject.Status -in 'OK', 'OK (WhatIf)')) {
            $photoSplat = @{
                UserId = $UserId
                Source = $User
                ContactId = $ContactId
                FolderId = $FolderInformation.Id
                PhotoCache = $PhotoCache
                NewContact = -not $Contact
            }
            $ListActions.Add((Sync-O365PersonalContactPhoto @photoSplat))
        }
    }
    # now lets remove any contacts that are not required or filtered out, folder name is not needed here
    $RemoveActions = Remove-O365InternalContact -ExistingUsers $ExistingUsers -ExistingContacts $ExistingContacts -UserId $UserId
    foreach ($Remove in $RemoveActions) {
        $ListActions.Add($Remove)
    }
    $ListActions
}
