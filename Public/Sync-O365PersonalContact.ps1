function Sync-O365PersonalContact {
    <#
    .SYNOPSIS
    Synchronizes Users, Contacts and Guests to Personal Contacts of given user.

    .DESCRIPTION
    Synchronizes Users, Contacts and Guests to Personal Contacts of given user.
    Includes Department and Manager fields when available.
    When Category is provided, assigns those categories to synchronized contacts.

    .PARAMETER Filter
    Filters to apply to users. It can be used to filter out users that you don't want to synchronize.
    You should use Sync-O365PersonalContactFilter, Sync-O365PersonalContactFilterGroup, or Sync-O365PersonalContactFilterOData to create filter(s).

    .PARAMETER UserId
    Identity of the user to synchronize contacts to. It can be UserID or UserPrincipalName.

    .PARAMETER MemberTypes
    Member types to synchronize. By default it will synchronize only 'Member'. You can also specify 'Guest' and 'Contact'.

    .PARAMETER RequireEmailAddress
    Sync only users that have email address.

    .PARAMETER DoNotRequireAccountEnabled
    Do not require account to be enabled. By default account must be enabled, otherwise it will be skipped.

    .PARAMETER DoNotRequireAssignedLicenses
    Do not require assigned licenses. By default user must have assigned licenses, otherwise it will be skipped.
    The licenses are checked by looking at AssignedLicenses property of the user, and not the actual license types.

    .PARAMETER IncludeExternalUsers
    Allows unlicensed external users to be included when assigned licenses are required.
    Use 'Guest' to include users with UserType = Guest.
    Use 'ExtUPN' to include users with #EXT# in UserPrincipalName.

    .PARAMETER ExcludeHiddenFromAddressList
    Best-effort exclusion for users whose Graph showInAddressList property is explicitly set to false.
    Microsoft documents showInAddressList as "Do not use in Microsoft Graph", so
    Graph mode should be treated as an opt-in compatibility fallback only.
    Users are left in scope when showInAddressList is null, missing, or not returned by Graph.
    With HiddenAddressListSource Exchange, Exchange Online is used instead and
    both users and contacts can be filtered when Exchange reports the recipient
    as hidden from the address list.

    .PARAMETER HiddenAddressListSource
    Controls whether hidden-address-list filtering uses Microsoft Graph or
    Exchange Online as the source of truth. Graph is the default only to preserve
    the current auth model for callers that explicitly opt into this fallback.
    Exchange is the recommended authoritative source and requires an active
    Exchange session.

    .PARAMETER GuidPrefix
    Prefix of the GUID that is used to identify contacts that were synchronized by O365Synchronizer.
    By default no prefix is used, meaning GUID of the user will be used as File, As property of the contact.

    .PARAMETER FolderName
    Name of the folder to synchronize contacts to. If not set it will synchronize contacts to the main folder.

    .PARAMETER Category
    Categories assigned to synchronized personal contacts.

    .PARAMETER NicknameSource
    Directory property written to the personal contact Nickname field.
    DisplayName is the default so Outlook shows the GAL display name instead
    of the Exchange mail alias. Use MailNickname to preserve legacy behavior.

    .PARAMETER SyncField
    Fields to synchronize. All is the default. Select All on its own or select
    individual fields. BusinessAddress includes the complete business address.
    Unselected fields are preserved on existing contacts and omitted on creation.
    FileAs synchronization identity markers are always maintained.

    .PARAMETER RemoveDuplicateContacts
    Removes additional managed contact cards with the same source identity in the
    selected folder. Does not merge unrelated personal contacts by name or email.
    Use WhatIf to review removal actions first.

    .PARAMETER SyncPhotos
    Copies Entra user photos to managed personal contacts independently of SyncField.
    An absent source photo leaves the contact photo in place. Requires permission
    to read user profile photos and write mailbox contacts.

    .PARAMETER LogStream
    Routes messages to Host (default), Output, Verbose, or Information for this call.
    Use -LogStream Output for Azure Automation without enabling verbose job logging.
    Output adds plain log strings to the success stream alongside any returned data.

    .EXAMPLE
    Sync-O365PersonalContact -UserId 'przemyslaw.klys@test.pl' -Verbose -MemberTypes 'Contact', 'Member' -WhatIf

    .EXAMPLE
    Sync-O365PersonalContact -UserId 'przemyslaw.klys@evotec.pl' -MemberTypes 'Contact', 'Member' -GuidPrefix 'O365Synchronizer' -PassThru {
        Sync-O365PersonalContactFilter -Type Include -Property 'CompanyName' -Value 'Evotec*','Ziomek*' -Operator 'like'
        Sync-O365PersonalContactFilterGroup -Type Include -GroupID 'e7772951-4b0e-4f10-8f38-eae9b8f55962'
    } -FolderName 'O365Sync' | Format-Table

    .EXAMPLE
    Sync-O365PersonalContact -UserId 'user@contoso.com' -MemberTypes 'Member', 'Guest' -IncludeExternalUsers 'Guest', 'ExtUPN' -Verbose

    .EXAMPLE
    # opt-in, best-effort Graph fallback only
    Sync-O365PersonalContact -UserId 'user@contoso.com' -MemberTypes 'Member' -ExcludeHiddenFromAddressList -HiddenAddressListSource Graph -Verbose

    .EXAMPLE
    # recommended authoritative filtering via Exchange Online (Connect-ExchangeOnline first)
    Sync-O365PersonalContact -UserId 'user@contoso.com' -MemberTypes 'Member', 'Contact' -ExcludeHiddenFromAddressList -HiddenAddressListSource Exchange -Verbose

    .EXAMPLE
    Sync-O365PersonalContact -UserId 'user@contoso.com' -FolderName 'O365Sync' -RequireEmailAddress -Verbose

    .EXAMPLE
    Sync-O365PersonalContact -UserId 'user@contoso.com' -MemberTypes 'Member' -Category 'Friends', 'Work' -Verbose

    .EXAMPLE
    # preserve the legacy Exchange mail alias in the Nickname field
    Sync-O365PersonalContact -UserId 'user@contoso.com' -MemberTypes 'Member' -NicknameSource MailNickname -Verbose

    .EXAMPLE
    # clear categories assigned by sync
    Sync-O365PersonalContact -UserId 'user@contoso.com' -MemberTypes 'Member' -Category @() -Verbose

    .EXAMPLE
    Sync-O365PersonalContact -UserId 'user@contoso.com' -MemberTypes 'Member' -PassThru {
        Sync-O365PersonalContactFilterOData -Filter "onPremisesExtensionAttributes/extensionAttribute5 eq 'MYFILTER'" -ConsistencyLevel eventual -CountVariable userCount -PageSize 999
    }

    .EXAMPLE
    Sync-O365PersonalContact -UserId 'user@contoso.com' -MemberTypes 'Member' -PassThru {
        Sync-O365PersonalContactFilter -Type Include -Property 'OnPremisesExtensionAttributes.ExtensionAttribute5' -Value @('MYFILTER') -Operator 'Equal'
    }

    .EXAMPLE
    Sync-O365PersonalContact -UserId 'user@contoso.com' -SyncField DisplayName,MobilePhone,BusinessPhones,JobTitle,Manager,Mail -WhatIf

    .EXAMPLE
    Sync-O365PersonalContact -UserId 'user@contoso.com' -GuidPrefix 'O365Synchronizer' -RemoveDuplicateContacts -WhatIf

    .EXAMPLE
    Sync-O365PersonalContact -UserId 'user@contoso.com' -SyncPhotos -WhatIf -PassThru

    .OUTPUTS
    With PassThru, returns action records describing contact creation, updates,
    removals and failures. WhatIf previews writes without changing contacts.

    .NOTES
    Repeated trimmed values in synchronized arrays are removed without guessing
    whether differently formatted phone numbers represent the same number.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Position = 0)][scriptblock] $Filter,
        [Parameter(Position = 1)][string[]] $UserId,
        [Parameter(Position = 2)][ValidateSet('Member', 'Guest', 'Contact')][string[]] $MemberTypes = @('Member'),
        [switch] $RequireEmailAddress,
        [Parameter(Position = 3)][string] $GuidPrefix,
        [Parameter(Position = 4)][string] $FolderName,
        [switch] $DoNotRequireAccountEnabled,
        [switch] $DoNotRequireAssignedLicenses,
        [Parameter(Position = 5)][ValidateSet('Guest', 'ExtUPN')][string[]] $IncludeExternalUsers,
        [switch] $ExcludeHiddenFromAddressList,
        [HiddenAddressListSource] $HiddenAddressListSource = [HiddenAddressListSource]::Graph,
        [Parameter(Position = 6)][Alias('Categories')][string[]] $Category,
        [ValidateSet('DisplayName', 'MailNickname')][string] $NicknameSource = 'DisplayName',
        [ValidateSet('All', 'DisplayName', 'GivenName', 'Surname', 'Nickname', 'Mail', 'MobilePhone', 'HomePhone', 'BusinessPhones', 'CompanyName', 'Department', 'JobTitle', 'Manager', 'BusinessAddress', 'Categories')]
        [string[]] $SyncField = @('All'),
        [switch] $RemoveDuplicateContacts,
        [switch] $SyncPhotos,
        [switch] $PassThru,
        [ValidateSet('Host', 'Output', 'Verbose', 'Information')][string] $LogStream = 'Host'
    )
    # Route Output messages through this command, outside helper data pipelines.
    $O365LogOutputCmdlet = if ($LogStream -eq 'Output') { $PSCmdlet } else { $null }
    # Function-local defaults flow to nested calls without changing module or caller state.
    if ($PSBoundParameters.ContainsKey('LogStream')) {
        $PSDefaultParameterValues = $PSDefaultParameterValues.Clone()
        $PSDefaultParameterValues['Write-Color:OutputStream'] = $LogStream
        if ($PSBoundParameters.ContainsKey('Verbose')) {
            $PSDefaultParameterValues['Write-Color:Verbose'] = $PSBoundParameters['Verbose']
        }
        if ($PSBoundParameters.ContainsKey('InformationAction')) {
            $PSDefaultParameterValues['Write-Color:InformationAction'] = $PSBoundParameters['InformationAction']
        }
    }

    $null = Resolve-O365PersonalContactSyncFields -SyncField $SyncField
    Initialize-DefaultValuesO365
    if ($ExcludeHiddenFromAddressList -and $HiddenAddressListSource -eq [HiddenAddressListSource]::Graph -and $MemberTypes -contains 'Contact') {
        Write-Warning 'ExcludeHiddenFromAddressList with HiddenAddressListSource Graph applies only to user objects. Microsoft Graph org contacts do not expose an equivalent hidden-from-address-list property.'
    }

    # Lets get all users and cache them
    $getO365ExistingMembersSplat = @{
        MemberTypes             = $MemberTypes
        RequireAccountEnabled   = -not $DoNotRequireAccountEnabled.IsPresent
        RequireAssignedLicenses = -not $DoNotRequireAssignedLicenses.IsPresent
        UserProvidedFilter      = $Filter
    }
    if ($PSBoundParameters.ContainsKey('IncludeExternalUsers')) {
        $getO365ExistingMembersSplat['IncludeExternalUsers'] = $IncludeExternalUsers
    }
    if ($ExcludeHiddenFromAddressList) {
        $getO365ExistingMembersSplat['ExcludeHiddenFromAddressList'] = $true
        $getO365ExistingMembersSplat['HiddenAddressListSource'] = $HiddenAddressListSource
    }

    $ExistingUsers = Get-O365ExistingMembers @getO365ExistingMembersSplat
    if ($ExistingUsers -eq $false -or $ExistingUsers -is [Array]) {
        return
    }

    $PhotoCache = if ($SyncPhotos) { @{} }
    foreach ($User in $UserId) {
        $FolderInformation = Initialize-FolderName -UserId $User -FolderName $FolderName
        if ($FolderInformation -eq $false) {
            return
        }
        # Lets get all contacts of given person and cache them
        $ExistingContacts = if ($FolderInformation.IsPlanned) {
            [ordered] @{}
        } else {
            Get-O365ExistingUserContacts -UserID $User -GuidPrefix $GuidPrefix -FolderName $FolderName -IncludeDuplicates:$RemoveDuplicateContacts
        }
        if ($ExistingContacts -eq $false) {
            continue
        }
        $syncInternalSplat = @{
            FolderInformation  = $FolderInformation
            UserId             = $User
            ExistingUsers      = $ExistingUsers
            ExistingContacts   = $ExistingContacts
            MemberTypes        = $MemberTypes
            RequireEmailAddress = $RequireEmailAddress.IsPresent
            GuidPrefix         = $GuidPrefix
            NicknameSource     = $NicknameSource
            SyncField          = $SyncField
            WhatIf             = $WhatIfPreference
        }
        if ($PSBoundParameters.ContainsKey('Category')) {
            $syncInternalSplat['Category'] = $Category
        }
        if ($SyncPhotos) {
            $syncInternalSplat['PhotoCache'] = $PhotoCache
        }
        $Actions = Sync-InternalO365PersonalContact @syncInternalSplat
        if ($PassThru) {
            $Actions
        }
    }
}
